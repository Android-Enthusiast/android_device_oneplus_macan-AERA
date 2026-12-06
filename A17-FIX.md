# macan: Android 17 fix (WCN7750 hard hang)

Base: `aera-16.0` @ `5bb6b5b`. Every file in `recovery/root` at that commit is
byte-identical to the R1.0 recovery.img (sha256 `567f8a44…`).
Changes are left **uncommitted**: run `git status` / `git diff` to review them.

Tested on OnePlus 15R CPH2769, `CPH2769_17.0.1.200(EX01)`, Android 17 (SDK 37),
kernel `6.12.69-android16-6-g5fd39602326e-ab16372235-4k`. `recovery/root` here
is byte-identical to the tested image (sha256 `5d30b151…`). Results: FBE PIN
decrypt OK, WCN7750 up after unlock, WPA2 connect + DHCP + plugin downloads,
~24 min session, no hang.

## Root cause 1: wrong BDF → hard hang (fixed)
`twrp.flags` mounts modem at `/firmware` (`mounttodecrypt`) and leaves it
mounted. `system/etc/ueventd.rc` searches `/firmware/image/` before
`/odm/etc/wifi/`, so WPSS gets the generic `wcn7750/bdwlan.b0a` (123600 B) and
`regdb.bin` from modem instead of the OEM files in `/odm/etc/wifi/wcn7750/`
(125328 B, the ones stock uses). WPSS boots, BDF + phy_ucode download, then
the phone hard-hangs.
- `recovery/root/system/etc/ueventd.rc`: `/odm/etc/wifi/` added before
  `/firmware/image/`. Only `wcn7750/bdwlan.b0a`, `b0e`, `b0i` and `regdb.bin`
  exist in both places, so nothing else changes.
- `recovery/root/system/bin/aera-wifi-start.sh` (new): unmounts `/firmware`
  before `wpss_boot`.

## Root cause 2: WPSS hang during segment load (fixed)
`recovery/root/init.recovery.wifi.rc`, `on post-fs`: mount `modem_<slot>` →
`/vendor/firmware_mnt`, `soccp_<slot>` → `/vendor/soccp_firmware`, persist →
`/mnt/vendor/persist` (ro), with the same options as stock. After this,
soccp is `attached` and WPSS boots.

## Wi-Fi start
`post.decrypt.modules=true` → `aera-wifi-start.sh`, once per boot. It waits
for icnss2 and the firmware folders, clears the misc BCB command, unmounts
`/firmware`, checks that the OEM BDF exists, then writes `wlan_en_delay` /
`wpss_boot`. It refuses to start the chip if any check fails.
Manual trigger: `setprop aera.manual.wifi 1`.

## Vendor blobs synced to 17.0.1.200 (51 files modified)
Keymint/gatekeeper/TEE/secure element/weaver, health, Adreno/GPU, display
alignments, touch, vibrator: each replaced with the device's own copy.
AERA's `.rc`/config files were kept: the device's versions drop the recovery
seclabels and stop keymint/qseecomd/minkdaemon from starting.
Added `vendor/odm/lib64/libsecurity_event_olc_vnd.so` (needed by the A17
secure_element service).
Note: R1.0 already decrypted on A17. These swaps are a sync, not proven
required for the Wi-Fi fix.

`device.mk`: `system/lib64/libui.so` now comes from
`recovery/system-lib64/libui.so` (the original R1.0 file), so the build
matches the tested image (system copy = original, vendor copy = A17).

## Safety/debug additions (optional)
- `aera-loopbreak.sh`: zeroes the misc BCB 5/15/30 s after boot, so a
  recovery hang can't become a boot loop.
- `aera-blackbox.sh`: logcat → `/metadata/al.txt`.
- `fwc`: dumps firmware mounts and remoteproc states.

## Not fixed
- About 30 s before wlan0 appears: `icnss2: Unable to get MAC from DMS after
  retries` (MSS is offline in recovery). Wi-Fi auto-enable shows "Failed to
  enable WiFi" during this wait, then connects by itself.
- Browser audio: 38× `FORTIFY: pthread_mutex_lock called on a destroyed mutex`
  (AGM pcm plugin). No audio files were changed here.

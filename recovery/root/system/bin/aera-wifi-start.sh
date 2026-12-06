#!/system/bin/sh
# aera-wifi-start.sh (a17-auto) - started after PIN unlock (post.decrypt.modules)
# or by: setprop aera.manual.wifi 1
# Boots the WCN7750 Wi-Fi chip once per boot, only when it will get the same
# calibration files Android gives it (OnePlus /odm/etc/wifi/wcn7750/).
PATH=/system/bin:/sbin
export PATH
LOCK=/tmp/aera-wifi-start.done
k() { echo "AERA Wi-Fi: $*" > /dev/kmsg; }
no() { k "chip NOT started: $*"; exit 1; }

[ -e $LOCK ] && { k "chip start already done this boot"; exit 0; }

WPSS=
for n in /sys/class/remoteproc/remoteproc*; do
    case "$(cat $n/name 2>/dev/null)" in *wpss) WPSS=$n ;; esac
done
[ -n "$WPSS" ] || no "Wi-Fi remoteproc not found"
[ "$(cat $WPSS/state)" = offline ] || { k "chip already $(cat $WPSS/state)"; exit 0; }

# wait (max 20 s) for the Wi-Fi driver and both firmware folders
i=0
while [ $i -lt 40 ]; do
    [ -e /sys/kernel/icnss/wpss_boot ] && [ -f /vendor/firmware_mnt/image/wcn7750/wpss.mdt ] \
        && [ -f /odm/etc/wifi/wcn7750/bdwlan.b0a ] && [ -f /odm/etc/wifi/wcn7750/regdb.bin ] && break
    sleep 0.5
    i=$((i + 1))
done
[ -e /sys/kernel/icnss/wpss_boot ] || no "Wi-Fi driver (icnss2) not loaded"
[ -f /vendor/firmware_mnt/image/wcn7750/wpss.mdt ] || no "modem firmware not mounted at /vendor/firmware_mnt"
[ -f /odm/etc/wifi/wcn7750/bdwlan.b0a ] || no "OnePlus bdwlan.b0a missing"
[ -f /odm/etc/wifi/wcn7750/regdb.bin ] || no "OnePlus regdb.bin missing"

# 1. loop-breaker right now: a freeze + power-hold restart goes to Android,
#    even if the PIN was entered before the loop-breaker service ran
dd if=/dev/zero of=/dev/block/by-name/misc bs=32 count=1 conv=notrunc 2>/dev/null
sync

# 2. same layout as the successful test and as Android: no /firmware mount
#    (ueventd.rc also searches /odm/etc/wifi/ first, so a later remount is harmless)
if grep -q ' /firmware ' /proc/mounts; then
    umount /firmware 2>/dev/null || umount -l /firmware
fi
grep -q ' /firmware ' /proc/mounts && no "/firmware is still mounted"

# 3. boot the chip (same two writes AERA always used) and wait for wlan0
touch $LOCK
k "booting Wi-Fi chip with OnePlus calibration files"
echo 1000 > /sys/kernel/icnss/wlan_en_delay
echo 1 > /sys/kernel/icnss/wpss_boot
start aera-wlan-ready
exit 0

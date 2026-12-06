#!/system/bin/sh
# Loop-breaker: erase the 'boot-recovery' note (first 32 bytes of misc = BCB command)
# so any crash or force restart goes back to Android instead of looping into recovery.
M=/dev/block/by-name/misc
for t in 5 10 15; do
  sleep $t
  dd if=/dev/zero of=$M bs=32 count=1 conv=notrunc 2>/dev/null && sync
  echo "AERA blackbox: loop-breaker cleared boot-recovery note" > /dev/kmsg
done

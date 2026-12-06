#!/system/bin/sh
cd /metadata || exit 0
rm -f al.prev al.prev.1 dm.prev
[ -e al.txt ] && mv al.txt al.prev
[ -e al.txt.1 ] && mv al.txt.1 al.prev.1
[ -e dm.txt ] && mv dm.txt dm.prev
logcat -b all -r 512 -n 1 -f /metadata/al.txt &
(dmesg -w | head -c 2500000 > /metadata/dm.txt) &
while true; do sync; sleep 1; done

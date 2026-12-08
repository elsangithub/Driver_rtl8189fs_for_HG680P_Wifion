#!/bin/sh
# Unload 8189fs and unbind SDIO controller cleanly before shutdown/reboot

# Detect active SDIO host controller before unloading 8189fs
HOST=""
for dev in /sys/bus/sdio/drivers/rtl8189fs/mmc*; do
    [ -e "$dev" ] || continue
    HOST=$(readlink -f "$dev" 2>/dev/null | tr '/' '\n' | grep -m1 -E '^[0-9a-f]+\.(mmc|sd)$')
    [ -n "$HOST" ] && break
done
if [ -z "$HOST" ]; then
    for dev in /sys/class/net/wlan*/device; do
        [ -e "$dev" ] || continue
        HOST=$(readlink -f "$dev" 2>/dev/null | tr '/' '\n' | grep -m1 -E '^[0-9a-f]+\.(mmc|sd)$')
        [ -n "$HOST" ] && break
    done
fi
HOST="${HOST:-d0070000}"

if lsmod | grep -q "^8189fs"; then
    logger -t rtl8189fs-shutdown "Unloading 8189fs module..."
    modprobe -r 8189fs 2>/dev/null || true
fi

for d in /sys/bus/platform/drivers/*mmc*/${HOST}* /sys/bus/platform/drivers/*sd*/${HOST}*; do
    if [ -e "$d" ]; then
        dev="${d##*/}"
        driver_dir="$(dirname "$d")"
        logger -t rtl8189fs-shutdown "Unbinding $dev from $driver_dir..."
        echo "$dev" > "$driver_dir/unbind" 2>/dev/null || true
    fi
done
exit 0

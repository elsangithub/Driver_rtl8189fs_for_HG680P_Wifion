#!/bin/sh
# Quiesce wlan* and unbind SDIO controller cleanly before shutdown/reboot (without modprobe -r)

# 1. Detect active SDIO host controller before unbind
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

# 2. Wait up to 3s for NetworkManager and wpa_supplicant to release nl80211
i=0
while [ "$i" -lt 30 ]; do
    if ! pgrep -x wpa_supplicant >/dev/null 2>&1 && ! pgrep -x NetworkManager >/dev/null 2>&1; then
        break
    fi
    sleep 0.1
    i=$((i + 1))
done

# 3. Bring wlan* interfaces down cleanly before unbind
for netdev in /sys/class/net/wlan*; do
    [ -e "$netdev" ] || continue
    iface="${netdev##*/}"
    ip link set "$iface" down 2>/dev/null || true
done

# 4. Unbind SDIO host controller without modprobe -r
for d in /sys/bus/platform/drivers/*mmc*/${HOST}* /sys/bus/platform/drivers/*sd*/${HOST}*; do
    if [ -e "$d" ]; then
        dev="${d##*/}"
        driver_dir="$(dirname "$d")"
        logger -t rtl8189fs-shutdown "Unbinding $dev from $driver_dir..."
        echo "$dev" > "$driver_dir/unbind" 2>/dev/null || true
    fi
done
exit 0

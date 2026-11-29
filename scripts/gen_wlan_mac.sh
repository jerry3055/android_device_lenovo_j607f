#!/system/bin/sh
# Provision /mnt/vendor/persist/wlan_mac.bin on first boot.
#
# qcacld reads its per-interface MAC addresses from
# /vendor/firmware/wlan/qca_cld/wlan_mac.bin, which in this vendor image is a
# symlink to /mnt/vendor/persist/wlan_mac.bin.  The file is a small text table:
#
#     Intf0MacAddress=00AA00BB00CC
#     Intf1MacAddress=00AA00BB00CD
#     ...
#     END
#
# On this unit the persist partition has no such file and the modem's DMS QMI
# does not answer the WLAN MAC query (cnss-daemon: "Send DMS get mac address
# failed ... error 16"), so without it qcacld logs "hw_mac is zero" and
# generates a brand new random address on every boot.  Derive one once from the
# device serial number and keep it in persist (which survives userdata wipes),
# with the locally-administered bit set so it can never collide with a real
# vendor-assigned address.

set -u

FILE=/mnt/vendor/persist/wlan_mac.bin
[ -s "$FILE" ] && exit 0

serial=$(getprop ro.serialno)
[ -n "$serial" ] || serial=$(getprop ro.boot.serialno)
[ -n "$serial" ] || serial=$(getprop ro.boot.hardware.sku)
[ -n "$serial" ] || exit 0

# First 12 hex digits of the serial hash are the six MAC bytes; the first byte
# gets the locally-administered bit and loses the multicast bit.
hex=$(printf '%s' "$serial" | md5sum | cut -c1-12)
b0=$(( 0x$(printf '%s' "$hex" | cut -c1-2) ))
b0=$(( (b0 & 0xFC) | 0x02 ))
mid=$(printf '%s' "$hex" | cut -c3-10)
last=$(( 0x$(printf '%s' "$hex" | cut -c11-12) ))

tmp="$FILE.tmp"
{
    printf 'Intf0MacAddress=%02X%s%02X\n' "$b0" "$mid" $(( last & 0xff ))
    printf 'Intf1MacAddress=%02X%s%02X\n' "$b0" "$mid" $(( (last + 1) & 0xff ))
    printf 'Intf2MacAddress=%02X%s%02X\n' "$b0" "$mid" $(( (last + 2) & 0xff ))
    printf 'Intf3MacAddress=%02X%s%02X\n' "$b0" "$mid" $(( (last + 3) & 0xff ))
    echo END
} > "$tmp" && mv -f "$tmp" "$FILE" && chmod 0644 "$FILE"

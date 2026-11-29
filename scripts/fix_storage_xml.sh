#!/system/bin/sh
# /data/system/storage.xml without a non-empty primaryStorageUuid attribute
# makes StorageManagerService.readSettingsLocked() set mPrimaryStorageUuid to
# NULL (it overrides the "private" default with the parsed attribute). With a
# null primary UUID getVolumeList() ends up inventing a "stub_primary" volume
# and the emulated volume is never the primary one, so:
#   * MtpService sees no mounted primary volume -> MTP exposes no storage
#   * Settings' storage screen dies with "Volume external_primary not found"
#   * MediaStore cannot resolve external_primary
# The framework then rewrites the same broken file on every boot, so it has to
# be healed outside of it.
#
# Drop the malformed file; readSettingsLocked() then falls back to the
# private-internal default ("private") and recreates it correctly.
f=/data/system/storage.xml

[ -f "$f" ] || exit 0

# Accept only a non-empty, quoted value; catches missing, empty and bare-empty
# forms such as primaryStorageUuid="" or primaryStorageUuid= .
grep -qE 'primaryStorageUuid="[^"]+' "$f" && exit 0

cp -f "$f" "$f.bad" 2>/dev/null
rm -f "$f"

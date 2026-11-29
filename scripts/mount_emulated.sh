#!/system/bin/sh
# Mount the emulated (internal) volume at boot.
#
# StorageManagerService only auto-mounts it when its own bookkeeping allows;
# on this port it does not (dumpsys mount shows state=UNMOUNTED right after
# boot and `System unlocked users: []`), so the volume has to be mounted
# explicitly or /storage/emulated/0 never appears for MediaStore/apps.
#
# The mount has to happen after the user's CE storage is unlocked, so wait for
# boot_completed first. Older versions of this script also force-stopped
# com.android.providers.media.module afterwards; that is not needed (and it
# killed the MTP service) so it is gone.

i=0
while [ "$(getprop sys.boot_completed)" != "1" ] && [ $i -lt 120 ]; do
    sleep 1
    i=$((i + 1))
done

i=0
while [ $i -lt 10 ]; do
    sm mount 'emulated;0' && break
    sleep 1
    i=$((i + 1))
done

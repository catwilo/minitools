# Mounting USB drives on Debian

Desktop environments usually automount removable drives under `/media/$USER/<label>`. To inspect the device and its actual mount point, use `lsblk` and `findmnt`.

For a manual exFAT mount, create an empty mount directory and mount the USB partition with the current user's numeric UID and GID:

```sh
mkdir -p /mnt/usb
sudo mount -o uid=$(id -u),gid=$(id -g) /dev/sdX1 /mnt/usb
```

Replace `/dev/sdX1` with the USB partition identified with `lsblk`. The `uid` and `gid` options determine the ownership Linux displays for exFAT files because exFAT does not store Unix ownership and permission bits. `rw` is the default mount mode. If the mount is read-only, inspect its reported state and system logs instead of assuming ownership is the cause.

Unmount before unplugging:

```sh
sudo umount /mnt/usb
```

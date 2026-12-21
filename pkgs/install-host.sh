# Everything the installer does once a host's settings are known. Needs no network
# of its own, so tests/installer.nix can run it in a virtual machine.
settings="$1"
src="$2"
shift 2 # What is left tells nixos-install which system to install.

setting() { jq -r "$1" "$settings"; }

host=$(setting .host)
user=$(setting .user)

# The partitions listed under "format" or "keep", one per line. Both lists are
# empty for a host that takes the whole disk.
partitions() { jq -r --arg list "$1" '.[$list][] | [.mountPoint, .device, .fsType, .mountOptions] | @tsv' "$settings"; }

# The first names on a partition, so that the wrong one is recognized before it is
# erased. noload because replaying the journal would write to the disk.
contents() {
  local type options=ro dir
  type=$(blkid -p -o value -s TYPE "$1" || true)
  case "$type" in
  ext4) options=ro,noload ;;
  vfat) ;;
  *) echo "${type:-no known filesystem}"; return ;;
  esac
  dir=$(mktemp -d)
  if mount -t "$type" -o "$options" "$1" "$dir" 2>/dev/null; then
    find "$dir" -mindepth 1 -maxdepth 1 -printf '%f\n' | LC_ALL=C sort | sed -n '1,12p' | paste -sd ' '
    umount "$dir"
  else
    echo "files that could not be read"
  fi
  rmdir "$dir"
}

show() {
  while IFS=$'\t' read -r mount_point device _; do
    printf '  %-10s %s\n' "$mount_point" "$(lsblk -dno PATH,SIZE,FSTYPE,LABEL "$device")"
    if [[ "$1" == format ]]; then
      printf '  %-10s now holds: %s\n' "" "$(contents "$device")"
    fi
  done < <(partitions "$1")
}

refuse() {
  echo "Cannot install $host: $1. Nothing was changed." >&2
  exit 1
}

check_partitions() {
  local seen=" "
  while IFS=$'\t' read -r mount_point device _; do
    [[ -b "$device" ]] || refuse "the partition for $mount_point is missing ($device)"
    device=$(realpath "$device")
    [[ "$seen" != *" $device "* ]] || refuse "$device is listed more than once"
    seen+="$device "
    [[ -z "$(lsblk -no MOUNTPOINTS "$device" | tr -d '[:space:]')" ]] ||
      refuse "$device, for $mount_point, is in use; unmount it first"
  done < <(partitions format; partitions keep)

  while IFS=$'\t' read -r mount_point device fs_type _; do
    found=$(blkid -p -o value -s TYPE "$device" || true)
    [[ "$found" == "$fs_type" ]] ||
      refuse "$mount_point should hold $fs_type, but holds ${found:-no known filesystem} ($device)"
  done < <(partitions keep)
}

format_and_mount() {
  while IFS=$'\t' read -r _ device fs_type _; do
    case "$fs_type" in
    ext4) mkfs.ext4 -q -F "$device" ;;
    vfat) mkfs.vfat "$device" ;;
    esac
  done < <(partitions format)

  # Byte order puts / before the directories inside it; other locales may not.
  while IFS=$'\t' read -r mount_point device fs_type options; do
    mount --mkdir -t "$fs_type" -o "$options" "$device" "/mnt$mount_point"
  done < <({ partitions format; partitions keep; } | LC_ALL=C sort)
}

echo
if [[ -n "$(partitions format)" ]]; then
  check_partitions
  echo "Installing $host will ERASE these partitions:"
  show format
  echo
  echo "It will KEEP the files on these:"
  show keep
  echo "On /boot, NixOS replaces the boot loader's settings and any earlier NixOS's boot files."
else
  disk=$(setting .disk)
  lsblk -o NAME,SIZE,MODEL,FSTYPE,LABEL "$disk"
  echo
  echo "Installing $host will ERASE EVERYTHING on $disk."
fi
echo
read -rp "Type the host name to continue: " confirmation
if [[ "$confirmation" != "$host" ]]; then
  echo "Aborted; nothing was changed." >&2
  exit 1
fi

if [[ -n "$(partitions format)" ]]; then
  format_and_mount
else
  "$(setting .wipeScript)" --yes-wipe-all-disks
fi

nixos-generate-config --no-filesystems --root /mnt --show-hardware-config \
  > "$src/hosts/$host/hardware-configuration.nix"

# A home directory that is already there belongs to its user: nothing is written
# to it, and nothing in it changes owner. Looked up first, because nixos-install
# creates a missing one.
home="/mnt/home/$user"
if [[ -e "$home" ]]; then
  existing_home=1
  dest=/mnt/etc/nixos/launcher-os
else
  existing_home=0
  dest="$home/work/launcher-os"
fi

nixos-install --no-root-passwd "$@" \
  --option extra-substituters "$(setting '.substituters | join(" ")')" \
  --option extra-trusted-public-keys "$(setting '.publicKeys | join(" ")')"

# Before the password: if that fails, the user already owns their files.
mkdir -p "$(dirname "$dest")"
cp -a "$src" "$dest"
if [[ "$existing_home" -eq 0 ]]; then
  nixos-enter --root /mnt -c "chown -R $user: /home/$user"
fi

echo "Set the password for $user:"
nixos-enter --root /mnt -c "passwd $user"

echo
if [[ "$existing_home" -eq 0 ]]; then
  echo "Installed $host. Reboot, log in, then run: los bootstrap <dotfiles-repo-url>"
else
  echo "Installed $host, and left the files in /home/$user as they were."
  echo "Reboot, log in, then run this before los switch: los bootstrap <dotfiles-repo-url>"
  echo "It commits the new hardware configuration, which is in ${dest#/mnt}/hosts/$host."
fi

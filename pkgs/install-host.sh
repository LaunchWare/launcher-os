# Everything the installer does once a host's settings are known. Needs no network
# of its own, so tests/installer.nix can run it in a virtual machine.
settings="$1"
src="$2"
shift 2 # What is left tells nixos-install which system to install.

setting() { jq -r "$1" "$settings"; }

host=$(setting .host)
user=$(setting .user)
disk=$(setting .disk)

echo
lsblk -o NAME,SIZE,MODEL,FSTYPE,LABEL "$disk"
echo
echo "Installing $host will ERASE EVERYTHING on $disk."
read -rp "Type the host name to continue: " confirmation
if [[ "$confirmation" != "$host" ]]; then
  echo "Aborted; nothing was changed." >&2
  exit 1
fi

"$(setting .wipeScript)" --yes-wipe-all-disks

nixos-generate-config --no-filesystems --root /mnt --show-hardware-config \
  > "$src/hosts/$host/hardware-configuration.nix"

dest="/mnt/home/$user/work/launcher-os"
mkdir -p "$(dirname "$dest")"
cp -a "$src" "$dest"

nixos-install --no-root-passwd "$@" \
  --option extra-substituters "$(setting '.substituters | join(" ")')" \
  --option extra-trusted-public-keys "$(setting '.publicKeys | join(" ")')"

echo "Set the password for $user:"
nixos-enter --root /mnt -c "passwd $user"
nixos-enter --root /mnt -c "chown -R $user:users /home/$user"

echo
echo "Installed $host. Reboot, log in, then run: los bootstrap <dotfiles-repo-url>"

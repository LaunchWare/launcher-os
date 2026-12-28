# One NVMe drive that already holds /home. Only the root partition is formatted.
let
  partition = id: "/dev/disk/by-partuuid/${id}";
in
{
  launcher-os.install = {
    format."/" = {
      device = partition "33a7b5dd-542f-48bd-87e3-cf82711e1609";
      fsType = "ext4";
    };
    keep."/boot" = {
      device = partition "a6668725-a748-4f0d-9687-0d9e60dbc16c";
      fsType = "vfat";
      mountOptions = [ "umask=0077" ];
    };
    keep."/home" = {
      device = partition "8aa709ce-a97e-4330-afcd-e91d82ca2c23";
      fsType = "ext4";
    };
  };

  # A second disk, with the Steam library and the backups. It is not in the lists
  # above, so the installer never mounts it. nofail: the machine boots without it.
  fileSystems."/mnt/storage" = {
    device = partition "ab7470f3-46f9-4025-a5b9-c8edde902e34";
    fsType = "ext4";
    options = [
      "nofail"
      "x-systemd.device-timeout=10"
    ];
  };
}

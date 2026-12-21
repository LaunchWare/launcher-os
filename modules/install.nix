# How the installer lays out a host's disk, and the JSON file that tells it so. The
# installer builds that file from the flake; tests/installer.nix uses it directly.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.launcher-os.install;
  disks = config.disko.devices.disk or { };
  choosesPartitions = cfg.format != { } || cfg.keep != { };

  partition = lib.types.submodule {
    options = {
      device = lib.mkOption {
        # Names such as /dev/nvme0n1p3 can move to another partition between boots.
        type = lib.types.strMatching "/dev/disk/by-partuuid/.+";
        description = "The partition, by its unique ID.";
      };
      fsType = lib.mkOption {
        type = lib.types.enum [
          "ext4"
          "vfat"
        ];
        description = "The filesystem to create, or the one a kept partition already has.";
      };
      mountOptions = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ "defaults" ];
        description = "Options to mount it with.";
      };
    };
  };

  assertions = lib.optionals choosesPartitions [
    {
      assertion = disks == { };
      message = "launcher-os.install chooses partitions, so the host must not also declare a disko disk: disko would erase all of it.";
    }
    {
      assertion = cfg.format ? "/";
      message = "launcher-os.install.format must include \"/\": NixOS is installed onto an empty root filesystem.";
    }
    {
      assertion = lib.intersectAttrs cfg.format cfg.keep == { };
      message = "launcher-os.install lists the same mount point under both format and keep.";
    }
  ];
  failed = lib.filter (a: !a.assertion) assertions;

  partitions = lib.mapAttrsToList (
    mountPoint: p: {
      inherit mountPoint;
      inherit (p) device fsType;
      mountOptions = lib.concatStringsSep "," p.mountOptions;
    }
  );
in
{
  options.launcher-os.install = {
    format = lib.mkOption {
      type = lib.types.attrsOf partition;
      default = { };
      description = "Partitions the installer formats, by mount point. Leave this and `keep` empty to erase the whole disk that disko declares.";
    };
    keep = lib.mkOption {
      type = lib.types.attrsOf partition;
      default = { };
      description = "Partitions the installer mounts without formatting, by mount point. Files already there stay, except on `/boot`, where NixOS replaces the boot loader's settings and the boot files of an earlier NixOS.";
    };
  };

  config = {
    inherit assertions;

    fileSystems = lib.mapAttrs (_: p: {
      inherit (p) device fsType;
      options = p.mountOptions;
    }) (cfg.format // cfg.keep);

    system.build.installSettings =
      lib.throwIf (failed != [ ]) (lib.concatMapStringsSep "\n" (a: a.message) failed)
        (
          pkgs.writeText "install-settings.json" (
            builtins.toJSON (
              {
                host = config.networking.hostName;
                inherit (config.launcher-os) user;
                substituters = config.nix.settings.extra-substituters or [ ];
                publicKeys = config.nix.settings.extra-trusted-public-keys or [ ];
                format = partitions cfg.format;
                keep = partitions cfg.keep;
              }
              // lib.optionalAttrs (!choosesPartitions) {
                disk = disks.main.device;
                wipeScript = lib.getExe' config.system.build.destroyFormatMount "disko-destroy-format-mount";
              }
            )
          )
        );
  };
}

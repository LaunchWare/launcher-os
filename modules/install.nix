# What the installer needs to know about a host, as one JSON file. The installer
# builds it from the flake; tests/installer.nix hands over the same file directly.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  disks = config.disko.devices.disk or { };
in
{
  config.system.build.installSettings = pkgs.writeText "install-settings.json" (
    builtins.toJSON {
      host = config.networking.hostName;
      inherit (config.launcher-os) user;
      disk = disks.main.device;
      wipeScript = lib.getExe' config.system.build.destroyFormatMount "disko-destroy-format-mount";
      substituters = config.nix.settings.extra-substituters or [ ];
      publicKeys = config.nix.settings.extra-trusted-public-keys or [ ];
    }
  );
}

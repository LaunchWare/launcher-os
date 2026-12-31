# Desktop, Intel Alder Lake (i9-12900K) with a Radeon AI PRO R9700 (Navi 48).
{ config, pkgs, ... }:
let
  inherit (config.launcher-os) user;
in
{
  imports = [
    ./hardware-configuration.nix
    ./diagnostics.nix
    ./disk.nix
    ./gpu-power.nix
    ./gpu-recovery.nix
    ./resume-probe.nix
  ];

  networking.hostName = "madxp";

  # A named series, unlike madthinkpad: this GPU has dropped off the PCIe bus and the
  # cause is not known, so the kernel must not change along with everything else.
  # 6.18 is also nixpkgs' default, so it stays available longer than the newest one.
  boot.kernelPackages = pkgs.linuxPackages_6_18;

  # The Radeon does not start without its firmware.
  hardware.enableRedistributableFirmware = true;

  launcher-os = {
    user = "dpickett";
    desktop.enable = true;
    dev.enable = true;
    apps.enable = true;
    gaming.enable = true;
    localLlm.enable = true;
    printing.enable = true;
  };

  # The kept home directory has this group and mode, and NixOS sets both on every
  # start. Without these lines it would change the group to users.
  users.groups.${user}.gid = 1000;
  users.users.${user} = {
    group = user;
    homeMode = "700";
  };

  programs.dms-greeter.compositor.customConfig = builtins.readFile ./greeter.lua;

  # Editors and bundlers watch more files than the default allows.
  boot.kernel.sysctl."fs.inotify.max_user_watches" = 1048576;

  environment.systemPackages = with pkgs; [
    alsa-utils
    android-studio
    awscli2
    imagemagick
    llmfit
    llmserve
    python3Packages.huggingface-hub
    rocmPackages.amdsmi # while the GPU fault is open
    ssm-session-manager-plugin
    tigervnc
    vulkan-tools
  ];

  system.stateVersion = "26.05";
}

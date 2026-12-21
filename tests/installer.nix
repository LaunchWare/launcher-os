# Installs small hosts onto the disk images of a virtual machine, with the same
# script and settings file the installer uses. Run it with
# `nix build .#installer-test`; it needs KVM, and never touches a real disk.
{
  path,
  stdenv,
  testers,
  diskoModule,
  install-host,
}:
let
  target =
    module:
    (import (path + "/nixos/lib/eval-config.nix") {
      inherit (stdenv.hostPlatform) system;
      modules = [
        diskoModule
        ../modules/install.nix
        module
        (
          { lib, modulesPath, ... }:
          {
            imports = [ (modulesPath + "/profiles/qemu-guest.nix") ];
            options.launcher-os.user = lib.mkOption { type = lib.types.str; };
            config = {
              launcher-os.user = "alice";
              users.users.alice = {
                isNormalUser = true;
                uid = 1000;
              };
              boot.loader.systemd-boot.enable = true;
              boot.loader.efi.canTouchEfiVariables = false;
              documentation.enable = false;
              system.stateVersion = "26.05";
            };
          }
        )
      ];
    }).config.system.build;

  filesystem = format: mountpoint: {
    type = "filesystem";
    inherit format mountpoint;
  };

  wholeDisk = target {
    networking.hostName = "wholedisk";
    disko.devices.disk.main = {
      type = "disk";
      device = "/dev/vdb";
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            size = "500M";
            type = "EF00";
            content = filesystem "vfat" "/boot";
          };
          root = {
            size = "5G";
            content = filesystem "ext4" "/";
          };
          home = {
            size = "100%";
            content = filesystem "ext4" "/home";
          };
        };
      };
    };
  };
in
testers.runNixOSTest {
  name = "launcher-os-installer";

  nodes.machine =
    { pkgs, ... }:
    {
      virtualisation = {
        cores = 2;
        memorySize = 3072;
        emptyDiskImages = [ 8192 ];
        additionalPaths = [
          wholeDisk.toplevel
          wholeDisk.installSettings
        ];
      };
      environment.systemPackages = [
        install-host
        pkgs.gptfdisk
      ];
    };

  testScript = ''
    def install(host, settings, system, answer=None):
        """Run the installer, answering its questions, and return its exit code and output."""
        machine.succeed(f"rm -rf /tmp/src && mkdir -p /tmp/src/hosts/{host} && echo marker > /tmp/src/marker")
        return machine.execute(
            f"printf '%s\\nsecret\\nsecret\\n' '{answer or host}' | "
            f"launcher-os-install-host {settings} /tmp/src --system {system} "
            "--no-channel-copy --option substituters ''' 2>&1",
            timeout=600,
        )

    machine.wait_for_unit("multi-user.target")

    with subtest("whole disk: a wrong name changes nothing"):
        machine.succeed("sgdisk -n1:0:0 /dev/vdb && udevadm settle && mkfs.ext4 -q /dev/vdb1")
        before = machine.succeed("sha256sum /dev/vdb")
        status, output = install("wholedisk", "${wholeDisk.installSettings}", "${wholeDisk.toplevel}", answer="nope")
        assert status != 0, output
        assert "Aborted; nothing was changed." in output, output
        assert machine.succeed("sha256sum /dev/vdb") == before

    with subtest("whole disk: erases the disk and installs"):
        status, output = install("wholedisk", "${wholeDisk.installSettings}", "${wholeDisk.toplevel}")
        assert status == 0, output
        assert "ERASE EVERYTHING on /dev/vdb" in output, output
        for directory in ["/mnt", "/mnt/boot", "/mnt/home"]:
            machine.succeed(f"mountpoint {directory}")
        machine.succeed("test -e /mnt/boot/EFI/systemd/systemd-bootx64.efi")
        machine.succeed("readlink /mnt/nix/var/nix/profiles/system-1-link | grep -qF ${wholeDisk.toplevel}")
        machine.succeed("grep -q marker /mnt/home/alice/work/launcher-os/marker")
        machine.succeed("test -s /mnt/home/alice/work/launcher-os/hosts/wholedisk/hardware-configuration.nix")
        machine.succeed("test $(stat -c %u:%g /mnt/home/alice/work/launcher-os/marker) = 1000:100")
        machine.succeed("grep -q '^alice:[$]' /mnt/etc/shadow")
        machine.succeed("umount -R /mnt")
  '';
}

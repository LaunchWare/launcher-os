# Installs small hosts onto the disk images of a virtual machine, with the same
# script and settings file the installer uses. Run it with
# `nix build .#installer-test`; it needs KVM, and never touches a real disk.
{
  linkFarmFromDrvs,
  path,
  stdenv,
  testers,
  diskoModule,
  install-host,
  los,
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

  uuid = n: "00000000-0000-4000-8000-00000000000${toString n}";
  byUuid = n: fsType: {
    device = "/dev/disk/by-partuuid/${uuid n}";
    inherit fsType;
  };

  keptHome = target {
    networking.hostName = "kepthome";
    launcher-os.install = {
      format."/" = byUuid 2 "ext4";
      keep."/boot" = byUuid 1 "vfat";
      keep."/home" = byUuid 3 "ext4";
    };
    # NixOS sets the group and mode of a user's home directory, so a host that
    # keeps one has to declare those it already has.
    users.groups.alice.gid = 1000;
    users.users.alice = {
      group = "alice";
      homeMode = "750";
    };
  };

  # Hosts that could lose data have to fail before there is anything to install.
  refused =
    module:
    !(builtins.tryEval (target { launcher-os.install = module; }).installSettings.drvPath).success;

  installerTest =
    name: host: testScript:
    testers.runNixOSTest {
      name = "launcher-os-installer-${name}";
      nodes.machine =
        { pkgs, ... }:
        {
          virtualisation = {
            cores = 2;
            memorySize = 3072;
            emptyDiskImages = [ 8192 ];
            additionalPaths = [
              host.toplevel
              host.installSettings
            ];
          };
          users.users.alice = {
            isNormalUser = true;
            uid = 1000;
          };
          environment.systemPackages = [
            install-host
            los
            pkgs.acl
            pkgs.attr
            pkgs.dosfstools
            pkgs.git
            pkgs.gptfdisk
            pkgs.jq
          ];
        };
      testScript = ''

        def install(answer="${name}", settings="${host.installSettings}", repeated="secret"):
            """Run the installer, answering its questions. Returns its exit code and output."""
            machine.succeed("rm -rf /tmp/src && mkdir -p /tmp/src/hosts/${name} && echo marker > /tmp/src/marker")
            return machine.execute(
                f"printf '%s\\nsecret\\n%s\\n' '{answer}' '{repeated}' | "
                f"launcher-os-install-host {settings} /tmp/src --system ${host.toplevel} "
                "--no-channel-copy --option substituters ''' 2>&1",
                timeout=600,
            )

        def check_installed():
            for directory in ["/mnt", "/mnt/boot", "/mnt/home"]:
                machine.succeed(f"mountpoint {directory}")
            machine.succeed("test -e /mnt/boot/EFI/systemd/systemd-bootx64.efi")
            machine.succeed("readlink /mnt/nix/var/nix/profiles/system-1-link | grep -qF ${host.toplevel}")
            machine.succeed("grep -q '^alice:[$]' /mnt/etc/shadow")

        machine.wait_for_unit("multi-user.target")

        ${testScript}
      '';
    };
in
assert refused { keep."/home" = byUuid 3 "ext4"; };
assert refused {
  format."/" = byUuid 2 "ext4";
  keep."/" = byUuid 3 "ext4";
};
assert refused {
  format."/" = {
    device = "/dev/vdb2";
    fsType = "ext4";
  };
};
linkFarmFromDrvs "launcher-os-installer-tests" [
  (installerTest "wholedisk" wholeDisk ''
    with subtest("a wrong name changes nothing"):
        machine.succeed("sgdisk -n1:0:0 /dev/vdb && udevadm settle && mkfs.ext4 -q /dev/vdb1")
        before = machine.succeed("sha256sum /dev/vdb")
        status, output = install(answer="nope")
        assert status != 0, output
        assert "Aborted; nothing was changed." in output, output
        assert machine.succeed("sha256sum /dev/vdb") == before

    with subtest("erases the disk and installs"):
        status, output = install()
        assert status == 0, output
        assert "ERASE EVERYTHING on /dev/vdb" in output, output
        check_installed()
        machine.succeed("grep -q marker /mnt/home/alice/work/launcher-os/marker")
        machine.succeed("test -s /mnt/home/alice/work/launcher-os/hosts/wholedisk/hardware-configuration.nix")
        machine.succeed("test $(stat -c %u:%g /mnt/home/alice/work/launcher-os/marker) = 1000:100")
  '')

  (installerTest "kepthome" keptHome ''
    from difflib import unified_diff

    def stops(**arguments):
        """The installer fails and writes nothing to the disk. Returns its output."""
        written = "sync; udevadm settle; awk '{print $7}' /sys/block/vdb/stat"
        before = machine.succeed(written)
        status, output = install(**arguments)
        assert status != 0, output
        assert machine.succeed(written) == before, "the disk was written to"
        return output

    def refuses(reason, **arguments):
        output = stops(**arguments)
        assert reason in output and "Nothing was changed." in output, output

    machine.succeed(
        "sgdisk -n1:0:+500M -t1:EF00 -u1:${uuid 1} -n2:0:+4G -u2:${uuid 2} -n3:0:0 -u3:${uuid 3} /dev/vdb",
        "udevadm settle",
        "mkfs.vfat /dev/vdb1 && mkfs.ext4 -q -L oldroot /dev/vdb2",
    )

    with subtest("refuses a kept partition with the wrong filesystem"):
        refuses("/home should hold ext4, but holds no known filesystem")
        machine.succeed("mkfs.vfat /dev/vdb3")
        refuses("/home should hold ext4, but holds vfat")
        machine.succeed("wipefs -qa /dev/vdb3 && mkfs.ext4 -q -L home /dev/vdb3")

    with subtest("refuses a missing partition"):
        machine.succeed("sgdisk -u3:${uuid 9} /dev/vdb && udevadm settle")
        refuses("the partition for /home is missing")
        machine.succeed("sgdisk -u3:${uuid 3} /dev/vdb && udevadm settle")

    with subtest("refuses a partition that is in use"):
        machine.succeed("mkdir -p /used && mount -o ro /dev/vdb3 /used")
        refuses("is in use")
        machine.succeed("umount /used")

    with subtest("refuses one partition listed twice"):
        machine.succeed(
            "jq '.keep |= map(if .mountPoint == \"/home\" then .device = \"/dev/disk/by-partuuid/${uuid 2}\" else . end)' "
            "${keptHome.installSettings} > /tmp/twice.json"
        )
        refuses("is listed more than once", settings="/tmp/twice.json")

    with subtest("a mistyped password leaves a new home directory to its user"):
        status, output = install(repeated="typo")
        assert status != 0, output
        machine.succeed("test -e /mnt/home/alice/work/launcher-os/marker")
        others = machine.succeed("find /mnt/home/alice ! -user 1000 -o ! -group 1000")
        assert others == "", others
        machine.succeed("umount -R /mnt")

    def record(home):
        """Everything about the files under a directory, to compare before and after."""
        return machine.succeed(
            f"cd {home} && find . -printf '%p|%y|%U:%G|%m|%s|%T@|%i|%n|%l\\n' | sort"
            # NixOS sets the owner and mode of a user's home directory each time it
            # starts, even to what they already are, so its change time moves.
            " && find . ! -path ./alice -printf '%p|%C@\\n' | sort"
            " && find . -type f -exec sha256sum {} + | sort"
            " && getfacl -Rnp . && getfattr -Rhd -m - ."
        )

    with subtest("an earlier system with files in /home"):
        machine.succeed(
            "mkdir -p /old/root /old/boot /old/home",
            "mount /dev/vdb1 /old/boot && mount /dev/vdb2 /old/root && mount /dev/vdb3 /old/home",
            "rm -r /old/home/alice",
            "mkdir -p /old/boot/EFI/arch && echo loader > /old/boot/EFI/arch/old.efi",
            "echo 'default arch.conf' > /old/boot/loader/loader.conf",
            "echo 'title Old' > /old/boot/loader/entries/nixos-generation-99.conf",
            "echo old > /old/root/old-system",
            "mkdir -p /old/home/alice/docs /old/home/alice/work/launcher-os && cd /old/home/alice"
            " && echo precious > docs/file && ln docs/file docs/hardlink && ln -s /nowhere docs/dangling"
            " && echo mine > work/launcher-os/uncommitted && echo secret > key && touch 'docs/a name with spaces'"
            " && chown -Rh 1000:1000 . && chmod 750 . && chmod 600 key"
            " && echo other > docs/not-alices && chown 1234:5678 docs/not-alices && chmod 4755 docs/not-alices"
            " && setfacl -m u:1234:r docs/file && setfattr -n user.note -v kept key"
            " && touch -d 2001-02-03 docs/file",
            "umount /old/boot /old/root",
        )

    with subtest("formats only the root partition"):
        table = machine.succeed("sgdisk -p /dev/vdb")
        home = record("/old/home")
        assert "uncommitted" in home and "1234:5678|4755" in home and "user.note" in home, home
        machine.succeed("umount /old/home")
        output = stops(answer="nope")
        assert "old-system" in output.split("now holds:")[1].splitlines()[0], output
        assert "Aborted; nothing was changed." in output, output
        status, output = install()
        assert status == 0, output
        erased, kept = output.split("It will KEEP")
        assert "/dev/vdb2" in erased and "/dev/vdb3" not in erased and "/dev/vdb1" not in erased, output
        assert "/dev/vdb1" in kept and "/dev/vdb3" in kept, output
        check_installed()
        assert machine.succeed("sgdisk -p /dev/vdb") == table
        machine.succeed("test ! -e /mnt/old-system")
        machine.succeed("grep -q loader /mnt/boot/EFI/arch/old.efi")
        machine.succeed("grep -q 'default nixos' /mnt/boot/loader/loader.conf")
        machine.succeed("test ! -e /mnt/boot/loader/entries/nixos-generation-99.conf")
        after = record("/mnt/home")
        assert after == home, "\n".join(unified_diff(home.splitlines(), after.splitlines(), lineterm=""))

    with subtest("puts its own checkout outside the home directory"):
        machine.succeed("grep -q marker /mnt/etc/nixos/launcher-os/marker")
        machine.succeed("test -s /mnt/etc/nixos/launcher-os/hosts/kepthome/hardware-configuration.nix")

    with subtest("los bootstrap commits the hardware configuration from that checkout"):
        hardware = "hosts/kepthome/hardware-configuration.nix"
        commit = "git init -q && git add . && git -c user.name=test -c user.email=test@example.com commit -qm start"

        def as_alice(command):
            return machine.succeed(f"su - alice -c '{command}'")

        # This machine stands in for the installed one, whose checkout has the new
        # file uncommitted. The commit needs the name that the dotfiles bring.
        machine.succeed(
            "hostname kepthome && mkdir -p /etc/nixos && cp -a /mnt/etc/nixos/launcher-os /etc/nixos",
            f"cd /etc/nixos/launcher-os && mv {hardware} /tmp/new && echo old > {hardware} && {commit}"
            f" && mv /tmp/new {hardware}",
        )
        as_alice(
            "mkdir dots work && cd dots && git config -f dot_gitconfig user.name Alice"
            f" && git config -f dot_gitconfig user.email alice@example.com && {commit}"
        )

        def bootstraps():
            as_alice("los bootstrap file:///home/alice/dots")
            as_alice(f"cmp /etc/nixos/launcher-os/{hardware} work/launcher-os/{hardware}")
            assert as_alice("git -C work/launcher-os status --porcelain") == ""
            assert "Alice chore(kepthome)" in as_alice("git -C work/launcher-os log -1 --format=\"%an %s\"")

        as_alice("cp -r /etc/nixos/launcher-os work && git -C work/launcher-os checkout -q .")
        bootstraps()
        # A kept home that had no checkout of its own.
        as_alice("rm -rf work")
        bootstraps()
  '')
]

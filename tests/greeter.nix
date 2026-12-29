# Boots the desktop module in a virtual machine and waits for the login screen. Hyprland
# starts whether or not the greeter can draw, so a running greeter proves nothing: what
# counts is that it has a surface on the screen. Run it with `nix build .#greeter-test`;
# needs KVM.
{ testers, launcherOs }:
testers.runNixOSTest {
  name = "launcher-os-greeter";
  # The modules set nixpkgs options.
  node.pkgsReadOnly = false;

  nodes.machine = {
    imports = [ launcherOs ];
    launcher-os = {
      user = "alice";
      desktop.enable = true;
    };
    users.users.alice.isNormalUser = true;
    virtualisation = {
      memorySize = 3072;
      cores = 2;
      # The default display has no DRM driver that Hyprland can use.
      qemu.options = [
        "-vga none"
        "-device virtio-gpu-pci"
      ];
    };
    system.stateVersion = "26.05";
  };

  testScript = ''
    machine.wait_for_unit("greetd.service")
    uid = machine.succeed("id -u greeter").strip()
    runtime = f"/run/user/{uid}"

    with subtest("the greeter draws the login screen"):
        try:
            machine.wait_until_succeeds(
                f"cd {runtime}/hypr/*/ && XDG_RUNTIME_DIR={runtime}"
                " HYPRLAND_INSTANCE_SIGNATURE=$(basename $PWD)"
                " hyprctl layers | grep 'namespace: quickshell'",
                timeout=90,
            )
        except Exception:
            # The greeter keeps its own log, which the journal does not have.
            print(machine.execute(f"cat {runtime}/quickshell/by-id/*/log.log")[1])
            raise
        machine.sleep(5)  # The first frames are a blank cover.
        machine.screenshot("greeter")
  '';
}

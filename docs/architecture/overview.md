# Architecture

A NixOS flake whose modules are composed into hosts, plus a few packaged scripts that install, update and check them.

Current state only. Rationale lives in [decisions](../decisions/); planned work lives in [changes](../changes/).

## Context

```text
 flake inputs ──▶ this flake ──nixos-rebuild──▶ host system
 (nixpkgs, Hyprland,   │                            │
  DMS, Vicinae,        │                            └─ /etc/launcher-os/hypr
  Handy, disko)        │                                       ▲
                       └─ los ──runs──▶ chezmoi ──▶ $HOME ──loads
```

- **The dotfiles repository** owns `$HOME`. Its Hyprland configuration loads the files this flake delivers to `/etc/launcher-os/hypr`.
- **Binary caches** for Hyprland and Vicinae are configured by the desktop module.
- **GitHub Actions** checks pull requests and refreshes `flake.lock` weekly.

## Components

- **`flake.nix`** declares the inputs, exports `nixosModules.default`, defines each host through `mkHost`, and exposes the `install` and `check` apps, the virtual machine tests and the formatter.
- **`modules/`** holds the features. `base.nix` is unconditional: boot loader, networking, audio, Bluetooth, fonts, the primary user, a tmux service and command-line tools. `desktop.nix`, `dev.nix`, `apps.nix`, `gaming.nix`, `printing.nix`, `laptop.nix`, `local-llm.nix` and `remote-access.nix` each act only when enabled. `install.nix` collects what the installer needs to know about a host. `default.nix` imports all of them with the DMS, Vicinae and Handy modules.
- **`hosts/<name>/`** holds one machine: `default.nix` (kernel, hardware, enabled modules), `disk.nix` (disk layout) and `hardware-configuration.nix` (generated). `madthinkpad` is a laptop. `madxp` is a desktop, with files of its own for recovering its graphics card, for reaching it when the screen is black and for the greeter's monitor layout. It is described but not installed yet, so its hardware file is written by hand until the installer replaces it.
- **`pkgs/`** wraps shell scripts with their dependencies: `los`, `launcher-os-check` and the installer from `pkgs/`, and launch-or-focus, restart-app and the web app installer from `bin/`.
- **The installer** is two scripts. `launcher-os-install` fetches the repository and builds the host's settings file. `launcher-os-install-host` does the rest from that file, without needing a network of its own.
- **`tests/`** runs in virtual machines. `installer.nix` installs small hosts with `launcher-os-install-host`, and runs `los bootstrap` after one of them. `services.nix` runs the services that hosts add for themselves, with stand-ins for the hardware, the model and the base module. `greeter.nix` boots the desktop module and waits for the login screen.
- **`default/hypr/`** holds the Hyprland defaults, in Lua.
- **`.githooks/` and `.github/workflows/`** run the check command.
- **`install/`** is the Arch installer. Nothing in the flake uses it. It is still linted.

## Domain Model

- A **host** imports every **module** and enables some of them. It names one primary user, whom modules add to the groups they need.
- A host either declares a whole disk with disko, or lists existing partitions to format and to keep. It cannot do both. madthinkpad has a 1G boot partition, 36G swap (the resume device), a 187G root and `/home` on the rest. madxp formats its root, keeps `/boot` and `/home`, and mounts a second disk at `/mnt/storage`, which the installer does not touch.
- Building a host produces a **generation**.

## Contracts

- **Module options:** `launcher-os.user`, and `launcher-os.<name>.enable` for `desktop`, `dev`, `apps`, `gaming`, `printing`, `laptop`, `localLlm` and `remoteAccess`. `launcher-os.install.format` and `launcher-os.install.keep` list partitions by mount point.
- **`/etc/launcher-os/hypr`:** `autostart.lua`, `env.lua`, `bindings.lua`, `bindings/wm.lua` and `bindings/media.lua`, loaded by the dotfiles.
- **`localhost:8082`:** the language model server, on hosts with `localLlm`. Its OpenAI-compatible interface is what local applications are configured with.
- **`localhost:5432`:** the database, on hosts with `dev`. Applications connect as the `app` role, whose password is in `modules/dev.nix` in the clear; the primary user is a superuser over the local socket.
- **`PRISMA_SCHEMA_ENGINE_BINARY`, `PRISMA_QUERY_ENGINE_BINARY`, `PRISMA_QUERY_ENGINE_LIBRARY` and `PRISMA_FMT_BINARY`:** where Prisma's engines are, on hosts with `dev`. They name the Prisma 6 engines from nixpkgs; a project on another major version sets them for itself.
- **Commands the dotfiles and users call:** `los`, `launch-os-launch-or-focus.sh`, `launch-os-restart-app.sh` and `launcher-os-install-webapp`.
- **F13** is sent by right Alt on the external keyboard. The dotfiles use it as a leader key.
- **What the installer reads from a host:** the JSON file `system.build.installSettings`, with the host name, the user, any extra binary caches, and either the target disk with the script that erases it or the lists of partitions to format and to keep.
- **`/etc/nixos/launcher-os`:** the installer's checkout, on a host whose home directory was kept. `los bootstrap` copies the hardware configuration from it.
- **Environment variables:** `LAUNCHER_OS_FLAKE` for `los`; `LAUNCHER_OS_REPO` and `LAUNCHER_OS_BRANCH` for the installer.

## Invariants

- **Hyprland, DMS, Vicinae and Handy do not follow the base nixpkgs.** Held by `flake.nix`; the lock file checker in CI is advisory for this reason.
- **Graphics libraries come from the base nixpkgs,** not from Hyprland's, so that programs built from the base can load them. Held by `modules/desktop.nix`.
- **The greeter draws a login screen at boot.** Checked by the greeter test.
- **The greeter is a package of its own, separate from the shell,** and its module builds it against the base nixpkgs even though its input keeps its own. Held by the `dank-greeter` input in `flake.nix` and `modules/desktop.nix`.
- **A disabled module changes nothing.** Held by `lib.mkIf` in each module. The desktop module also turns off the Vicinae input server, which its upstream module enables by default.
- **Hooks and CI run the same gates, except the virtual machine tests.** Both call `nix run .#check`. Only CI runs `nix build .#installer-test`, `nix build .#services-test` and `nix build .#greeter-test`, which need KVM. The first two run on every pull request; the greeter test takes about half an hour, so it runs only when a change can reach the login screen, and on request.
- **The installer writes nothing to a home directory that already exists.** Checked by the installer test.
- **Every host evaluates.** Checked by `nix run .#check -- --full`.
- **The flake has no `checks` output,** so `nix flake check` builds nothing.

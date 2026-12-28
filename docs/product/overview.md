# launcher-os

A NixOS flake that builds a Hyprland and DankMaterialShell workstation.

## Vision

launcher-os is for a developer who wants their machines to be set up the same way and to stay that way. Everything installed on a system is declared in one repository, and changing that repository is the only way to install anything, so the description cannot drift from the machine.

The difference between two machines is the difference between two short files. A change is applied with one command and undone from the boot menu.

## Users

- **Machine owner:** installs a host, adds software and services to it, and uses it every day.
- **Module user:** imports the exported modules into their own flake.

## Capabilities

- [Machine install](capabilities/machine-install.md): Turns a blank machine into a configured host from a NixOS ISO, then finishes the setup after the first login.
- [System updates](capabilities/system-updates.md): Applies configuration changes to a running host, keeps its inputs current, and makes a bad update easy to undo.
- [Desktop session](capabilities/desktop-session.md): Provides the graphical session on hosts with `launcher-os.desktop.enable`: login, window manager, shell, launcher and key bindings.
- [Web apps](capabilities/web-apps.md): Installs websites as applications with their own window, icon and link handling, and focuses them if they are already open.
- [Development environment](capabilities/development-environment.md): Provides containers, a local database, language runtimes, coding agents and Android device tools on hosts with `launcher-os.dev.enable`.
- [Gaming](capabilities/gaming.md): Runs Steam games on hosts with `launcher-os.gaming.enable`.
- [Local language model](capabilities/local-language-model.md): Serves a language model on the machine itself on hosts with `launcher-os.localLlm.enable`.
- [Device support](capabilities/device-support.md): Makes audio, Bluetooth, printers, scanners, laptop power and remote network access work on a host, and works around madxp's hardware faults.
- [Quality gates](capabilities/quality-gates.md): Checks the repository the same way by hand, in git hooks and in CI, so that broken configuration is caught before a machine is rebuilt.

## Non-goals

- **Managing the home directory.** chezmoi does that, from a separate repository. home-manager is not used.
- **Managing language runtimes.** mise does that.
- **Development shells per project.** Possible later, for repositories we own.
- **Rolling releases for the whole system.** Only the desktop floats.
- **Building hosts in CI.**
- **Routing links to web apps by address, or default key bindings for web apps.** Bindings belong to the dotfiles.

## Known limitations

- **The target disk is fixed per host.** If a machine's disk is not at the path its host declares, the installer shows the wrong disk or stops. Decline the confirmation, correct the host's `disk.nix`, push, and run it again.
- **The primary user's ID is always 1000, and the time zone and locale are fixed.** Another user of the modules has to override them.
- **Weekly `flake.lock` pull requests are not checked automatically.** The weekly job's own gates run against `main`, and the pull request's checks wait for approval. Approve them, or run `nix run .#check -- --full` on the branch, before merging.

## Glossary

- **Host:** one machine and its configuration, in `hosts/<name>/`. _Avoid:_ box, node
- **Module:** a file in `modules/` that provides one feature, turned on by a **host**. _Avoid:_ role, profile
- **Dotfiles:** the separate chezmoi repository that owns the home directory. _Avoid:_ home config
- **Shell:** in the desktop sense, DankMaterialShell: the bar, notifications, control center and lock screen. The command-line shell is written as zsh.
- **Launcher:** the application launcher, Vicinae. It is unrelated to the name launcher-os. _Avoid:_ runner
- **Web app:** a website installed as an application with its own window. _Avoid:_ SSB, PWA
- **Gate:** a check that has to pass before a commit, push or merge.
- **Generation:** one built version of a **host**, selectable in the boot menu.

# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
There are no versions: a host runs a generation, picked from the boot menu.

## [Unreleased]

### Changed

- The base system is NixOS 26.11, up from 26.05. On madthinkpad the kernel moves
  from 7.3 to 7.4; PostgreSQL stays on 18. `system.stateVersion` stays at 26.05.
- The login screen test runs in a workflow of its own, and only when a change can
  reach the login screen, rather than on every pull request. It takes about half
  an hour, because it realises the whole desktop closure on a runner. It can also
  be started by hand from the Actions tab.

### Added

- `adb` and `fastboot` on hosts with `launcher-os.dev.enable`, so a connected
  Android device can be talked to without `sudo`.
- A PostgreSQL role named `app` for applications to connect as, over a loopback
  TCP connection, instead of running as the owner's superuser account. It can
  create its own databases, so a framework's `db:create` works. Its password is
  in the repository in the clear, and the database is not reachable from outside
  the machine.

### Fixed

- madxp's graphics card fan no longer runs at full speed when both monitors are
  turned off. The card powered itself down whenever no display was lit, and
  nothing controlled the fan while it was down. It now stays powered while the
  machine is awake.
- The login screen appears again on hosts whose desktop is newer than their base
  system. The graphics driver came from Hyprland's packages and had become too new
  for the greeter to load, so the machine booted to a cursor on an empty desktop.
  The driver now comes from the base system.
- The login screen appears again. DankMaterialShell 2.0 moved the greeter out of
  the shell package into a repository of its own, so the greeter the system was
  starting no longer existed and the machine booted to a blank screen. Existing
  greeter settings, wallpaper and colours carry over.
- Prisma generates a client and runs migrations on hosts with
  `launcher-os.dev.enable`. Prisma publishes no engine for NixOS and refuses to
  download one, so the system supplies the engines nixpkgs builds, for Prisma 6.
  A project on another major version sets the same variables itself.
- Ruby installed by mise starts. It needs two shared libraries that the other
  runtimes do not, and without them the interpreter stopped before running
  anything.
- Web apps open on a machine whose recorded default browser belongs to another
  distribution. The launcher entry used to be built on a browser command that
  was not installed, so opening it did nothing.

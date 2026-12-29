# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
There are no versions: a host runs a generation, picked from the boot menu.

## [Unreleased]

### Added

- `adb` and `fastboot` on hosts with `launcher-os.dev.enable`, so a connected
  Android device can be talked to without `sudo`.
- A PostgreSQL role named `app` for applications to connect as, over a loopback
  TCP connection, instead of running as the owner's superuser account. It can
  create its own databases, so a framework's `db:create` works. Its password is
  in the repository in the clear, and the database is not reachable from outside
  the machine.

### Fixed

- The greeter draws its login screen. It runs as a user that arrives with no
  supplementary groups, so it opened no DRM device and rendered in software,
  which left the compositor running behind a cursor on an empty desktop with
  nothing to log in to. It is now in `video` and `render`.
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

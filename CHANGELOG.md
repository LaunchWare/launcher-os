# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
There are no versions: a host runs a generation, picked from the boot menu.

## [Unreleased]

### Added

- `adb` and `fastboot` on hosts with `launcher-os.dev.enable`, so a connected
  Android device can be talked to without `sudo`.

### Fixed

- Ruby installed by mise starts. It needs two shared libraries that the other
  runtimes do not, and without them the interpreter stopped before running
  anything.
- Web apps open on a machine whose recorded default browser belongs to another
  distribution. The launcher entry used to be built on a browser command that
  was not installed, so opening it did nothing.

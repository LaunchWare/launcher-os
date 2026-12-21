# Machine install

Turns a blank machine into a configured host from a NixOS ISO, then finishes the setup after the first login.

The installer is `nix run <flake>#install -- <host>`. The steps to follow by hand are in the [README](../../../README.md#installing-a-machine).

## Requirements

### Requirement: Settings come from the host

The system SHALL read the target disk, the primary user and the binary caches from the named host's own configuration.

#### Scenario: Installing madthinkpad

- **Given** the host `madthinkpad` declares `/dev/nvme0n1`
- **When** the installer runs for `madthinkpad`
- **Then** it targets `/dev/nvme0n1` and no disk is given by hand

### Requirement: Source of the configuration

The system SHALL install from the `main` branch of the launcher-os repository, unless `LAUNCHER_OS_BRANCH` or `LAUNCHER_OS_REPO` names another.

#### Scenario: Installing from a branch

- **Given** `LAUNCHER_OS_BRANCH` is set to `my-branch`
- **When** the installer runs
- **Then** it clones and installs `my-branch`

### Requirement: Confirmation before erasing

The system SHALL show what it is about to erase, and SHALL NOT change the disk until the user types the host name.

#### Scenario: Wrong name

- **Given** the installer is waiting for confirmation
- **When** the user types anything other than the host name
- **Then** it exits with an error and the disk is unchanged

### Requirement: Whole-disk install

For a host that keeps no partitions, the system SHALL erase every partition on the target disk and create the layout the host declares.

#### Scenario: Disk with existing data

- **Given** the target disk holds partitions with data, and the host keeps none
- **When** the user confirms
- **Then** all of them are destroyed, including any `/home`

### Requirement: Root access required

The system SHALL refuse to run without root privileges or without a host name.

#### Scenario: Run as a normal user

- **Given** the installer is started without `sudo`
- **When** it begins
- **Then** it exits with an error before cloning or changing anything

### Requirement: Hardware configuration recorded

The system SHALL generate the hardware configuration on the machine and save it in a checkout of the repository on the installed system: at `~/work/launcher-os` for a new home directory, or at `/etc/nixos/launcher-os` when the user's home directory already exists.

#### Scenario: After an install

- **Given** an install that created the user's home directory has finished
- **When** the user logs in
- **Then** `~/work/launcher-os` holds the repository with the generated `hardware-configuration.nix`

#### Scenario: The home directory was kept

- **Given** a kept `/home` where the user already has a `~/work/launcher-os`
- **When** the install has finished
- **Then** that checkout is unchanged, and the generated file is in the one under `/etc/nixos/launcher-os`

### Requirement: User password only

The system SHALL ask for the primary user's password and SHALL NOT set one for root.

#### Scenario: Administration

- **Given** a newly installed machine
- **When** the user needs root access
- **Then** they use `sudo` with their own password

### Requirement: First-login setup

`los bootstrap <dotfiles-repo-url>` SHALL apply the dotfiles, install the mise toolchains, commit the hardware configuration if it changed, and create the default web apps where the desktop is enabled.

#### Scenario: First login

- **Given** a newly installed desktop machine
- **When** the user runs `los bootstrap` with their dotfiles repository
- **Then** the dotfiles are applied before the commit is made, and GMail, Google Calendar and Zoom are in the launcher

#### Scenario: No repository given

- **Given** any machine
- **When** the user runs `los bootstrap` alone
- **Then** it prints its usage and changes nothing

### Requirement: Kept partitions

For a host that chooses its partitions, the system SHALL format only the ones the host lists to format, and SHALL list what it will format and what it will keep before asking for confirmation. It SHALL NOT change the partition table. Files on a kept partition stay as they are, except that NixOS adds its boot files to a kept `/boot`.

#### Scenario: Reinstalling with an existing home

- **Given** a host that keeps `/home`, and a disk whose `/home` holds files
- **When** the user confirms the install
- **Then** the root filesystem is formatted, and the files in `/home` are unchanged

#### Scenario: Another system's boot files

- **Given** a host that keeps `/boot`, where another system has its boot files
- **When** the user confirms the install
- **Then** those files are still there beside the ones NixOS adds

### Requirement: Unexpected disks refused

The system SHALL stop before changing anything if a partition a host lists is missing or mounted, if a kept partition has another filesystem than the host expects, or if two entries are the same partition.

#### Scenario: The kept partition is not there

- **Given** a host that keeps `/home`, and a disk without that partition
- **When** the installer runs
- **Then** it exits with an error and the disk is unchanged

### Requirement: Existing home left alone

The system SHALL NOT write to a home directory that already exists on a kept partition, and SHALL NOT change the owner or permissions of anything in it. NixOS sets the group and mode of the home directory itself, to the user's group and `homeMode` (700 by default), so the host SHALL declare the ones the directory already has.

#### Scenario: Files of several owners

- **Given** a kept `/home` with files that belong to different users and groups
- **When** the install has finished
- **Then** every file has the same contents, owner, permissions and times as before

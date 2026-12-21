# Spec Changes: nixos-migration

## capabilities/machine-install.md

### MODIFIED Requirement: Confirmation before erasing

The system SHALL show what it is about to erase, and SHALL NOT change the disk until the user types the host name.

#### Scenario: Wrong name

- **Given** the installer is waiting for confirmation
- **When** the user types anything other than the host name
- **Then** it exits with an error and the disk is unchanged

### MODIFIED Requirement: Whole-disk install

For a host that keeps no partitions, the system SHALL erase every partition on the target disk and create the layout the host declares.

#### Scenario: Disk with existing data

- **Given** the target disk holds partitions with data, and the host keeps none
- **When** the user confirms
- **Then** all of them are destroyed, including any `/home`

### ADDED Requirement: Kept partitions

For a host that chooses its partitions, the system SHALL format only the ones the host lists to format, and SHALL list what it will format and what it will keep before asking for confirmation. It SHALL NOT change the partition table. Files on a kept partition stay as they are, except that NixOS adds its boot files to a kept `/boot`.

#### Scenario: Reinstalling with an existing home

- **Given** a host that keeps `/home`, and a disk whose `/home` holds files
- **When** the user confirms the install
- **Then** the root filesystem is formatted, and the files in `/home` are unchanged

#### Scenario: Another system's boot files

- **Given** a host that keeps `/boot`, where another system has its boot files
- **When** the user confirms the install
- **Then** those files are still there beside the ones NixOS adds

### ADDED Requirement: Unexpected disks refused

The system SHALL stop before changing anything if a partition a host lists is missing or mounted, if a kept partition has another filesystem than the host expects, or if two entries are the same partition.

#### Scenario: The kept partition is not there

- **Given** a host that keeps `/home`, and a disk without that partition
- **When** the installer runs
- **Then** it exits with an error and the disk is unchanged

## capabilities/quality-gates.md

### ADDED Requirement: Installer test

CI SHALL install small test hosts onto disk images in a virtual machine, on pull requests and on pushes to `main`, and SHALL fail if the result is not what the installer promises.

#### Scenario: The installer breaks

- **Given** a pull request after which the installer no longer completes
- **When** CI runs
- **Then** the installer check fails

## capabilities/gaming.md

New capability. Summary: Runs Steam games on hosts with `launcher-os.gaming.enable`.

### ADDED Requirement: Steam with an existing library

The system SHALL provide Steam, and SHALL run games from a library on a separately mounted disk.

#### Scenario: Library kept from another system

- **Given** a Steam library on `/mnt/storage`
- **When** the user adds it in Steam
- **Then** its games are listed as installed and start

## capabilities/local-language-model.md

New capability. Summary: Serves a language model on the machine itself on hosts with `launcher-os.localLlm.enable`.

### ADDED Requirement: Model server on demand

The system SHALL start the model server when a local application first connects to it.

#### Scenario: First request

- **Given** a logged-in user and a model server that is not running
- **When** an application sends a request
- **Then** the server starts and answers it

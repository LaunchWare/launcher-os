# Spec Changes: nixos-migration

## capabilities/machine-install.md

### MODIFIED Requirement: Whole-disk install

For a host that keeps no partitions, the system SHALL erase every partition on the target disk and create the layout the host declares.

#### Scenario: Disk with existing data

- **Given** the target disk holds partitions with data, and the host keeps none
- **When** the user confirms
- **Then** all of them are destroyed, including any `/home`

### ADDED Requirement: Kept partitions

For a host that declares partitions to keep, the system SHALL format only the others, SHALL list both groups before asking for confirmation, and SHALL stop before changing anything if a partition to be kept is missing or has an unexpected filesystem.

#### Scenario: Reinstalling with an existing home

- **Given** a host that keeps `/home`, and a disk whose `/home` holds files
- **When** the user confirms the install
- **Then** the root filesystem is formatted, and the files in `/home` are unchanged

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

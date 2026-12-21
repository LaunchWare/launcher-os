# System updates

Applies configuration changes to a running host, keeps its inputs current, and makes a bad update easy to undo.

## Requirements

### Requirement: One command to apply

`los switch` SHALL rebuild and activate the configuration of the host it runs on, then apply the dotfiles.

#### Scenario: Adding a package

- **Given** a package was added to a module in the local checkout
- **When** the user runs `los switch`
- **Then** the package is installed with no second step

#### Scenario: The rebuild fails

- **Given** the configuration does not build
- **When** the user runs `los switch`
- **Then** it stops with an error and does not apply the dotfiles

### Requirement: Location of the flake

`los` SHALL use the flake at `~/work/launcher-os`, unless `LAUNCHER_OS_FLAKE` names another.

#### Scenario: Another checkout

- **Given** `LAUNCHER_OS_FLAKE` points to a second checkout
- **When** the user runs `los switch`
- **Then** the host is built from that checkout

### Requirement: Rollback from the boot menu

The system SHALL keep up to 20 earlier configurations selectable in the boot menu.

#### Scenario: A bad update

- **Given** the current configuration does not work
- **When** the user reboots and selects an earlier entry
- **Then** the machine runs the earlier configuration

### Requirement: Weekly input updates

The system SHALL open or refresh a pull request that updates `flake.lock` every Monday.

#### Scenario: Inputs have moved

- **Given** a newer version of an input is available
- **When** the weekly job runs
- **Then** a pull request with the new lock is open

# Quality gates

Checks the repository the same way by hand, in git hooks and in CI, so that broken configuration is caught before a machine is rebuilt.

## Requirements

### Requirement: One gate command

`nix run .#check` SHALL check Nix formatting and lint, shell scripts, GitHub workflows and Lua syntax, and SHALL exit with an error if any check fails.

#### Scenario: Several problems

- **Given** a Nix file that is badly formatted and a Lua file with a syntax error
- **When** the command runs
- **Then** both are reported before it exits with an error

### Requirement: Host evaluation

With `--full`, the command SHALL also evaluate every host.

#### Scenario: A misspelled option

- **Given** a host sets an option that does not exist
- **When** the command runs with `--full`
- **Then** it fails and names the host

### Requirement: Staged files only

With `--staged`, the command SHALL choose the files to check from the git index. The statix lint SHALL still cover the whole tree when a Nix file is staged.

#### Scenario: Unrelated file

- **Given** an unstaged Lua file has a syntax error
- **When** the command runs with `--staged`
- **Then** that file is not checked

### Requirement: Git hooks

In a clone where `core.hooksPath` is `.githooks`, the staged checks SHALL run before a commit and the full checks before a push.

#### Scenario: A bad push

- **Given** a commit whose host does not evaluate
- **When** the user pushes
- **Then** the push is stopped

### Requirement: Checks in CI

The system SHALL run the full command and `nix flake check` on pull requests and on pushes to `main`, and SHALL NOT build a host.

#### Scenario: A pull request

- **Given** a pull request that breaks formatting
- **When** CI runs
- **Then** the check fails

### Requirement: Generated files exempt

The system SHALL NOT format or lint a host's generated `hardware-configuration.nix` with nixfmt or deadnix.

#### Scenario: New hardware scan

- **Given** a regenerated hardware configuration
- **When** the gates run
- **Then** its formatting is not reported

### Requirement: Installer test

CI SHALL install small test hosts onto disk images in a virtual machine, on pull requests and on pushes to `main`, and SHALL fail if the result is not what the installer promises.

#### Scenario: The installer breaks

- **Given** a pull request after which the installer no longer completes
- **When** CI runs
- **Then** the installer check fails

### Requirement: Services test

CI SHALL run the services that hosts add for themselves in a virtual machine, with stand-ins for the hardware and the model, on pull requests and on pushes to `main`.

#### Scenario: A service stops working

- **Given** a pull request after which the first request no longer starts the model server
- **When** CI runs
- **Then** the services check fails

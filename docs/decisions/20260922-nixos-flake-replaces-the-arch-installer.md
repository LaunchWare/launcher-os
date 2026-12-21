# A NixOS flake replaces the Arch installer

| Status | accepted |
| :-- | :-- |
| Date | 2026-09-22 |
| Change | none (recorded at onboarding from `docs/archive/20261103-nixos-migration/05-nixos-migration.md`) |
| Supersedes | |
| Superseded by | |

## Context

Two machines should be set up the same way. Under the Arch installer, installing a package and recording it in a manifest were separate steps, so the record was skipped. The manifests listed drivers for hardware the machines did not have and omitted software and services in daily use, and nothing compared them with reality.

## Decision

Machines are built from a NixOS flake. `nixos-rebuild switch` is the only way to install system software, so editing the manifest is the install.

## Alternatives Considered

- **Keep the pacman manifests:** they drift, because nothing forces them to be edited and nothing removes what they no longer list.
- **One manifest that generates both pacman and Nix:** package names do not map one to one, and the translation layer would serve a system due to be deleted.

## Consequences

- The difference between two machines is the difference between two host files.
- An update is undone by booting the previous generation or reverting `flake.lock`.
- The Arch installer in `install/` is superseded.
- Running NixOS and Arch side by side for good is worse than either, so the remaining Arch machine is to be migrated.

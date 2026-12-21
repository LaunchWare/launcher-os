# One enable flag per module

| Status | accepted |
| :-- | :-- |
| Date | 2026-09-22 |
| Change | none (recorded at onboarding from `docs/archive/20261103-nixos-migration/05-nixos-migration.md`) |
| Supersedes | |
| Superseded by | |

## Context

Hosts need to differ in a way that is visible, and unused options tend to go stale.

## Decision

Every module is always imported and does nothing until its `launcher-os.<name>.enable` flag is set. A module owns its whole feature: packages, services and configuration together. Another option is added only when a second host needs to differ.

## Alternatives Considered

- **Finer options from the start:** for example a shell choice or a Docker switch. Speculative options are how such repositories rot.

## Consequences

- A host file reads as a list of features.
- Features that share a module are turned on together: `dev` brings both Docker and PostgreSQL.
- `nixosModules.default` is exported, so another flake can use the modules.

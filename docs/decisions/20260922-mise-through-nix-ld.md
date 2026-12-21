# mise toolchains through nix-ld

| Status | accepted |
| :-- | :-- |
| Date | 2026-09-22 |
| Change | none (recorded at onboarding from `docs/archive/20261103-nixos-migration/05-nixos-migration.md`) |
| Supersedes | |
| Superseded by | |

## Context

mise installs precompiled language runtimes that expect a standard Linux loader, which NixOS does not have.

## Decision

mise keeps managing language runtimes. nix-ld supplies the loader and an explicit list of shared libraries.

## Alternatives Considered

- **Replace mise with Nix:** mise works on macOS and for collaborators on projects that do not use Nix.

## Consequences

- The library list is maintained by hand. The default list has no graphics, Wayland or NSS libraries, so failures are obscure when an entry is missing; `LD_DEBUG=libs <binary>` finds it.
- Native npm packages and Ruby gems depend on the same list.
- Per-project development shells are deferred. They would come back for repositories we own, separately from the migration.

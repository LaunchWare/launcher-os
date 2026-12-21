# CI stops at evaluation

| Status | accepted |
| :-- | :-- |
| Date | 2026-10-01 |
| Change | none (recorded at onboarding from commits `62f06f2` and `6a48b7d`) |
| Supersedes | |
| Superseded by | |

## Context

The madthinkpad system is about 23.5 GiB. A GitHub-hosted runner has about 14 GiB of disk.

## Decision

CI evaluates every host and builds none. A system is built on the machine that will boot it.

## Alternatives Considered

- **A self-hosted runner, or pushing builds to a binary cache:** the only ways to build in CI, and not worth it for one laptop.

## Consequences

- A change can pass CI and still fail to build.
- The flake has no `checks` output. One that reached the desktop would make `nix flake check` build it.
- `nix flake check` runs without `--no-build`, because evaluating Hyprland reads a file from its fetched source.

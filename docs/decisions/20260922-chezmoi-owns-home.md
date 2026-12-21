# chezmoi owns the home directory

| Status | accepted |
| :-- | :-- |
| Date | 2026-09-22 |
| Change | none (recorded at onboarding from `docs/archive/20261103-nixos-migration/05-nixos-migration.md`) |
| Supersedes | |
| Superseded by | |

## Context

System configuration and dotfiles need one owner each. The dotfiles already live in a chezmoi repository that also serves macOS and was not what was broken.

## Decision

This flake owns the system: hardware, services, packages and `/etc`. chezmoi, from a separate repository, owns `$HOME`. The two meet at `/etc/launcher-os/hypr`, which this flake delivers and the dotfiles load.

## Alternatives Considered

- **home-manager:** chezmoi already covers `$HOME`, works on macOS, and suits collaborators who do not use Nix.

## Consequences

- Applying a change can take two steps; `los switch` runs both.
- Files under `$HOME` are not written by NixOS modules.
- Moving or renaming a file in `/etc/launcher-os/hypr` breaks the dotfiles.

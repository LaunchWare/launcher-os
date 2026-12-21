# One quality gate command

| Status | accepted |
| :-- | :-- |
| Date | 2026-10-01 |
| Change | none (recorded at onboarding from commits `a64e203`, `62f06f2` and `6812cd6`) |
| Supersedes | |
| Superseded by | |

## Context

Formatting, lint and evaluation checks run in git hooks and in CI. If each defines its own list, they come to disagree.

## Decision

`nix run .#check` defines every gate. Hooks and CI call it. Linters are pinned by `flake.lock`. File checks run on commit; host evaluation, which is slow and not cached, runs on push.

## Alternatives Considered

- **husky:** an npm package whose job is to set one git option, in a repository with no JavaScript.
- **Formatting Lua with stylua:** it disagrees with all of the hand-formatted Hyprland files, so Lua is checked for syntax only.

## Consequences

- A new kind of check is added in one place.
- Hooks are opt-in per clone, through `core.hooksPath`.
- Shell scripts are held to errors, not warnings.
- Generated hardware configuration is exempt.

# Vicinae as the launcher

| Status | accepted |
| :-- | :-- |
| Date | 2025-11-26 |
| Change | none (recorded at onboarding from commit `b37df5c`) |
| Supersedes | |
| Superseded by | |

## Context

The desktop needs a keyboard-driven application launcher that works on Wayland.

## Decision

Vicinae is the launcher. It runs as a server started with the session and is toggled by a key binding.

## Alternatives Considered

- **Walker:** the original launcher, also used by Omarchy, and replaced by Vicinae. The reason was not written down.

## Consequences

- Applications appear in the launcher through ordinary desktop entries, so anything that writes one is launchable.
- Vicinae skips an icon theme directory with no `index.theme`, so tools that install icons have to provide one.

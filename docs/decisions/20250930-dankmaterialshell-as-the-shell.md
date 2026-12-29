# DankMaterialShell as the desktop shell

| Status | accepted |
| :-- | :-- |
| Date | 2025-09-30 |
| Change | none (recorded at onboarding from commit `363a4f7` and `docs/archive/20250919-tool-specifications/01-tool-specifications.md`) |
| Supersedes | |
| Superseded by | |

## Context

Hyprland is a compositor only. A bar, notifications, a lock screen and device controls have to come from somewhere else.

## Decision

DankMaterialShell (DMS) provides the bar, notifications, control center and lock screen. Key bindings reach it through `dms ipc`.

## Alternatives Considered

- **Waybar with Mako:** the original choice of bar and notification daemon, replaced by DMS. The reason was not written down.

## Consequences

- One component owns the shell surface, so separate bar and notification daemons are not added.
- DMS moves quickly and depends on recent Hyprland and Quickshell; see [stable base, floating desktop](20260922-stable-base-floating-desktop.md).
- The greeter used to run from the same DMS package as the shell. DMS 2.0 moved it out; see [the greeter comes from dux-greeter](20261228-greeter-from-dux-greeter.md).

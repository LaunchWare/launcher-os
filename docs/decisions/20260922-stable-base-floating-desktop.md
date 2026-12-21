# Stable base, floating desktop

| Status | accepted |
| :-- | :-- |
| Date | 2026-09-22 |
| Change | none (recorded at onboarding from `docs/archive/20261103-nixos-migration/05-nixos-migration.md`) |
| Supersedes | |
| Superseded by | |

## Context

The kernel, services and toolchains benefit from a tested release. The Hyprland desktop needs newer software: DMS relies on recent Quickshell features.

## Decision

The base is a stable NixOS release. Hyprland, DMS, Vicinae and Handy are flake inputs that each keep their own nixpkgs. Hyprland supplies its own mesa. A few fast-moving packages come from nixpkgs-unstable.

## Alternatives Considered

- **Rolling everything:** moves the kernel, Docker and PostgreSQL as often as the window manager.
- **Every input follows the stable nixpkgs:** a documented cause of Hyprland build failures and binary cache misses.

## Consequences

- The binary caches for Hyprland and Vicinae have to be configured, or those are compiled locally.
- The lock file holds several nixpkgs revisions, which flake checkers report. That check is advisory.
- Versions of Hyprland, Quickshell and DMS can drift out of step with each other.
- If hyprland-plugins is ever added, it has to follow the Hyprland input.

# Graphics libraries come from the base system

| Status | accepted |
| :-- | :-- |
| Date | 2026-12-29 |
| Change | none (direct change) |
| Supersedes | "Hyprland supplies its own mesa" in [stable base, floating desktop](20260922-stable-base-floating-desktop.md) |
| Superseded by | |

## Context

The desktop module installed the mesa from Hyprland's nixpkgs for the whole system, as the Hyprland wiki advises. Every graphical program loads that mesa into its own process, including those built from the base nixpkgs.

A library built against a newer glibc cannot be loaded by a program running on an older one. In December 2026 Hyprland's nixpkgs moved to glibc 2.44 while the base was NixOS 26.05, on 2.42. The greeter could no longer load the driver, so Hyprland started and no login screen appeared. Xwayland lost its graphics acceleration the same way.

The other direction works: a program on a newer glibc loads a mesa built against an older one.

## Decision

`hardware.graphics` uses the base system's mesa. Hyprland keeps its own nixpkgs for everything else. The base moves to each new NixOS release soon after it comes out, so that its mesa stays recent.

## Alternatives Considered

- **Keeping Hyprland's mesa, and upgrading the base to match:** works until Hyprland's nixpkgs moves to the next glibc, and then the login screen disappears again.
- **An older Hyprland:** freezes the window manager to suit the base.
- **Hyprland on the base nixpkgs:** already ruled out in the record above, for build failures and binary cache misses.
- **Building only the greeter from Hyprland's nixpkgs:** the login screen returns, but Xwayland and other graphical programs from the base stay broken.

## Consequences

- An update of Hyprland alone can no longer stop programs from the base from loading the driver.
- Between NixOS releases, mesa can be older than the one Hyprland was built with. If Hyprland comes to need a newer mesa, this has to be revisited.
- The local language model uses the base's mesa too, through Vulkan.
- `nix build .#greeter-test` boots the desktop and fails if the login screen is not drawn. It runs in a workflow of its own, because the desktop nearly fills a runner's disk and realising it takes about half an hour, and only on the changes that can reach the login screen.

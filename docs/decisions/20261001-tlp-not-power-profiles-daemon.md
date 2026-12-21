# TLP, not power-profiles-daemon

| Status | accepted |
| :-- | :-- |
| Date | 2026-10-01 |
| Change | none (recorded at onboarding from `modules/laptop.nix`, commit `b688b2c`) |
| Supersedes | |
| Superseded by | |

## Context

On battery, typing felt late. The balanced profile of power-profiles-daemon kept a 5.0 GHz processor at a peak of 2.2 GHz, with no thermal or power limit in play.

## Decision

Laptops use TLP, tuned so that short bursts ramp quickly on battery and Wi-Fi and PCIe power saving do not add latency.

## Alternatives Considered

- **power-profiles-daemon:** it has nothing between its balanced profile and full performance, and no configuration to add one.
- **thermald:** it refuses to run on this ThinkPad, whose firmware manages temperature itself.

## Consequences

- Some battery life is traded for responsiveness.
- The two power daemons are mutually exclusive, so the desktop shell cannot switch power profiles through power-profiles-daemon.

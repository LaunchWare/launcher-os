# DMS manages Bluetooth

| Status | accepted |
| :-- | :-- |
| Date | 2026-10-01 |
| Change | none (recorded at onboarding from commit `b1efd71`) |
| Supersedes | |
| Superseded by | |

## Context

DMS already has a Bluetooth panel that handles pairing and codecs. Battery levels were missing, and nothing usable was available when the shell was not running.

## Decision

DMS is the Bluetooth manager. BlueZ's experimental interfaces are enabled so that battery levels are reported. `bluetui` is the terminal fallback.

## Alternatives Considered

- **blueman or overskride:** they duplicate the DMS panel and register a second pairing agent that competes with it.

## Consequences

- Enabling battery levels also exposes BlueZ's other unstable interfaces.
- Pairing works from a console when the desktop is down.

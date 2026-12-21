# Separate home partition and swap for hibernate

| Status | accepted |
| :-- | :-- |
| Date | 2026-09-22 |
| Change | none (recorded at onboarding from `docs/archive/20261103-nixos-migration/05-nixos-migration.md`) |
| Supersedes | |
| Superseded by | |

## Context

Reinstalling a system should not put personal data at risk, and the laptop should be able to hibernate.

## Decision

madthinkpad's disk is declared with disko: a boot partition, a 36G swap partition, a root partition and `/home` on its own partition.

## Alternatives Considered

- **Swap in compressed memory only:** it cannot hold a hibernation image. It is still enabled alongside the partition.

## Consequences

- The root filesystem can be reformatted without touching `/home`, once the installer supports it. Today the installer erases the whole disk.
- Swap is sized for 32G of memory plus headroom, so a memory upgrade means repartitioning.

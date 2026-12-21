# Mainline kernel on madthinkpad

| Status | accepted |
| :-- | :-- |
| Date | 2026-11-24 |
| Change | none (recorded at onboarding from commit `d87c29d`) |
| Supersedes | |
| Superseded by | |

## Context

nixpkgs deletes a kernel series when it reaches end of life. A host that names one stops evaluating at that moment, so naming a series does not postpone the upgrade.

## Decision

madthinkpad follows the latest mainline kernel. It moves when the nixpkgs input is updated.

## Alternatives Considered

- **A named kernel series:** the upgrade still happens on the upstream schedule, but as an evaluation failure.

## Consequences

- This is safe because the laptop's drivers are all in the kernel tree.
- A bad kernel is undone by booting the previous generation.
- A host whose hardware is under investigation uses a named series instead, so that the kernel version stays a controlled variable.

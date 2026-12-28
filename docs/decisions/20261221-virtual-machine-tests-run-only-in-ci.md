# Virtual machine tests run only in CI

| Status | proposed |
| :-- | :-- |
| Date | 2026-12-21 |
| Change | [nixos-migration](../changes/nixos-migration/) |
| Supersedes | |
| Superseded by | |

## Context

[One quality gate command](20261001-one-quality-gate-command.md) says that `nix run .#check` defines every gate, and that hooks and CI both call it. Two tests cannot follow that rule. The installer test checks that a kept `/home` survives an install. The services test runs what hosts add for themselves, such as the model server, with stand-ins for the hardware. Both boot virtual machines, so they need KVM and take minutes.

## Decision

The virtual machine tests, `nix build .#installer-test` and `nix build .#services-test`, run in a separate CI job and are the only exception to that rule. Every other gate stays in `nix run .#check`.

## Alternatives Considered

- **Adding them to `nix run .#check -- --full`:** every push would wait for them, and a machine without KVM could not push with the hooks on.
- **A `checks` output:** `nix flake check` would build them, and they would need KVM there too.
- **Running them by hand:** the installer test protects the user's data, so it should not depend on someone remembering.

## Consequences

- A push can pass the hooks and still fail in CI. After changing the installer or a tested service, run its test by hand.
- CI builds small test systems. It still builds no real host, as [CI stops at evaluation](20261001-ci-stops-at-evaluation.md) requires.

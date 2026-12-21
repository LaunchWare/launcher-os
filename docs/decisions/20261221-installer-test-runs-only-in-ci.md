# The installer test runs only in CI

| Status | proposed |
| :-- | :-- |
| Date | 2026-12-21 |
| Change | [nixos-migration](../changes/nixos-migration/) |
| Supersedes | |
| Superseded by | |

## Context

[One quality gate command](20261001-one-quality-gate-command.md) says that `nix run .#check` defines every gate, and that hooks and CI both call it. The installer test checks that a kept `/home` survives an install. It boots virtual machines, so it needs KVM and takes minutes.

## Decision

The installer test is a separate CI job, `nix build .#installer-test`, and is the one exception to that rule. Every other gate stays in `nix run .#check`.

## Alternatives Considered

- **Adding it to `nix run .#check -- --full`:** every push would wait for it, and a machine without KVM could not push with the hooks on.
- **A `checks` output:** `nix flake check` would build it, and it would need KVM there too.
- **Running it by hand:** what it protects is the user's data, so it should not depend on someone remembering.

## Consequences

- A push can pass the hooks and still fail in CI. After changing the installer, run the test by hand.
- CI builds small test systems. It still builds no real host, as [CI stops at evaluation](20261001-ci-stops-at-evaluation.md) requires.

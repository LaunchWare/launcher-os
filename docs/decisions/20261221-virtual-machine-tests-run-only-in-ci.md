# Virtual machine tests run only in CI

| Status | proposed |
| :-- | :-- |
| Date | 2026-12-21 |
| Change | [nixos-migration](../changes/nixos-migration/) |
| Supersedes | |
| Superseded by | |

## Context

[One quality gate command](20261001-one-quality-gate-command.md) says that `nix run .#check` defines every gate, and that hooks and CI both call it. Three tests cannot follow that rule. The installer test checks that a kept `/home` survives an install. The services test runs what hosts add for themselves, such as the model server, with stand-ins for the hardware. The greeter test boots the desktop and waits for the login screen. All three boot virtual machines, so they need KVM.

The first two take about four minutes. The greeter test takes about half an hour, because it realises the whole desktop closure, roughly 12 GiB, on a runner that has about 14 GiB free. That cost does not come down: it is the closure, not the test.

## Decision

The virtual machine tests, `nix build .#installer-test`, `nix build .#services-test` and `nix build .#greeter-test`, run in CI outside `nix run .#check` and are the only exceptions to that rule. Every other gate stays in `nix run .#check`.

The installer and services tests run on every pull request, in one job. The greeter test runs in a workflow of its own, and only when a change can reach the login screen: `flake.lock`, `flake.nix`, `modules/desktop.nix`, `modules/default.nix` or the test itself. It can also be started by hand from the Actions tab.

## Alternatives Considered

- **Adding them to `nix run .#check -- --full`:** every push would wait for them, and a machine without KVM could not push with the hooks on.
- **A `checks` output:** `nix flake check` would build them, and they would need KVM there too.
- **Running them by hand:** the installer test protects the user's data, so it should not depend on someone remembering.
- **Running the greeter test on every pull request:** half an hour added to changes that cannot reach the login screen, such as docs and the installer.
- **Running the greeter test only by hand:** a `flake.lock` bump deleted the greeter from the shell package once already, and nothing caught it. A path filter still catches that case without anyone remembering.

## Consequences

- A push can pass the hooks and still fail in CI. After changing the installer or a tested service, run its test by hand.
- A change that breaks the login screen along a path the filter does not list reaches main without the test running. The list is a judgement about what can reach the greeter; widen it when something gets past it.
- The weekly `flake.lock` bump still has no login screen test. Its pull request is opened with `GITHUB_TOKEN`, which starts no workflow, which is why `flake-update.yml` runs the gates inline instead. Starting the greeter test by hand on that pull request is the only cover it has.
- CI builds small test systems. It still builds no real host, as [CI stops at evaluation](20261001-ci-stops-at-evaluation.md) requires.

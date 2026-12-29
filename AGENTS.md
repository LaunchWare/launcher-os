# Agent guidance

A NixOS flake that builds a Hyprland workstation. Run `nix run .#check -- --full` before pushing; CI runs the same command. CI also runs three tests that need KVM: after changing the installer or `los bootstrap`, run `nix build .#installer-test`; after changing a service that `tests/services.nix` covers, run `nix build .#services-test`; after changing the desktop module or updating `flake.lock`, run `nix build .#greeter-test`. The greeter test takes about half an hour, so CI runs it only when `flake.lock`, `flake.nix`, `modules/desktop.nix`, `modules/default.nix` or `tests/greeter.nix` changes; start it by hand from the Actions tab for anything else that could reach the login screen.

## Documentation

This repository follows the Delta Documentation Standard (version 0.7).

- **Read first:** `docs/product/overview.md` and `docs/architecture/overview.md`. Capability specs are in `docs/product/capabilities/`. These describe the system as it is now.
- **Decisions** are in `docs/decisions/`. `accepted` records are binding. `proposed` records are context, not rules. `superseded` records are history: follow the record that replaced them.
- **Changes** in progress are in `docs/changes/<id>/`. The archive (`docs/archive/`) is history and never describes the current system.
- **A PR updates the docs it makes untrue,** in the same PR: the capability specs, the architecture overview, and the change's `spec-changes.md` if the build departed from it. A PR with no behavior change says "No behavior change" in its description.
- **A small behavior change** may be a direct change, one PR with no change folder, when it passes the checklist in the standard's "Direct changes".

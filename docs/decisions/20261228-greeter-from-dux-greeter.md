# The greeter comes from dux-greeter, not from DMS

| Status | accepted |
| :-- | :-- |
| Date | 2026-12-28 |
| Change | none (direct change) |
| Supersedes | the greeter consequence of [DankMaterialShell as the desktop shell](20250930-dankmaterialshell-as-the-shell.md) |
| Superseded by | |

## Context

DankMaterialShell shipped the greeter inside the shell package, and the greeter ran from the same package as the shell so the two could not fall out of step. [DankMaterialShell as the desktop shell](20250930-dankmaterialshell-as-the-shell.md) records that.

DMS 2.0 ended it. The greeter moved to a repository of its own, `duxlabs-dev/dux-greeter`, and the `Modules/Greetd` directory that nixpkgs' `services.displayManager.dms-greeter` launches from is gone from the package. DMS's own greeter module is now a warning that points at the new repository. When the lock moved DMS from 1.6.2 to 2.2.1, greetd ran a path that no longer existed and the machine booted to a blank screen.

## Decision

The greeter is a flake input of its own, `dank-greeter`, and the desktop module configures it through `programs.dms-greeter`. The input declares no `nixpkgs.follows`, like the rest of the desktop stack; its module builds the greeter against the base nixpkgs regardless.

## Alternatives Considered

- **nixpkgs' `services.displayManager.dms-greeter` with nixpkgs' `dms-shell`:** the module this replaces, with the override removed. Its package is 1.4.6, older than the 1.6.2 that was booting, and it is the version whose launcher writes a hyprlang config that Lua-era Hyprland rejects.
- **Pinning DMS to 1.x:** keeps the greeter inside the shell package, at the cost of freezing the shell to hold a greeter that upstream has already moved.
- **No greeter, logging in on a virtual terminal:** drops a capability the product specifies.

## Consequences

- The greeter and the shell are versioned separately and can fall out of step. This is the cost the old arrangement avoided.
- A third binary cache, `nix-cache.duxlabs.dev`, has to be configured, or the greeter is compiled locally.
- The greeter's service user is `greeter`, not `dms-greeter`. Upstream re-chowns the state left in `/var/lib/dms-greeter`; the unused `dms-greeter` user lingers until a garbage collect.
- The greeter's device access is the desktop module's to grant. Upstream's module declares no user, so `greeter` arrives from greetd's module with no supplementary groups, and `modules/desktop.nix` puts it in `video` and `render`.
- Greeter settings are read from both the pre-2.0 `DankMaterialShell` directories and the current `dms` ones, so an upgrade keeps its wallpaper and colours.
- The compositor config passed through `compositor.customConfig` is unchanged, so `hosts/madxp/greeter.lua` carried over as written.

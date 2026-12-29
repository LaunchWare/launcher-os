# Prisma's engines come from nixpkgs, for one major version

| Status | accepted |
| :-- | :-- |
| Date | 2026-12-28 |
| Change | none (direct change) |
| Supersedes | |
| Superseded by | |

## Context

Prisma ships native engines and binds their version to the version of its npm packages. It publishes no build for NixOS: it reads `/etc/os-release`, asks for a binary target named `linux-nixos`, and the download returns 404. Its own error says to supply the paths through environment variables instead. `nix-ld` cannot help, because nothing is ever downloaded for it to run.

Only the machine can supply those engines, and only for a version it picks. The projects on this machine are all on Prisma 6.

Two details decide how safe a wrong choice is. Prisma resolves the environment variables with an existence check and no version check, and nixpkgs builds the engines with a zeroed commit hash, so Prisma never compares versions and never complains. Within a major version that is harmless -- 6.19.3 engines served a 6.19.0 client. Across a major version the engine protocol differs, so it fails with an error rather than quietly doing the wrong thing.

Prisma 7 replaced the Rust query engine with a TypeScript query compiler. The query engine disappears with it; migrations still need the schema engine.

## Decision

`modules/dev.nix` sets the four variables that the `prisma-engines` package declares in its own setup hook, from `pkgs.prisma-engines_6`. They are the same variables a Nix development shell would set, set for every session instead of only inside a shell.

The version is a default, not a guarantee. A project that pins another major version sets these variables itself, and its own value wins.

## Alternatives Considered

- **A development shell per project,** which is what the NixOS wiki describes and what the engines package's setup hook is built for. It is the right answer, and it is deferred: see [mise toolchains through nix-ld](20260922-mise-through-nix-ld.md). It also only helps inside the shell, and these projects are worked on through `mise` and `nx` rather than `nix develop`.
- **`nix-prisma-utils`,** which reads the version from the lockfile, downloads the official binaries and patches their ELF headers, so the version is exact. It needs a flake and a pinned hash inside each project, re-pinned on every Prisma upgrade, and those projects are shared with people who do not use Nix.
- **Pasting the store paths into each project's machine-local environment.** Correct per project, manual per project and per machine, and stale after every `nixpkgs` bump moves the store path.
- **Letting the download work,** by telling Prisma the machine is Debian. That means lying in `/etc/os-release` for every program that reads it, to fix one of them.

## Consequences

- One major version at a time. Moving a project to Prisma 7 means pointing this at `prisma-engines_7` or overriding it in that project.
- A `nixpkgs` bump moves the engines within the major version. That has worked, and it is not guaranteed to.
- Prisma still warns that it cannot detect an OpenSSL version. It looks for `ldconfig` output and `/usr/lib`, which this system does not have. The warning is cosmetic once the engines are supplied.
- The variables are in every session on a host with `launcher-os.dev.enable`, including sessions that have nothing to do with Prisma. They name paths in the Nix store and nothing else.
- They arrive at the next login, not at the switch. NixOS sources `/etc/set-environment` once per login, guarded by `__NIXOS_SET_ENVIRONMENT_DONE`, which every child process inherits: a shell started after the switch inside an older session skips it and keeps the old environment. A session that outlives a login, a persisted terminal workspace or the tmux service, hands out the old environment until it is restarted. `eval "$(grep PRISMA /etc/set-environment)"` is the way to use the engines in a session that predates the switch.
- This shrinks as projects move to Prisma 7: the query engine, the query engine library and `prisma-fmt` all go, and only the schema engine is left.

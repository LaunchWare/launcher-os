# Development credentials in the clear

| Status | accepted |
| :-- | :-- |
| Date | 2026-12-28 |
| Change | none (direct change) |
| Supersedes | |
| Superseded by | |

## Context

Applications need a PostgreSQL role of their own, with a password, because they connect over TCP rather than through the local socket: there is no system user for them, so peer authentication cannot work. That password has to come from somewhere, and this repository is public.

The database is not exposed. `services.postgresql.enableTCPIP` is false, so `listen_addresses` is `localhost`, and the host firewall opens only port 22. The password therefore guards nothing that is not already running on the machine, and anything already running there can read the Nix store, where every form of the password would end up anyway.

This repository has no secrets mechanism, and adding one for this would be the first.

## Decision

The `app` role's password is written in `modules/dev.nix` as plain text. It is a development credential for a single-owner workstation, and it is treated as public.

It must never be reused anywhere that matters.

## Alternatives Considered

- **A SCRAM-SHA-256 verifier in place of the plaintext,** which `ensureClauses.password` accepts. It keeps the literal string out of the repository and out of psql's logs, but the verifier of a short password is a dictionary lookup, so it publishes the credential just the same while making it harder to read and to change.
- **A password file outside the Nix store,** placed by hand and read by a `postStart` script. Nothing is published, but a freshly installed machine then has a manual step before any application can connect, and the password stops being declared in the repository at all.
- **sops-nix or agenix.** The right answer for a credential that protects something. Here it would add an encrypted-secrets mechanism, and a key to manage, for a loopback development database.

## Consequences

- The password is public. Treat it as known by anyone who can read the repository.
- A machine on an untrusted network must not have `enableTCPIP` turned on, and must not have 5432 added to `networking.firewall.allowedTCPPorts`, without replacing this decision first.
- `services.postgresql.ensureUsers` never drops a role or clears a password, so removing these lines does not remove the role from a machine that has already run them. It has to be dropped by hand.
- A real secret arriving later needs a mechanism this repository does not have yet, and a decision of its own.

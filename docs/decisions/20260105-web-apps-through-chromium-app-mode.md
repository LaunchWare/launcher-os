# Web apps through Chromium app mode

| Status | accepted |
| :-- | :-- |
| Date | 2026-01-05 |
| Change | none (recorded at onboarding from `docs/archive/20260922-site-specific-browsers/site-specific-browsers.md`) |
| Supersedes | |
| Superseded by | |

## Context

Some web applications (mail, calendar, video calls) should open in their own window, appear in the launcher and handle their own links. Omarchy does this with a script that writes desktop entries, and that approach was the starting point.

## Decision

A script writes a desktop entry that opens the site in an installed Chromium-based browser with `--app`.

## Alternatives Considered

- **Nativefier:** bundles a full Electron runtime for each application, about 150 MB or more.
- **Firefox site-specific browsers:** experimental, and Firefox was not installed when this was decided.
- **The browser's own Create Shortcut:** works and needs no script. Why the script was preferred was not written down.

## Consequences

- Web apps share the browser's profile and its updates.
- The Wayland window class is derived from the browser and the domain, because `--class` is ignored in app mode.
- Some scaling and fullscreen quirks of app mode on Wayland are accepted.

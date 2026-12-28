# Gaming

Runs Steam games on hosts with `launcher-os.gaming.enable`.

Lutris, GZDoom and Zandronum are installed with it.

## Requirements

### Requirement: Steam with an existing library

The system SHALL provide Steam, and SHALL run games from a library on a separately mounted disk.

#### Scenario: Library kept from another system

- **Given** a Steam library on `/mnt/storage`
- **When** the user adds it in Steam
- **Then** its games are listed as installed and start

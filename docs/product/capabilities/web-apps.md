# Web apps

Installs websites as applications with their own window, icon and link handling, and focuses them if they are already open.

A web app is a site-specific browser: a Chromium-based browser opened on one address. Bindings for particular web apps belong to the dotfiles.

## Requirements

### Requirement: Install a web app

`launcher-os-install-webapp <name> <url>` SHALL create a launcher entry that opens the address in its own window. With no arguments it SHALL ask for the values.

#### Scenario: From the command line

- **Given** a machine with a Chromium-based browser
- **When** the user installs `Slack` with its address
- **Then** `Slack` appears in the launcher and opens in its own window

#### Scenario: Missing address

- **Given** any machine
- **When** the user gives a name and no address
- **Then** it exits with an error and creates nothing

### Requirement: Icons

The system SHALL accept an icon as an address or a local file, convert it to 256 by 256 pixels from its largest image, and use the browser's icon when that fails.

#### Scenario: An icon with several sizes

- **Given** an `.ico` file holding 16 and 64 pixel images
- **When** it is used for a web app
- **Then** the 64 pixel image is the one converted

#### Scenario: A broken icon address

- **Given** an address that returns no image
- **When** the web app is installed
- **Then** it is created with the browser's icon

### Requirement: Link handling

The system SHALL register a web app as the default handler for each link or file type given at install.

#### Scenario: Mail links

- **Given** GMail was installed for `mailto` links
- **When** the user opens a `mailto` link
- **Then** GMail is the application that opens

### Requirement: Launch or focus

`launch-os-launch-or-focus.sh <pattern> <command>` SHALL focus a window whose class or title matches the pattern, ignoring case, and SHALL run the command only when none matches.

#### Scenario: Already open

- **Given** a GMail window is open on another workspace
- **When** launch-or-focus runs with the pattern `gmail`
- **Then** that window is focused and no new one opens

#### Scenario: Not open

- **Given** no window matches
- **When** launch-or-focus runs
- **Then** the command is run

# Desktop session

Provides the graphical session on hosts with `launcher-os.desktop.enable`: login, window manager, shell, launcher and key bindings.

Hyprland is the window manager and DankMaterialShell (DMS) the shell. The Hyprland defaults are loaded by the dotfiles, which add application bindings on top.

## Requirements

### Requirement: Graphical login

The system SHALL present the DMS greeter at boot and start the Hyprland session from it.

#### Scenario: Logging in

- **Given** a booted machine
- **When** the user logs in at the greeter
- **Then** Hyprland starts with the DMS shell running

### Requirement: Hyprland defaults at a stable path

The system SHALL deliver its Hyprland defaults to `/etc/launcher-os/hypr`, as `autostart.lua`, `env.lua`, `bindings.lua`, `bindings/wm.lua` and `bindings/media.lua`.

#### Scenario: Loaded by the dotfiles

- **Given** the dotfiles load files from `/etc/launcher-os/hypr`
- **When** the session starts
- **Then** the default bindings and environment are in effect

### Requirement: Shell bindings

The defaults SHALL bind `SUPER + Space` to the launcher, `SUPER + N` to notifications, `SUPER + B` to the control center and `SUPER + ALT + L` to the lock screen.

#### Scenario: Opening the launcher

- **Given** a running session
- **When** the user presses `SUPER + Space`
- **Then** the launcher opens, or closes if it was open

### Requirement: Window bindings

The defaults SHALL bind `SUPER` with the arrow keys to move focus, with the number keys to switch between ten workspaces, and with `W`, `V`, `J` and `P` to close, float, split and pseudo-tile. Adding `SHIFT` to an arrow or number key SHALL move the window instead.

#### Scenario: Moving a window

- **Given** a focused window on workspace 1
- **When** the user presses `SUPER + SHIFT + 3`
- **Then** the window moves to workspace 3

#### Scenario: Another keyboard layout

- **Given** a layout where the number row types other characters
- **When** the user presses `SUPER` with the first key of that row
- **Then** workspace 1 is shown

### Requirement: Media and brightness keys

The defaults SHALL bind the media keys to volume, microphone, playback and brightness, and they SHALL work while the screen is locked. `ALT` with a volume or brightness key SHALL adjust by 1%.

#### Scenario: Muting while locked

- **Given** a locked screen with audio playing
- **When** the user presses the mute key
- **Then** the audio is muted

### Requirement: Clipboard history

The defaults SHALL record clipboard text and images from the start of the session.

#### Scenario: Copying twice

- **Given** a running session
- **When** the user copies two items
- **Then** both are in the clipboard history

### Requirement: Session services

The system SHALL run idle handling, the privilege prompt and the monitor profile daemon as user services with the session, and SHALL restart the prompt and the monitor daemon when they fail.

#### Scenario: The monitor daemon crashes

- **Given** a running session
- **When** the monitor profile daemon exits with an error
- **Then** it is started again

### Requirement: Voice to text

The system SHALL provide Handy, with the access it needs to type into other windows.

#### Scenario: Dictating

- **Given** Handy is running with a model selected
- **When** the user dictates into a text field
- **Then** the text is typed there

### Requirement: One-shot modifiers on the external keyboard

On the Perixx keyboard, the system SHALL make Caps Lock, left Super and left Alt one-shot Control, Super and Alt, and SHALL send F13 for right Alt. Other keyboards SHALL NOT be remapped.

#### Scenario: Tap then key

- **Given** the Perixx keyboard is connected
- **When** the user taps Caps Lock and then presses `C`
- **Then** the application receives `CTRL + C`

#### Scenario: The built-in keyboard

- **Given** a laptop with the Perixx connected
- **When** the user types on the built-in keyboard
- **Then** its keys are unchanged

### Requirement: Restarting an application

`launch-os-restart-app.sh <name>` SHALL stop the named process and start it again in the session.

#### Scenario: A stuck application

- **Given** a running application named `foo`
- **When** the user runs `launch-os-restart-app.sh foo`
- **Then** the old process is stopped and a new one starts

### Requirement: Desktop applications

With `launcher-os.apps.enable`, the system SHALL install the desktop applications and support for Flatpak, Android applications through Waydroid, and AppImages run directly.

#### Scenario: Running an AppImage

- **Given** an AppImage marked as executable
- **When** the user runs it
- **Then** it starts without a wrapper command

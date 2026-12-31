# Device support

Makes audio, Bluetooth, printers, scanners, laptop power and remote network access work on a host, and works around madxp's hardware faults.

Audio, Bluetooth and networking are on every host. The rest is turned on per host.

## Requirements

### Requirement: Audio

The system SHALL play and record audio for applications that use PipeWire, PulseAudio, ALSA or JACK.

#### Scenario: A PulseAudio application

- **Given** an application that only supports PulseAudio
- **When** it plays sound
- **Then** the sound is heard

### Requirement: Bluetooth with battery levels

The system SHALL turn Bluetooth on at boot and report the battery level of devices that provide it.

#### Scenario: A headset

- **Given** a connected headset that reports its battery
- **When** the user opens the device list
- **Then** its battery level is available to the shell

### Requirement: Printing and scanning

With `launcher-os.printing.enable`, the system SHALL print, and scan with supported scanners including Brother models, without `sudo`.

#### Scenario: Scanning

- **Given** a configured Brother scanner
- **When** the primary user opens the scanning application
- **Then** they can scan

### Requirement: Responsive on battery

With `launcher-os.laptop.enable`, the system SHALL favour performance on battery for short bursts, with turbo available and Wi-Fi power saving off.

#### Scenario: Unplugged

- **Given** a laptop running on battery
- **When** the user starts a short, demanding task
- **Then** the processor may use turbo

### Requirement: Hibernate

A host with a declared resume device SHALL be able to hibernate and restore the session. madthinkpad declares one.

#### Scenario: Overnight

- **Given** madthinkpad with open applications
- **When** the user runs `systemctl hibernate` and later powers it on
- **Then** the session is restored

### Requirement: Remote network access

With `launcher-os.remoteAccess.enable`, the system SHALL run the Cloudflare One client. The device SHALL be enrolled by hand once, because enrollment signs in through a browser.

#### Scenario: First use

- **Given** a host that was just switched
- **When** the user runs `warp-cli registration new <team-name>` and signs in
- **Then** the device is enrolled

### Requirement: Graphics card missing at boot

madxp SHALL check at boot, before the greeter starts, that its graphics card is on the PCIe bus, and SHALL retrain the link up to three times if it is not. The same check SHALL be available as `gpu-pcie-recover`.

#### Scenario: Card missing

- **Given** madxp started without its graphics card on the bus
- **When** retraining the link brings the card back
- **Then** the greeter starts after it, on the card's displays

#### Scenario: Card stays missing

- **Given** three attempts that did not bring the card back
- **When** the last one ends
- **Then** the boot continues, and the log says to turn the power off and on

### Requirement: Reachable with a black screen

madxp SHALL accept SSH logins from its owner, with a password, and SHALL refuse them from root. It SHALL turn on when it receives a Wake-on-LAN packet, and SHALL write its log to disk at least every 10 seconds.

#### Scenario: The display has failed

- **Given** madxp running with a black screen
- **When** the owner connects to it over SSH from another machine on the network
- **Then** they can log in, read the log and run `gpu-pcie-recover`

#### Scenario: Waking it over the network

- **Given** madxp suspended or turned off
- **When** another machine on the network sends it a Wake-on-LAN packet
- **Then** it turns on

### Requirement: Quiet with no display lit

madxp SHALL keep its graphics card powered while the system is awake, including when no display is lit, so that the card's fan stays quiet.

#### Scenario: Both monitors off

- **Given** madxp awake with both monitors turned off at their power buttons
- **When** the card has been idle longer than its runtime suspend delay
- **Then** the card is still powered and its fan stays quiet

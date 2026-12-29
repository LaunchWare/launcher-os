# Development environment

Provides containers, a local database, language runtimes, coding agents and Android device tools on hosts with `launcher-os.dev.enable`.

## Requirements

### Requirement: Containers without sudo

The system SHALL run Docker, with Compose and Buildx, and let the primary user use it without `sudo`.

#### Scenario: Running a container

- **Given** a logged-in primary user
- **When** they run `docker run --rm hello-world`
- **Then** the container runs

### Requirement: Local PostgreSQL

The system SHALL run PostgreSQL 18 with the primary user as a superuser over the local connection.

#### Scenario: Creating a database

- **Given** a logged-in primary user
- **When** they run `createdb scratch`
- **Then** the database is created without a password

### Requirement: A role for applications

The system SHALL provide a PostgreSQL role named `app`, which authenticates with a password over a loopback TCP connection and SHALL be able to create databases. The password is in the repository in the clear, and the role is not reachable from outside the machine.

#### Scenario: An application connecting

- **Given** a running host
- **When** an application connects to `localhost:5432` as `app` with the password
- **Then** the connection is accepted

#### Scenario: The wrong password

- **Given** a running host
- **When** something connects as `app` with any other password
- **Then** the connection is refused

#### Scenario: An application creating its database

- **Given** an application connected as `app`
- **When** it creates a database
- **Then** the database is created and `app` owns it

### Requirement: Precompiled runtimes run

The system SHALL let dynamically linked programs built for other Linux distributions run, including the language runtimes mise installs.

#### Scenario: A mise runtime

- **Given** Node.js installed by mise
- **When** the user runs `node`
- **Then** it starts

#### Scenario: A runtime that needs a library the others do not

- **Given** Ruby installed by mise, which links against libraries Node.js does not
- **When** the user runs `ruby`
- **Then** it starts, and arbitrary-precision arithmetic works

### Requirement: Prisma's engines come from the system

Prisma publishes no engine build for NixOS and refuses to download one. The system SHALL provide the Prisma engines, built for this system, for the major version the machine's projects use, through the environment variables Prisma reads. A project that needs another version SHALL be able to set those variables itself.

#### Scenario: Generating a client

- **Given** a project on the Prisma major version the system provides
- **When** the user runs `prisma generate`
- **Then** the client is generated, and no engine is downloaded

#### Scenario: Running a migration

- **Given** the same project and a database it can reach
- **When** the user runs a migration
- **Then** the schema engine runs it

#### Scenario: A project on another major version

- **Given** a project that sets the engine variables for itself
- **When** it runs Prisma
- **Then** its own engines are used rather than the system's

### Requirement: Native extensions compile

The system SHALL provide a C compiler, make and pkg-config.

#### Scenario: A module with C code

- **Given** a project whose dependency compiles C code with no external library
- **When** the user installs its dependencies
- **Then** the C code is compiled

### Requirement: Current coding agents

The system SHALL install Claude Code and the pi coding agent from nixpkgs-unstable.

#### Scenario: Updating an agent

- **Given** a newer version is in nixpkgs-unstable
- **When** that input is updated and the host is rebuilt
- **Then** the newer version is installed

### Requirement: Android devices over USB

The system SHALL provide `adb` and `fastboot`, and SHALL let the primary user talk to a connected Android device without `sudo`.

#### Scenario: A phone in developer mode

- **Given** an Android device with USB debugging on, plugged in, whose prompt the user has accepted
- **When** the primary user runs `adb devices`
- **Then** the device is listed as `device` rather than as `no permissions`

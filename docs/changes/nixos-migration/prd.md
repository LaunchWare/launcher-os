# PRD: NixOS migration

| Change id | `nixos-migration` |
| :-- | :-- |
| Product lead | Dan Pickett |
| Tracker item | |
| Status | draft |

## Goals and Context

Both machines run this flake. The laptop, madthinkpad, already does: it works well and is at parity with the desktop. The desktop, madxp, still runs Arch.

The primary concern is data loss. madxp holds about 300 GB of work and personal files, including credentials, in `/home`. The root filesystem that will be formatted is on the same drive. The migration succeeds only if nothing the owner needs is lost.

## What This Change Is

- An inventory, a proven backup, and a rehearsed install that keeps `/home`, all before madxp is touched.
- A `madxp` host in the flake that does what the Arch system does today.
- The cutover, and removal of the Arch installer afterwards.

## What This Change Isn't

- Reinstalling or repartitioning madthinkpad.
- A general backup system for either machine.
- Keeping the PostgreSQL databases, Valkey data, Docker data, Bluetooth pairings, Waydroid data, SSH host keys or saved network connections. The owner does not need them.
- Cleaning old Arch files out of `~/.config` and `~/.local/state`. They come along.
- Moving to the next NixOS release. That follows once both machines are migrated.
- Game streaming from madxp. It waits for the GPU fault to be settled.

## Who It Serves and Why

### Machine owner

Wants one way to change either machine, and to move madxp without worrying about what was forgotten on it.

## Hypotheses and Measures

### Hypothesis 1

| We believe that: | an inventory and a tested restore remove the risk of losing data |
| :-- | :-- |
| To verify that, we will: | compare every restored item with its backup after the cutover |
| And measure: | items marked "back up" in the inventory that are missing or different |
| We are right if: | there are none |

### Hypothesis 2

| We believe that: | one flake keeps both machines consistent |
| :-- | :-- |
| To verify that, we will: | use madxp for a normal working week after the cutover |
| And measure: | software or services that had to be installed outside the flake |
| We are right if: | there are none |

## What It Needs to Do

### Protect the data (launch)

Inventory, back up, prove the restore, and install without erasing `/home`.

### Run madxp from the flake (launch)

AMD graphics, gaming with the existing Steam library, a local language model, and the system services in use today.

### Retire the Arch installer (after launch)

## Technical Notes

- `/` and `/home` are partitions of one drive. The installer erases whole disks, so it must not be run for madxp until it can preserve a partition.
- madxp's GPU has dropped off the PCIe bus, and the machine has hung when woken over the network. The cause is not settled; hardware is checked first. If hardware is ruled out, madxp needs a named kernel series so that kernel versions can be compared.
- This repository is public. The inventory names kinds of items; credentials, and the detailed list, stay out of it.

## Milestones

### Milestone 1: the laptop runs on NixOS

Met. madthinkpad is in daily use and at parity.

### Milestone 2: the data is safe

_We know we are done when a restore from the backup matches the original, and a rehearsed install leaves `/home` untouched._

### Milestone 3: madxp runs on NixOS

_We know we are done when madxp boots from this flake with its data restored and verified._

### Milestone 4: one system

_We know we are done when the Arch installer is gone._

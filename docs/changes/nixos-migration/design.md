# Design: NixOS migration

> Change: `nixos-migration`. PRD: [prd.md](prd.md). Spec changes: [spec-changes.md](spec-changes.md).

## Durable Decisions

- **Order:** nothing on madxp's internal drive is changed until the backup has been compared with the original and test files restored from it, and the preserving install has been rehearsed.
- **Backup location:** `/mnt/storage`, a separate physical disk in madxp. The credentials in `/home` also get an encrypted copy off the machine.
- **Discarded, by the owner's decision:** the PostgreSQL databases, the Valkey data, all Docker data, Bluetooth pairings, Waydroid's data, SSH host keys and saved network connections. They are not backed up. Databases and containers start empty, devices are paired again, Waydroid is initialized again, and machines that connect to madxp see a new host key.
- **Recreated after the cutover:** remote tunnels and the VPN client, set up again rather than copied.
- **Moved into the madxp host:** Wake-on-LAN, and the script and service that recover a GPU missing at boot. Both were written by hand on the Arch system.
- **Kernel on madxp:** a named series while the GPU fault is open. See [mainline kernel on madthinkpad](../../decisions/20261124-mainline-kernel-on-madthinkpad.md).
- **Modules:** new features follow [one enable flag per module](../../decisions/20260922-one-enable-flag-per-module.md).
- **Test seams:** the installer run against a virtual machine's disk; host evaluation through the quality gates.

## Target Design

- **Host `madxp`:** AMD graphics, user ID 1000, `/mnt/storage` mounted in place.
- **Disk layout on madxp:** the boot partition is reused, the 114G root is formatted, and the 362G `/home` and the `/mnt/storage` disk are mounted as they are. Where swap goes is open: the drive has no free space, and today madxp swaps to compressed memory only.
- **Module `gaming`:** Steam, using the library on `/mnt/storage`.
- **Module `localLlm`:** the model server's package, its socket-activated user service and the model path.
- **Installer:** gains a mode that formats only the partitions a host marks for it. Whole-disk erasure remains for hosts that declare it.

The user's own timers and services that live with their projects in `/home` stay there.

## Stories

### Chore: Inventory madxp's state

**Blocked by:** none.

**Why:** the earlier list of data at risk was incomplete, and anything missed is lost when the root filesystem is formatted.

The items under Durable Decisions are settled, and the owner's cloud credentials were checked and are in `/home`. Steam keeps its per-game data with each library, on `/mnt/storage` and in `/home`. The root user's home directory was not opened; the owner has said that nothing in it is needed.

#### Acceptance Criteria

- [x] Every directory on the root filesystem that holds state not owned by a package is listed, except those only root can read, which the owner has chosen to discard
- [x] Every enabled system and user service is listed
- [x] Every explicitly installed package is mapped to a module, or marked as dropped
- [x] It is known whether Steam's per-game data is on `/mnt/storage` or in `/home`
- [x] Every item is marked back up, recreate or discard, and the owner has approved the list
- [x] The detailed list is kept outside this public repository

**Tracker item:**

### User story: Back up madxp and prove it restores

**Blocked by:** Inventory madxp's state.

**As a** machine owner\
**I want to** have a backup that I have seen restored\
**So that** formatting the system cannot lose my data

Covers everything marked "back up", and a copy of `/home` as protection against a mistake during the install. The backup is refreshed just before the cutover.

#### Acceptance Criteria

- [ ] The backup is on a different physical disk from the one being installed to
- [ ] Every item marked "back up" on the root filesystem has been restored to another location and matches the original
- [ ] The copy of `/home` matches the original when compared by checksum
- [ ] The credentials in `/home` have an encrypted copy off the machine, and it has been opened from another machine

**Spec changes applied:** none.

**Tracker item:**

### User story: Install without erasing home

**Blocked by:** none.

**As a** machine owner\
**I want to** install a host while keeping its `/home` partition\
**So that** a reinstall does not put my files at risk

#### Acceptance Criteria

- [x] A host can declare which partitions are kept
- [x] The installer lists what it will format and what it will keep before asking for confirmation
- [x] It stops before changing anything if a partition to be kept is missing or is not the expected filesystem
- [x] After a rehearsal on a virtual machine with files in `/home`, their contents, owners and permissions are unchanged
- [x] Installing a host that declares a whole-disk layout works as before

**Spec changes applied:** MODIFIED Confirmation before erasing, Whole-disk install, Hardware configuration recorded and First-login setup, ADDED Kept partitions, Unexpected disks refused and Existing home left alone, all in machine install; ADDED Installer test in quality gates.

**Tracker item:**

### User story: Describe madxp in the flake

**Blocked by:** Inventory madxp's state.

**As a** machine owner\
**I want to** have madxp's configuration built before I need it\
**So that** the cutover installs a system that is known to be complete

#### Acceptance Criteria

- [x] `madxp` evaluates in the quality gates and has been built in full
- [x] The host declares `/home` as kept, mounts `/mnt/storage` in place, and declares the group and mode the owner's home directory already has
- [x] Every item marked "recreate" in the inventory is provided by a module or by the host
- [x] The owner can log in to madxp over SSH when its display is not working
- [x] The GPU recovery runs at boot before the greeter, and Wake-on-LAN is configured unless the GPU bug has ruled it out
- [ ] Steam finds the existing library on `/mnt/storage`
- [x] The local language model answers a request, from a server built for NixOS rather than the one built on Arch

**Spec changes applied:** the ADDED requirements in gaming and local language model; ADDED Services test in quality gates; ADDED Graphics card missing at boot and Reachable with a black screen in device support.

**Tracker item:**

### Bug: madxp's GPU drops off the PCIe bus

**Blocked by:** none.

**What happens:** the GPU, a Radeon AI PRO R9700, stops answering on the bus and the display is lost until a reboot. The captured log shows a stalled transfer engine and then `device lost from bus!`, with no sign of memory pressure. That log does not mention suspend, but the owner's later notes on the machine record hangs on resume: the PCIe link fails to retrain when the machine wakes. The owner has seen those hangs only when waking the machine over the network. Whether the captured bus loss has the same cause is not known. A card missing at boot is a related symptom, for which madxp has a script that retrains the link. The [archived note](../../archive/20261124-madxp-gpu-fault/07-madxp-gpu-fault.md) holds the evidence. **What should happen:** the GPU stays available under load and after resume.

**To reproduce:** suspend madxp, then wake it with Wake-on-LAN. It is intermittent. Other ways of waking it have not shown the hang.

**Already tried, each since reverted, with no result written down:** idle suspend instead of deep suspend (2026-08-25), limiting the PCIe link to generation 4 (2026-09-13), and turning off PCIe power saving (2026-09-13). The last note says to remove that setting if reseating the card fixes the fault.

#### Acceptance Criteria

- [ ] Each failure is recorded with what was running and whether the machine had just resumed
- [ ] The results of the earlier experiments are written down
- [ ] Waking over the network and waking from the keyboard have been compared over repeated suspends
- [ ] madxp wakes from a network request without hanging, or the owner has decided to do without Wake-on-LAN
- [ ] The card has been reseated, and another slot and power supply tried where available
- [ ] The kernel's device dump is saved at the next failure
- [ ] The cause is identified, or hardware is ruled out and kernel versions and parameters are being compared
- [ ] The owner has decided whether madxp can be cut over with the fault still open

**Spec changes applied:** none.

**Tracker item:**

### User story: Cut madxp over

**Blocked by:** Back up madxp and prove it restores; Install without erasing home; Describe madxp in the flake.

**As a** machine owner\
**I want to** move madxp to NixOS with my data in place\
**So that** both machines are changed the same way

#### Acceptance Criteria

- [ ] Services that write data are stopped and the backup is refreshed and verified before the install starts
- [x] `/home` and `/mnt/storage` are unchanged after the install
- [ ] Every "back up" item in the inventory is confirmed present
- [x] The old `llama.*`, `llama-proxy.*` and `tmux.service` units are gone from `~/.config/systemd/user`: they point at Arch's paths, and either replace the system's units or take their port
- [ ] The backup is kept until the owner says it can go

**Spec changes applied:** none.

**Tracker item:**

### Chore: Delete the Arch installer

**Blocked by:** Cut madxp over.

**Why:** no machine uses it, and it is easy to mistake for the current installer.

#### Acceptance Criteria

- [ ] `install/` is gone, along with its lint rule in the quality gates
- [ ] No document or script refers to it

**Tracker item:**

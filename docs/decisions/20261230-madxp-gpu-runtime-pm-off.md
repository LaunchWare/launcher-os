# madxp's graphics card does not runtime-suspend

| Status | accepted |
| :-- | :-- |
| Date | 2026-12-30 |
| Change | none (direct change) |
| Supersedes | |
| Superseded by | |

## Context

With no display lit, amdgpu runtime-suspends madxp's Radeon AI PRO R9700 over BOCO, and the card's fan runs at full speed because nothing controls it while the card is down. The owner confirmed the cause at the machine: with the device's `power/control` pinned to `on` the fan was quiet, and with the default `auto` it was loud.

The behaviour is not a regression. It was seen on the NixOS 26.05 build with kernel 6.18.64 as well, where blanking the screens by DPMS triggered the same power cycling, so there is no component to pin back to an earlier version.

The card is already under suspicion for two other faults, and both are a different path from this one: it has dropped off the PCIe bus under load, and it hangs on resume from system suspend. Runtime power management logs `SMU is resumed successfully!` with no `PM: suspend entry`, which is how this fault is told apart from system sleep.

## Decision

madxp sets `amdgpu.runpm=0`, so the driver never powers the card down while the system is awake. The card still suspends with the system.

## Alternatives Considered

- **A udev rule pinning the device's `power/control` to `on`:** this is the mechanism the test proved, and it applies without a reboot. Rejected as the permanent form because it leaves the driver's runtime power management enabled and holds the device awake against it, and because the rule has to match the card: a bus address is not dependable on this host, as the Wake-on-LAN link in `diagnostics.nix` already records for the same reason.
- **Accepting the noise:** the machine is left awake with its displays off whenever it is reached over SSH, which is the documented way to use it when the screen is black, so the noise would be a part of normal use.
- **`amdgpu.runpm=-2`, "auto with displays":** the opposite direction. It makes runtime power management more aggressive rather than less.

## Consequences

- The card draws its idle power whenever the machine is awake instead of powering down. With a display lit that was 28 W at 36-38 °C with the fan near 890 rpm, and that becomes the floor at all times.
- A kernel parameter takes effect on the next boot, so switching the configuration alone does not apply it.
- The card is powered when the system suspends, rather than possibly already runtime-suspended. This is not expected to settle the resume hang, which is in the system sleep path.
- Earlier experiments on this card -- idle instead of deep suspend, limiting the PCIe link to generation 4, and turning off PCIe power saving -- were each reverted with no result written down. This record is where the result for this knob is written down.

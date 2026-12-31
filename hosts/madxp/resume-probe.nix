# Probes for the resume hang in https://github.com/LaunchWare/launcher-os/issues/21.
# They change no behavior. A hang in the resume path writes nothing to the journal, so
# these only make the next failure say something.
#
# After a hang, boot the machine and read the trace:
#
#   dmesg | grep -iE 'hash matches|Magic number'
#
# The kernel records the last device it resumed in the RTC as it goes, so the match says
# how far the resume got. It has to be read on the next boot, on the same kernel build.
#
# Delete this file, and its import in default.nix, when the issue closes.
{
  # Arm the kernel's resume tracer before each sleep. This runs in the sleep-actions
  # service that NixOS defines for powerDownCommands, so it adds no unit of its own.
  # The tracer keeps its record in the RTC, so the kernel cannot tell how long the machine
  # slept, and the clock is slow by that long after each resume.
  powerManagement.powerDownCommands = "echo 1 > /sys/power/pm_trace";

  # timesyncd does not notice, and would not ask for the time again until its next poll,
  # about half an hour later. --no-block, so that a slow start cannot hold up the resume.
  powerManagement.resumeCommands = "systemctl restart --no-block systemd-timesyncd.service";

  # Keep the console awake across suspend and resume, for the messages written after
  # the journal no longer can be.
  boot.kernelParams = [ "no_console_suspend" ];
}

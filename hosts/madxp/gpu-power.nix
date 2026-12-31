# The graphics card powers itself down when no display is lit, and nothing controls its
# fan while it is down, so the fan runs at full speed:
# https://github.com/LaunchWare/launcher-os/issues/23.
{
  # 0 disables amdgpu's runtime power management, so the card stays powered while the
  # system is awake and its fan stays under the card's own control. The card still
  # suspends with the system; this is the runtime path, not system sleep.
  boot.kernelParams = [ "amdgpu.runpm=0" ];
}

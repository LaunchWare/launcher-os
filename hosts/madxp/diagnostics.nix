# Keeps madxp reachable, and its logs intact, when the graphics card has failed and the
# screen is black.
{
  services.openssh = {
    enable = true;
    settings = {
      # The owner logs in with a password from other machines on the home network.
      PasswordAuthentication = true;
      PermitRootLogin = "no";
    };
  };

  # Matched by driver, because the interface's name depends on which cards are present.
  # Only the first matching file applies, so this repeats systemd's 99-default.link.
  systemd.network.links."10-wake-on-lan" = {
    matchConfig.Driver = "r8169";
    linkConfig = {
      WakeOnLan = "magic";
      NamePolicy = "keep kernel database onboard slot path";
      AlternativeNamesPolicy = "database onboard slot path mac";
      MACAddressPolicy = "persistent";
    };
  };

  # Every magic SysRq key, to sync and restart from the keyboard when the desktop hangs.
  boot.kernel.sysctl."kernel.sysrq" = 1;

  # Write the log out every 10 seconds instead of every 5 minutes, so that the last
  # lines before a hang are kept.
  services.journald.settings.Journal.SyncIntervalSec = "10s";
}

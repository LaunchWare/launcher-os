{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.launcher-os.gaming;
in
{
  options.launcher-os.gaming.enable = lib.mkEnableOption "Steam and other games";

  config = lib.mkIf cfg.enable {
    # Brings the 32-bit graphics libraries and the FHS environment that Steam and its
    # games expect. A library on another disk is added once, in Steam's settings.
    programs.steam.enable = true;

    environment.systemPackages = with pkgs; [
      gzdoom
      lutris
      zandronum
    ];
  };
}

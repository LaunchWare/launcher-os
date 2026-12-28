# Works around the graphics card sometimes missing from the PCIe bus after power-on.
{ pkgs, ... }:
let
  recover = pkgs.writeShellApplication {
    name = "gpu-pcie-recover";
    text = builtins.readFile ./gpu-pcie-recover.sh;
  };
in
{
  # Also a command, to run over SSH when the screen is black.
  environment.systemPackages = [
    recover
    pkgs.pciutils
  ];

  systemd.services.gpu-pcie-recover = {
    description = "Recover a graphics card that is missing from the PCIe bus";
    wantedBy = [ "greetd.service" ];
    before = [ "greetd.service" ];
    path = [ pkgs.pciutils ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${recover}/bin/gpu-pcie-recover";
      TimeoutStartSec = 45;
    };
  };
}

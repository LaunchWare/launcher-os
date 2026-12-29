inputs: {
  imports = [
    inputs.dms.nixosModules.default
    inputs.dank-greeter.nixosModules.default
    inputs.vicinae.nixosModules.default
    inputs.handy.nixosModules.default
    ./install.nix
    ./base.nix
    (import ./desktop.nix inputs)
    (import ./dev.nix inputs)
    ./apps.nix
    ./gaming.nix
    ./printing.nix
    ./laptop.nix
    (import ./local-llm.nix inputs)
    ./remote-access.nix
  ];
}

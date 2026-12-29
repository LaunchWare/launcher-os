{
  description = "launcher-os: a Hyprland + DankMaterialShell workstation on NixOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Fast-moving desktop stack. Each keeps its own nixpkgs on purpose: following
    # the stable base is a documented cause of Hyprland build failures and cache misses.
    hyprland.url = "github:hyprwm/Hyprland";
    dms.url = "github:AvengeMedia/DankMaterialShell/stable";
    # DMS 2.0 moved the greeter out of the shell package into its own repository.
    dank-greeter.url = "github:duxlabs-dev/dux-greeter";
    vicinae.url = "github:vicinaehq/vicinae";
    handy.url = "github:cjpais/Handy";

    # Pinned to a build: Qwen4 needs b12969 or later, and both nixpkgs are older. The
    # weekly lock update does not move it. Once nixpkgs has caught up, use its package.
    llama-cpp = {
      url = "github:ggml-org/llama.cpp/b13549";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      disko,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      launcherPkgs = pkgs.callPackage ./pkgs { };

      mkHost =
        hostName:
        nixpkgs.lib.nixosSystem {
          modules = [
            self.nixosModules.default
            disko.nixosModules.disko
            ./hosts/${hostName}
          ];
        };
    in
    {
      nixosModules.default = import ./modules inputs;

      nixosConfigurations = {
        madthinkpad = mkHost "madthinkpad";
        madxp = mkHost "madxp";
      };

      # What `nix fmt` reaches for, and the same formatter the gates check with.
      formatter.${system} = pkgs.nixfmt;

      # Not under `checks`: nix flake check would build them, and they need KVM.
      packages.${system} = {
        installer-test = pkgs.callPackage ./tests/installer.nix {
          inherit (launcherPkgs) install-host los;
          diskoModule = disko.nixosModules.disko;
        };
        services-test = pkgs.callPackage ./tests/services.nix {
          dev = import ./modules/dev.nix inputs;
          localLlm = import ./modules/local-llm.nix inputs;
        };
        greeter-test = pkgs.callPackage ./tests/greeter.nix {
          launcherOs = self.nixosModules.default;
        };
      };

      apps.${system} = {
        install = {
          type = "app";
          program = "${launcherPkgs.install}/bin/launcher-os-install";
          meta.description = "Partition, format and install a launcher-os host from the NixOS ISO";
        };

        check = {
          type = "app";
          program = "${launcherPkgs.check}/bin/launcher-os-check";
          meta.description = "Run the repository quality gates; --staged for the index, --full to evaluate hosts";
        };
      };
    };
}

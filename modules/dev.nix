inputs:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.launcher-os.dev;
  user = config.launcher-os.user;
  # Imported rather than legacyPackages so it inherits allowUnfree (claude-code is unfree).
  unstable = import inputs.nixpkgs-unstable {
    inherit (pkgs.stdenv.hostPlatform) system;
    inherit (config.nixpkgs) config;
  };
in
{
  options.launcher-os.dev.enable = lib.mkEnableOption "development tooling: docker, nix-ld for mise, postgres, android-tools";

  config = lib.mkIf cfg.enable {
    virtualisation.docker.enable = true;
    users.users.${user}.extraGroups = [ "docker" ];

    # mise ships precompiled, dynamically linked toolchains (node, ruby) plus native
    # npm/gem extensions. nix-ld's default set has no GL, Wayland/X or NSS, so the
    # list is explicit. Expect to add to it: find the missing lib with
    # `LD_DEBUG=libs <binary>` and append it here.
    programs.nix-ld = {
      enable = true;
      libraries = with pkgs; [
        stdenv.cc.cc
        zlib
        zstd
        # Both are Ruby's: gmp for Bignum, libxcrypt for String#crypt. Without
        # either one the interpreter does not start at all.
        gmp
        libxcrypt
        openssl
        curl
        icu
        libuuid
        expat
        libyaml
        glib
        gtk3
        nss
        nspr
        dbus
        at-spi2-atk
        cups
        alsa-lib
        libdrm
        libgbm
        mesa
        libGL
        vulkan-loader
        wayland
        libxkbcommon
        libx11
        libxext
        libxrandr
        libxcb
        libxcomposite
        libxdamage
        libxfixes
        libxtst
        libxrender
        libxi
        libxcursor
        libxscrnsaver
        libxshmfence
        pango
        cairo
        gdk-pixbuf
        freetype
        fontconfig
        libsecret
        libpulseaudio
        libnotify
      ];
    };

    # Prisma will not download its engines here: it reads /etc/os-release, asks
    # for a binary target named linux-nixos and gets a 404, because no such build
    # is published. Its own error says to supply the paths instead, and nixpkgs
    # builds the engines against this system's glibc and OpenSSL -- nix-ld cannot
    # help with a file that was never downloaded. These are the four variables
    # the engines package declares in its own setup-hook, which is what a Nix
    # development shell would set; setting them here covers every project without
    # one. The major version has to match the projects on the machine, which are
    # on Prisma 6: nothing checks the version, so a project on another major
    # exports these itself and its own value wins. Prisma 7 drops the query
    # engine, which leaves only the schema engine for migrations.
    environment.sessionVariables =
      let
        engines = pkgs.prisma-engines_6;
      in
      {
        PRISMA_SCHEMA_ENGINE_BINARY = "${engines}/bin/schema-engine";
        PRISMA_QUERY_ENGINE_BINARY = "${engines}/bin/query-engine";
        PRISMA_QUERY_ENGINE_LIBRARY = "${engines}/lib/libquery_engine.node";
        PRISMA_FMT_BINARY = "${engines}/bin/prisma-fmt";
      };

    services.postgresql = {
      enable = true;
      package = pkgs.postgresql_18;
      ensureUsers = [
        {
          name = user;
          ensureClauses.superuser = true;
        }
        {
          # What applications connect as, over loopback TCP, instead of each one
          # running as the owner's superuser account. The password is here in the
          # clear on purpose: postgres listens on localhost alone, so it guards
          # nothing that is not already running on this machine. See
          # docs/decisions/20261228-development-credentials-in-the-clear.md.
          # There is no system user of this name, so the local socket's peer
          # authentication refuses the role: applications need `-h localhost`.
          name = "app";
          ensureClauses = {
            password = "qwerty";
            # So that a framework's own `db:create` works. It owns what it
            # creates and cannot reach another role's databases.
            createdb = true;
          };
        }
      ];
    };

    environment.systemPackages = [
      # Both release near-daily and can't self-update out of the store; stable
      # lags weeks. pi's advertised installer is `npm install -g` into a
      # writable prefix, which it has no way to find here.
      unstable.claude-code
      unstable.pi-coding-agent
    ]
    ++ (with pkgs; [
      # C toolchain, the NixOS counterpart to Arch's base-devel: treesitter
      # parsers, cgo, native npm/gem extensions. mise runtimes stay precompiled
      # (all_compile = false in the mise config) and run via nix-ld above.
      gcc
      gnumake
      pkg-config

      # adb and fastboot. Just the package: `programs.adb.enable` is not in the
      # pinned nixpkgs. systemd's own 70-uaccess.rules tags the ADB and Fastboot
      # USB interfaces, so logind ACLs the device node to the seat user, and
      # neither a udev rules package nor an adbusers group is the mechanism any
      # more. If a phone ever does read `no permissions`, check with
      # `udevadm info` whether ID_DEBUG_APPLIANCE was set and add a local rule;
      # android-udev-rules was removed for the same reason and only throws.
      android-tools

      caddy
      cloudflared
      docker-buildx
      docker-compose
      lazydocker
      opentofu
      pandoc
      texliveMedium
      valkey
    ]);
  };
}

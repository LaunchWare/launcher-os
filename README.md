# launcher-os

A NixOS flake that builds a Hyprland and [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell) workstation. `nixos-rebuild switch` is the only way anything gets installed, so the configuration cannot drift from the running machine.

- [Product overview](docs/product/overview.md): what it does, what it leaves out, and its known limitations
- [Architecture](docs/architecture/overview.md): how the repository is put together
- [Decisions](docs/decisions/): why it is this way
- [NixOS migration](docs/changes/nixos-migration/prd.md): the work in progress

## Installing a machine

**Installing madthinkpad erases the whole disk, including any `/home`.** A host that lists no partitions under `launcher-os.install` erases everything. One that does formats only those under `format`. madxp lists its partitions: it formats `/` and keeps `/boot` and `/home`. The installer says which before it changes anything.

### 1. Make the USB stick

Get the **minimal** ISO and its `.sha256` file from <https://nixos.org/download>. The graphical ISO's installer cannot install from a flake.

```sh
sha256sum -c nixos-minimal-*-x86_64-linux.iso.sha256
lsblk -o NAME,SIZE,MODEL,TRAN            # identify the stick by size and model
sudo dd if=<iso-file> of=/dev/sdX bs=4M status=progress conv=fsync oflag=direct
```

`of=` is the whole device (`/dev/sda`), not a partition (`/dev/sda1`).

### 2. Boot it

On the ThinkPad, open the BIOS with F1 at power-on and **disable Secure Boot**, because the boot loader is unsigned. Boot the stick from the F12 menu, then get online with `nmtui`.

### 3. Install

```sh
sudo nix --extra-experimental-features "nix-command flakes" \
  run github:LaunchWare/launcher-os#install -- madthinkpad
```

It shows what it will erase and waits for you to type the host name before erasing anything. At the end it asks for your password. Root gets none; use `sudo`. Reboot when it finishes.

### 4. First login

Log in, open a terminal, connect with `nmtui`, then run:

```sh
los bootstrap https://github.com/dpickett/dotfiles.git
```

If the install kept your home directory, run this before `los switch`. It copies the new hardware configuration from `/etc/nixos/launcher-os` into `~/work/launcher-os` and commits it; until then `los switch` would build with the old one.

### 5. Smoke test

| Check | How |
|---|---|
| Hyprland defaults | `ls /etc/launcher-os/hypr`; `SUPER + Space` opens the launcher |
| Desktop shell | `systemctl --user status dms` |
| Monitor daemon | `systemctl --user status hyprmoncfgd` |
| Voice to text | `SUPER + SHIFT + Space` toggles Handy |
| mise toolchains | `node -e 'console.log(process.version)'`, `ruby -v` |
| Native dependencies | `npm i esbuild sharp` and `gem install pg nokogiri` in a scratch directory |
| Docker | `docker run --rm hello-world` |
| PostgreSQL | `createdb scratch && dropdb scratch` |
| The application role | `PGPASSWORD=qwerty psql -h localhost -U app -c 'select current_user'`. The `-h` is needed: there is no system user `app`, so the local socket refuses it |
| Android device | plug in a phone with USB debugging on, accept its prompt, then `adb devices`: it reads `device`, not `no permissions` |
| Hibernate | `systemctl hibernate`, then power on: the session is restored |

If a mise program reports a missing shared library, find it with `LD_DEBUG=libs <binary>` and add it to `programs.nix-ld.libraries` in `modules/dev.nix`.

## Day to day

```sh
los switch     # rebuild this host, then apply the dotfiles
```

`los` finds the flake at `~/work/launcher-os`; override that with `LAUNCHER_OS_FLAKE`. To roll back, pick an earlier entry in the boot menu.

## Checks

```sh
nix run .#check            # formatting, lint and syntax
nix run .#check -- --full  # the above, plus evaluating every host
nix fmt                    # format the Nix sources
```

Turn on the git hooks once per clone:

```sh
git config core.hooksPath .githooks
```

## The Arch installer

`install/` is the old Arch setup. Nothing in the flake uses it, and it will be deleted when the migration finishes. The current installer is `pkgs/install.sh`.

host="${1:-}"
repo="${LAUNCHER_OS_REPO:-https://github.com/LaunchWare/launcher-os.git}"
branch="${LAUNCHER_OS_BRANCH:-main}"
src=/tmp/launcher-os

if [[ -z "$host" ]]; then
  echo "Usage: launcher-os-install <host>   (repo: $repo, branch: $branch)" >&2
  exit 1
fi

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo nix run ...#install -- $host" >&2
  exit 1
fi

rm -rf "$src"
git clone --branch "$branch" "$repo" "$src"

settings=$(nix --extra-experimental-features 'nix-command flakes' build \
  --no-link --print-out-paths "$src#nixosConfigurations.$host.config.system.build.installSettings")

launcher-os-install-host "$settings" "$src" --flake "$src#$host"

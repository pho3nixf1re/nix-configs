#!/usr/bin/env bash
# Usage: update.sh latest|apply
#   latest  Print the version of Shuck's newest release tag.
#   apply   Write that version and its hashes to package.nix.

set -euo pipefail

mode="${1:-}"
case "$mode" in
latest | apply) ;;
*)
    echo "Usage: $0 latest|apply" >&2
    exit 2
    ;;
esac

version=$(git ls-remote --tags --refs https://github.com/ewhauser/shuck |
    sed -n 's|.*refs/tags/v\([0-9.]*\)$|\1|p' | sort -V | tail -n 1)

if [ "$mode" = latest ]; then
    echo "$version"
    exit
fi

cd "$(dirname "${BASH_SOURCE[0]}")"
cd "$(git rev-parse --show-toplevel)"
nix run --inputs-from . nixpkgs-latest#nix-update -- --flake --version "$version" shuck

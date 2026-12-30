#!/usr/bin/env bash
# Usage: update.sh latest|apply
#   latest  Print the version of Orca's latest stable release.
#   apply   Write that version, its hashes and its Electron version to package.nix.

set -euo pipefail

mode="${1:-}"
case "$mode" in
latest | apply) ;;
*)
    echo "Usage: $0 latest|apply" >&2
    exit 2
    ;;
esac

cd "$(dirname "${BASH_SOURCE[0]}")"

fetch() {
    curl --fail --silent --show-error --location --retry 3 "$1"
}

# Prints "version sha512" for the .deb of one architecture. The arm64 list has a suffix.
newest() {
    fetch "https://github.com/stablyai/orca/releases/latest/download/latest-linux$2.yml" |
        awk -v suffix="_$1.deb" '
            $1 == "version:" { version = $2 }
            $1 == "-" && $2 == "url:" { wanted = (substr($3, length($3) - length(suffix) + 1) == suffix) }
            wanted && $1 == "sha512:" { print version, $2; wanted = 0 }
        '
}

amd64=$(newest amd64 "")
arm64=$(newest arm64 -arm64)
version="${amd64% *}"
if [[ ! $version =~ ^[0-9]+(\.[0-9]+)+$ ]] || [ "$version" != "${arm64% *}" ]; then
    echo "Unexpected versions: amd64 '${amd64% *}', arm64 '${arm64% *}'" >&2
    exit 1
fi

if [ "$mode" = latest ]; then
    echo "$version"
    exit
fi

electron=$(fetch "https://raw.githubusercontent.com/stablyai/orca/v$version/package.json" |
    jq --exit-status --raw-output '.devDependencies.electron | capture("(?<major>[0-9]+)").major')

VERSION="$version" AMD64="sha512-${amd64#* }" ARM64="sha512-${arm64#* }" ELECTRON="$electron" perl -0pi -e '
    s/(\n  version = ")[^"]+/$1$ENV{VERSION}/ or die "version not found\n";
    s/(x86_64-linux = ")sha[^"]+/$1$ENV{AMD64}/ or die "amd64 hash not found\n";
    s/(aarch64-linux = ")sha[^"]+/$1$ENV{ARM64}/ or die "arm64 hash not found\n";
    s/\belectron_\d+/electron_$ENV{ELECTRON}/g or die "electron not found\n";
' package.nix
echo "package.nix is at $version"

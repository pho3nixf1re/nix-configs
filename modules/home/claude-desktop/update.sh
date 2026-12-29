#!/usr/bin/env bash
# Usage: update.sh latest|apply
#   latest  Print the newest version in Anthropic's signed package index.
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

cd "$(dirname "${BASH_SOURCE[0]}")"
index="https://downloads.claude.ai/claude-desktop/apt/stable/dists/stable"
flake=$(git rev-parse --show-toplevel)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

fetch() {
    curl --fail --silent --show-error --location --retry 3 --output "$2" "$index/$1"
}

with_gnupg() {
    nix shell --inputs-from "$flake" nixpkgs-latest#gnupg --command "$@"
}

# InRelease holds the same data, but its signature does not verify.
fetch Release "$tmp/Release"
fetch Release.gpg "$tmp/Release.gpg"
with_gnupg gpg --homedir "$tmp" --quiet --dearmor --output "$tmp/key.gpg" anthropic-signing-key.asc
if ! with_gnupg gpgv --keyring "$tmp/key.gpg" "$tmp/Release.gpg" "$tmp/Release" 2> "$tmp/gpgv.log"; then
    cat "$tmp/gpgv.log" >&2
    exit 1
fi

# Prints "version sha256" for the newest release of one architecture.
newest() {
    local file="main/binary-$1/Packages" expected actual

    fetch "$file" "$tmp/Packages-$1"
    expected=$(awk -v file="$file" '/^[^ ]/ { sha256 = ($0 == "SHA256:") } sha256 && $3 == file { print $1 }' "$tmp/Release")
    actual=$(nix hash file --type sha256 --base16 "$tmp/Packages-$1")
    if [ -z "$expected" ] || [ "$expected" != "$actual" ]; then
        echo "$file does not match the signed Release file" >&2
        return 1
    fi
    awk '
        /^Package: / { wanted = ($2 == "claude-desktop") }
        wanted && /^Version: / { version = $2 }
        wanted && /^SHA256: / { print version, $2 }
    ' "$tmp/Packages-$1" | sort -V | tail -n 1
}

amd64=$(newest amd64)
arm64=$(newest arm64)
version="${amd64% *}"
if [[ ! $version =~ ^[0-9]+(\.[0-9]+)+$ ]] || [ "$version" != "${arm64% *}" ]; then
    echo "Unexpected versions: amd64 '${amd64% *}', arm64 '${arm64% *}'" >&2
    exit 1
fi

if [ "$mode" = latest ]; then
    echo "$version"
    exit
fi

sri() {
    nix hash convert --hash-algo sha256 --to sri "$1"
}

amd64_hash=$(sri "${amd64#* }")
arm64_hash=$(sri "${arm64#* }")
VERSION="$version" AMD64="$amd64_hash" ARM64="$arm64_hash" perl -0pi -e '
    s/(\n  version = ")[^"]+/$1$ENV{VERSION}/ or die "version not found\n";
    s/(arch = "amd64";\s+hash = ")[^"]+/$1$ENV{AMD64}/ or die "amd64 hash not found\n";
    s/(arch = "arm64";\s+hash = ")[^"]+/$1$ENV{ARM64}/ or die "arm64 hash not found\n";
' package.nix
echo "package.nix is at $version"

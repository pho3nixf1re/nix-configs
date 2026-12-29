#!/usr/bin/env bash
# Run with `nix run .#setup-secrets`, which supplies the tools and SOPS_CONFIG.

set -euo pipefail

SSH_KEY_ITEM="${SSH_KEY_ITEM:-op://Private/Nix Secrets Key/private key}"
AGE_KEY_FILE="${AGE_KEY_FILE:-$HOME/.config/sops/age/keys.txt}"

usage() {
    cat << USAGE
Usage: nix run .#setup-secrets [-- --force]

Fetches this repository's decryption key from 1Password, saves it to
$AGE_KEY_FILE and starts the services that need it.

  --force   Fetch the key again even if it already exists
USAGE
}

force=0
case "${1:-}" in
"") ;;
--force) force=1 ;;
-h | --help)
    usage; exit 0
    ;;
*)
    usage >&2; exit 1
    ;;
esac

die() {
    echo "Error: $*" >&2
    exit 1
}

fetch_key() {
    op read "$SSH_KEY_ITEM" > "$1"
}

sign_in() {
    local session
    if [[ -z "$(op account list 2> /dev/null || true)" ]]; then
        session="$(op account add --signin)"
    else
        session="$(op signin)"
    fi
    eval "$session"
}

if [[ -f "$AGE_KEY_FILE" && $force -eq 0 ]]; then
    echo "Using the existing key at $AGE_KEY_FILE."
    new_key="$AGE_KEY_FILE"
else
    command -v op > /dev/null ||
        die "the 1Password CLI (op) is missing. Build this machine's configuration first; it installs op."

    umask 077
    work_dir="$(mktemp -d)"
    trap 'rm -rf "$work_dir"' EXIT

    echo "Fetching the key from 1Password..."
    if ! fetch_key "$work_dir/ssh"; then
        echo "Signing in to 1Password..."
        sign_in || die "could not sign in to 1Password."
        fetch_key "$work_dir/ssh" || die "could not read $SSH_KEY_ITEM. Set SSH_KEY_ITEM if the item has moved."
    fi

    # 1Password exports PKCS#8, which ssh-to-age can't read. ssh-keygen -p
    # rewrites the file in OpenSSH format.
    ssh-keygen -q -p -P "" -N "" -f "$work_dir/ssh" > /dev/null ||
        die "could not convert the SSH key."
    ssh-to-age -private-key -i "$work_dir/ssh" -o "$work_dir/age" ||
        die "could not derive the age key. The SSH key must be ed25519."
    new_key="$work_dir/age"
fi

public_key="$(age-keygen -y "$new_key")"
grep -qF "$public_key" "$SOPS_CONFIG" ||
    die "the key does not match any recipient in .sops.yaml ($public_key)."

if [[ "$new_key" != "$AGE_KEY_FILE" ]]; then
    mkdir -p "$(dirname "$AGE_KEY_FILE")"
    install -m 600 "$new_key" "$AGE_KEY_FILE"
    echo "Saved the key to $AGE_KEY_FILE."
fi

if [[ "$(uname)" != Linux ]] || ! systemctl --user cat sops-nix.service > /dev/null 2>&1; then
    echo "No services on this machine use secrets yet. Done."
    exit 0
fi

echo "Decrypting secrets..."
systemctl --user restart sops-nix.service ||
    die "decryption failed. See: journalctl --user -u sops-nix"

failed=0
while read -r unit _; do
    echo "Starting $unit..."
    systemctl --user restart "$unit" || {
        echo "Warning: $unit did not start. See: journalctl --user -u $unit" >&2
        failed=1
    }
done < <(systemctl --user list-unit-files 'smb-mount-*.service' --no-legend --plain)

[[ $failed -eq 0 ]] || exit 1
echo "Done."

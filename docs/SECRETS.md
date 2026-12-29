# Secrets Management

Secrets are encrypted with [sops](https://getsops.io) and committed to `secrets/`.
[sops-nix](https://github.com/Mic92/sops-nix) decrypts them on each machine when
the configuration is activated or at login, never at build time.

All machines share one age key. It is derived from an SSH key in 1Password, and
its public half is listed in `.sops.yaml`.

| File                | Contents                | Used by                                        |
| ------------------- | ----------------------- | ---------------------------------------------- |
| `secrets/smb.yaml`  | NAS login               | NixOS, Steam Deck                              |
| `secrets/wifi.yaml` | Access point passphrase | NixOS, only when `local.wirelessAp` is enabled |

## New Machine

Build the configuration first, then run this once:

```bash
nix run github:pho3nixf1re/nix-configs#setup-secrets
```

The full order is in the [README](../README.md#setting-up-a-new-machine). Until
the command has run, the services that need secrets are skipped and everything
else works.

The command:

1. Reads the SSH key from 1Password, signing in if needed.
2. Derives the age key and checks it against `.sops.yaml`.
3. Saves it to `~/.config/sops/age/keys.txt`.
4. Decrypts the secrets and starts the NAS mount.

It keeps an existing key. Pass `-- --force` to fetch the key again.

On the Steam Deck the NAS folder is mounted even away from home. It returns
errors until the LAN or VPN is available, then works without a restart. Files
saved while offline are kept in `~/.cache/rclone` and uploaded on reconnection.

## Changing the NAS Login

Update the item in 1Password, then:

```bash
./setup-smb-secrets.sh
git commit -m "Update NAS login" secrets/smb.yaml
nix-apply
```

Other machines pick it up when they pull and run `nix-apply`.

## Adding a Secret

1. Add a rule for `secrets/<name>.yaml` to `.sops.yaml`.
2. Run `nix run nixpkgs#sops -- secrets/<name>.yaml` and enter the values. On
   macOS, set `SOPS_AGE_KEY_FILE=~/.config/sops/age/keys.txt` first, because sops
   looks in `~/Library/Application Support` by default.
3. Commit the encrypted file.
4. Declare it with `sops.secrets.<key>` in the module that uses it.
5. Give any service that reads it a `ConditionPathExists` on the decrypted file,
   so a machine without the key can still be built.

## Replacing the Key

Anyone with the age key can decrypt every secret, including older versions in
this public repository's history. If a machine is compromised, change the
secrets themselves as well as the key.

1. Replace the SSH key in 1Password with a new ed25519 key.
2. Put its public age key in `.sops.yaml`
   (`nix run nixpkgs#ssh-to-age -- -i key.pub`).
3. While the old key is still at `~/.config/sops/age/keys.txt`, run
   `nix run nixpkgs#sops -- updatekeys secrets/<name>.yaml` for each file.
4. Commit, then run `nix run .#setup-secrets -- --force` on every machine.

## Overrides

| Variable               | Default                                    |
| ---------------------- | ------------------------------------------ |
| `SSH_KEY_ITEM`         | `op://Private/Nix Secrets Key/private key` |
| `SMB_CREDENTIALS_ITEM` | `op://Private/Feliciterra NAS - mturney`   |
| `AGE_KEY_FILE`         | `~/.config/sops/age/keys.txt`              |

## Troubleshooting

- **Decryption failed:** `journalctl --user -u sops-nix`
- **NAS not mounted:** `journalctl --user -u smb-mount-feliciterra`
- **1Password item not found:** `op item list --categories "SSH Key"`, then set
  `SSH_KEY_ITEM`.

# NixOS + macOS + SteamOS Unified Configuration

A single Nix flake–based repository supporting:

- **Full NixOS system configurations**
- **nix-darwin macOS system configurations**
- **Portable Home Manager configurations** for SteamOS (Arch + KDE Plasma) and other non-NixOS distros

## Repository Structure

```text
.
├── flake.nix              # Main flake entry point
├── hosts/                 # Host-specific configurations (NixOS, nix-darwin, Home Manager)
├── modules/               # Reusable Nix modules organized by system type
│   ├── home/             # Home Manager user configurations and dotfiles
│   ├── darwin/           # macOS (nix-darwin) specific modules
│   ├── system/           # System-level configurations
│   └── shells/           # Shell environment and development shells
├── profiles/             # Composable profiles that combine multiple modules
├── secrets/              # Encrypted secrets (managed via sops-nix)
└── docs/                 # Documentation and guides
```

## Quick Start

### On NixOS

```bash
sudo nixos-rebuild switch --flake .#pho3nixf1re-nixos
```

### On SteamOS

```bash
nix run home-manager/master -- switch --flake .#deck
```

### On macOS with nix-darwin

First time setup requires installing [nix-darwin](https://github.com/nix-darwin/nix-darwin#readme):

```bash
# Build and activate the darwin configuration
# (use pho3nixf1re-macos on the personal Mac, cvent-macos on the work Mac)
sudo nix run nix-darwin/master#darwin-rebuild -- switch --flake .#pho3nixf1re-macos

# After first activation, use darwin-rebuild for subsequent builds
sudo darwin-rebuild switch --flake .#pho3nixf1re-macos
```

## Secrets

On a fresh installation, set up the age decryption key from 1Password:

```bash
# Generate age key (one-time setup per machine)
./setup-age-key.sh
```

To create or update encrypted SMB credentials:

```bash
# Fetches credentials from 1Password and encrypts them with sops
./setup-smb-secrets.sh
```

The age key enables sops-nix to decrypt secrets at build time. You only need to
run `setup-smb-secrets.sh` if the encrypted secrets need to be created or
refreshed after changing in 1Password.

For more details, see [SECRETS.md](docs/SECRETS.md).

## Environment Variables

### NIX_FLAKE_PATH

The `NIX_FLAKE_PATH` environment variable points to your nix-configs repository
location and is set in [modules/home/zsh/zsh.nix](modules/home/zsh/zsh.nix#L19).

**On fresh installations, this repository must be cloned to
`$HOME/nix-configs`** for the configuration to work correctly. This location is
hardcoded in the shell configuration and used throughout the system setup
process.

The variable is used by nix shell aliases (`nix-apply`, `nix-update`,
`nix-flake`, etc.) to locate the flake without requiring an explicit `--flake`
path argument on every command.

## Checks

```bash
nix fmt          # Format every supported file
nix flake check  # Check formatting, lint, check spelling and scan for secrets
```

The linters aren't installed on any machine. To run one by hand, enter the dev
shell that has them all:

```bash
nix develop .#lint
shuck check .
```

To scan for secrets before every commit, run this once in each clone:

```bash
git config core.hooksPath .githooks
```

## Temporary workarounds

Flag a workaround that should be removed later with a `FOLLOWUP` comment on one
line. The condition says what it is waiting for, and the text says what to do then:

```nix
# FOLLOWUP(pr NixOS/nixpkgs#123 in nixpkgs-latest): remove the foo override
# FOLLOWUP(cached foo for aarch64-darwin in nixpkgs-latest): remove the foo override
```

- `pr` waits until the pull request is merged and has reached the branch that the
  flake input follows.
- `cached` waits until the unmodified package is in cache.nixos.org. Use it when
  there is no pull request to wait for.

A workflow checks every comment on Mondays and opens one issue for each that needs
action. It also opens one if the pull request is closed without being merged.

## Documentation

- **[AGENTS.md](docs/AGENTS.md)** - Instructions for AI/human agents
- **[SECRETS.md](docs/SECRETS.md)** - Secrets management with 1Password & sops-nix

## Available Configurations

**pho3nixf1re-nixos** (NixOS)

- Target: Full desktop system

**pho3nixf1re-macos** (nix-darwin)

- Target: macOS personal system

**cvent-macos** (nix-darwin)

- Target: macOS work system

**deck** (Home Manager)

- Target: Steam Deck user config

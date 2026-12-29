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

## Setting Up a New Machine

Every machine follows the same order: clone, build, then set up secrets. The
first build doesn't need any secrets, and it installs the 1Password app and
command line tool that the last step uses.

### 1. Clone the repository

It must be at `$HOME/nix-configs` (see [NIX_FLAKE_PATH](#nix_flake_path)).

```bash
git clone https://github.com/pho3nixf1re/nix-configs.git ~/nix-configs
cd ~/nix-configs
```

A fresh NixOS install has no Git, so run `nix-shell -p git` first.

### 2. Build

**NixOS.** After a reinstall the disk IDs change, so regenerate the hardware
configuration before building:

```bash
nixos-generate-config --show-hardware-config > hosts/pho3nixf1re-nixos/hardware-configuration.nix
sudo nixos-rebuild switch --flake .#pho3nixf1re-nixos
```

**macOS.** Install Nix first. Use `pho3nixf1re-macos` on the personal Mac and
`cvent-macos` on the work Mac:

```bash
sudo nix --extra-experimental-features "nix-command flakes" run nix-darwin/master#darwin-rebuild -- switch --flake .#pho3nixf1re-macos
```

**Steam Deck.** Install Nix first:

```bash
nix --extra-experimental-features "nix-command flakes" run home-manager/master -- switch --flake .#deck
```

### 3. Set up secrets (NixOS and Steam Deck)

Neither Mac uses secrets from this repository, so skip this step there.

Sign in to the 1Password app and turn on **Settings > Developer > Integrate with
1Password CLI**. Then, in a new terminal:

```bash
nix run .#setup-secrets
```

The command fetches the decryption key from 1Password, checks that it matches
this repository and starts the services that need it. It is safe to run again.

See [SECRETS.md](docs/SECRETS.md) for how secrets work and how to change them.

### Later builds

Open a new shell and run `nix-apply`.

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

# NixOS + macOS + SteamOS Unified Configuration

A single Nix flake–based repository supporting:

- **Full NixOS system configurations**
- **nix-darwin macOS system configurations**
- **Portable Home Manager configurations** for SteamOS (Arch + KDE Plasma) and other non-NixOS distros

## Repository Structure

```text
.
├── flake.nix              # Inputs, and imports of the files below
├── hosts.nix              # Every machine: its system, user and use cases
├── usecases/              # One file per use case, with its NixOS, macOS and Home Manager parts
├── flake-modules/         # flake-parts modules that build the flake outputs
├── hosts/                 # Hardware, disks, networking and other settings of one machine
├── modules/               # Reusable Nix modules organized by system type
│   ├── checks/           # Lint, format and secret scan checks
│   ├── home/             # Home Manager user configurations and dotfiles
│   ├── darwin/           # macOS (nix-darwin) specific modules
│   ├── system/           # System-level configurations
│   └── shells/           # Shell environment and development shells
├── secrets/              # Encrypted secrets (managed via sops-nix)
└── docs/                 # Documentation and guides
```

## Changing What a Machine Gets

Each machine in [hosts.nix](hosts.nix) lists its use cases, and each file in
`usecases/` holds everything for one of them, whether it comes from Nix,
Homebrew, the App Store or Flatpak.

- **Add an app:** put it in the use case it belongs to. Every machine with that use
  case gets it.
- **Add or remove a use case on a machine:** edit its `useCases` list. An unknown
  name stops the build with an error.
- **Add a use case:** create `usecases/<name>.nix`. It is loaded automatically once
  Git tracks it.

```nix
{
  flake.modules.nixos.gaming = {
    programs.steam.enable = true;
  };

  flake.modules.homeManager.gaming = { pkgs, ... }: {
    home.packages = [ pkgs.heroic ];
  };
}
```

A use case can have a `nixos`, `darwin` and `homeManager` part. Machines ignore the
parts for other systems. Don't import one use case from another, because lists such
as Homebrew casks would then contain duplicates.

### Flatpak apps

Every Linux machine with the `plasma` use case manages Flatpak apps. List
[Flathub](https://flathub.org) app IDs in the `homeManager` part of a use case. Macs
ignore the list.

```nix
flake.modules.homeManager.personal = {
  services.flatpak.packages = [ "com.discordapp.Discord" ];
};
```

- `nix-apply` installs listed apps for the whole system on NixOS, and for the user on
  other distros such as SteamOS. It leaves an app that is already installed there as
  it is.
- Update apps with Discover or `flatpak update`. `nix-apply` never changes their
  versions.
- Apps installed by hand stay installed. Removing an app from the list uninstalls
  it, but keeps its data in `~/.var/app`.
- If you uninstall a listed app by hand, `nix-apply` doesn't install it again.

## Setting Up a New Machine

Nix runs this configuration straight from GitHub, so a new machine needs neither
a clone nor a GitHub login. The first build doesn't need any secrets, and it
installs the 1Password app and command line tool that the later steps use.

### 1. Build

**macOS.** Install Nix first. Use `pho3nixf1re-macos` on the personal Mac and
`cvent-macos` on the work Mac:

```bash
sudo nix --extra-experimental-features "nix-command flakes" run nix-darwin/master#darwin-rebuild -- switch --flake github:pho3nixf1re/nix-configs#pho3nixf1re-macos
```

**Steam Deck.** Install Nix first:

```bash
nix --extra-experimental-features "nix-command flakes" run home-manager/master -- switch --flake github:pho3nixf1re/nix-configs#deck
```

**NixOS.** If the disks still have the IDs in
[hardware-configuration.nix](hosts/pho3nixf1re-nixos/hardware-configuration.nix):

```bash
sudo nixos-rebuild switch --flake github:pho3nixf1re/nix-configs#pho3nixf1re-nixos
```

Reformatting changes those IDs, and a build with the old ones won't boot. After a
reinstall, clone over HTTPS, which needs no login, and update the file first:

```bash
nix-shell -p git --run "git clone https://github.com/pho3nixf1re/nix-configs.git ~/nix-configs"
cd ~/nix-configs
nixos-generate-config --show-hardware-config > hosts/pho3nixf1re-nixos/hardware-configuration.nix
sudo nixos-rebuild switch --flake .#pho3nixf1re-nixos
```

### 2. Set up secrets (NixOS and Steam Deck)

Neither Mac uses secrets from this repository, so skip this step there.

Sign in to the 1Password app and turn on **Settings > Developer > Integrate with
1Password CLI**. Then, in a new terminal:

```bash
nix --extra-experimental-features "nix-command flakes" run github:pho3nixf1re/nix-configs#setup-secrets
```

The command fetches the decryption key from 1Password, checks that it matches
this repository and starts the services that need it. It is safe to run again.

See [SECRETS.md](docs/SECRETS.md) for how secrets work and how to change them.

### 3. Clone for later changes

`nix-apply` and the other aliases use a clone at `$HOME/nix-configs`. To push
from it with the GitHub key in 1Password, turn on **Settings > Developer > Use
the SSH agent** in the 1Password app, then:

```bash
git clone git@github.com:pho3nixf1re/nix-configs.git ~/nix-configs
```

If you already cloned over HTTPS, switch that clone to SSH instead:

```bash
git -C ~/nix-configs remote set-url origin git@github.com:pho3nixf1re/nix-configs.git
```

From then on, run `nix-apply` to build.

## Environment Variables

### NIX_FLAKE_PATH

The `NIX_FLAKE_PATH` environment variable points to your nix-configs repository
location and is set in [modules/home/zsh/zsh.nix](modules/home/zsh/zsh.nix#L19).

The path is hardcoded to `$HOME/nix-configs`, so clone the repository there. The
first build doesn't need the clone.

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

## Package updates

Packages pinned in this repository have an `update.sh` next to their `package.nix`:

- `update.sh latest` prints the newest version.
- `update.sh apply` writes that version and its hashes to `package.nix`.

A workflow runs every `modules/**/update.sh` on Mondays and opens an issue for each
package that is out of date. To add a package to the check, add these two files in a
directory named after it. The workflow needs no change.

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

The same workflow checks every comment on Mondays and opens one issue for each that needs
action. It also opens one if the pull request is closed without being merged.

## Documentation

- **[AGENTS.md](AGENTS.md)** - Instructions for AI/human agents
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

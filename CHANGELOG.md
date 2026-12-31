# Changelog

## 2026-12-31

### Added

- Global instructions for coding agents in `~/.agents/AGENTS.md`, on every machine:
  use Nix for temporary tooling, and Context7 for library documentation. Claude Code
  references the file, and opencode and Copilot link to it, also when Orca starts
  them. Edit the rules in `modules/home/agent-rules/`.

## 2026-12-30

### Added

- Orca, an IDE for running coding agents side by side, on every machine. The Macs get
  it from Orca's Homebrew tap and it updates itself there. NixOS and the Steam Deck
  build it from Orca's official Linux package. The packaging is a copy of an open
  nixpkgs pull request, until that is merged. On Linux the command is `orca-ide`.
  Its usage data is turned off on every machine.
- `modules/home/orca/update.sh apply` updates Orca on Linux.

### Changed

- `nix-update --homebrew` also updates `homebrew-orca`.
- One weekly workflow replaces the separate ones for Shuck, Claude Desktop and
  `FOLLOWUP` comments, and covers Orca. It checks every package that has an
  `update.sh` next to its `package.nix`, so a new package needs no
  workflow change. See the README.
- `modules/checks/shuck/update.sh apply` updates Shuck.
- Claude Desktop on Linux is updated from 20.3155.2 to 20.10192.0.

## 2026-12-29

### Added

- CI workflow that runs `nix flake check` for every supported system and
  evaluates all four machine configurations on pull requests.
- `CI passed` check that succeeds only when every other CI job does, so the
  branch rule can require one check instead of listing them all.
- `nix fmt` formats Nix, shell, zsh, Lua, Markdown, TOML, YAML and JSON files.
- `nix flake check` and a new CI job check formatting, lint each language, check
  spelling and scan for leaked secrets. Shell and zsh files are linted with Shuck,
  which CI caches. CI also scans the full Git history.
- `lint` dev shell with every linter, for running them by hand.
- Weekly workflow that opens an issue when a new Shuck version is out.
- `FOLLOWUP` comments flag temporary workarounds. A weekly workflow checks them and
  opens an issue when one can be removed or its upstream fix was closed. See the
  README for the format.
- Optional pre-commit hook that blocks commits containing secrets. See the README
  to turn it on.
- `nix run .#setup-secrets` sets up secrets on a new machine after its first
  build. It replaces `setup-age-key.sh`.
- README steps for setting up a new machine directly from GitHub, without a clone
  or a GitHub login.
- Flatpak apps can be listed in a use case, and `nix-apply` installs them on NixOS
  and the Steam Deck. They are still updated with Discover or `flatpak update`, and
  apps installed by hand are left alone. Discord is the first one.
- Claude Desktop on NixOS and the Steam Deck, from Anthropic's official Linux package.
  The packaging is a copy of an open nixpkgs pull request, until that is merged.
- Weekly workflow that opens an issue when a new Claude Desktop version is out. Run
  `modules/home/claude-desktop/update.sh apply` to update.

### Changed

- `flake.nix` is now built with flake-parts. `hosts.nix` lists every machine and
  its modules, and `flake-modules/hosts.nix` builds them, so both Macs share one
  builder. No machine's configuration changes. This is the first step in
  organizing the repository by use case.
- `usecases/` replaces `profiles/` and the shared macOS app lists. Each file holds
  the NixOS, macOS and Home Manager parts of one use case, and `hosts.nix` lists
  the use cases of each machine.
- The Steam Deck's Nix config now turns on `nix-command` and flakes, like the other
  machines.
- `AGENTS.md` at the repository root is the only copy of the agent instructions, and
  its paths are now relative to the root.
- Steam, 1Password, Plasma and the NAS mount's `sudo` rule moved from the NixOS
  host file into their use cases. The host file now holds only hardware, boot,
  networking and other settings for that machine.
- Only the Cvent Mac's 1Password SSH agent offers keys from the Cvent vault.
- Firefox on the personal Mac comes only from Homebrew.
- `nix-update --latest` also updates `flake-parts`, `import-tree` and
  `nix-flatpak`.
- The README explains how to change what a machine gets, and `AGENTS.md` describes
  the arguments that modules receive.

### Removed

- Intel Mac (`x86_64-darwin`) dev shells. nixpkgs no longer supports the
  platform.
- DBeaver and TablePlus from both Macs.
- The unused `iterm2` and `canvas-compilation-libraries` modules.
- The unused `wireless-ap` module, its `secrets/wifi.yaml` passphrase, and the
  `hostapd` and `dnsmasq` command-line packages that came with it. The wired VR
  router setup is unchanged.
- `CLAUDE.md` and `docs/AGENTS.md`. Claude Code 2.1.277 and later reads
  `AGENTS.md` directly.

### Fixed

- Switching Home Manager failed on a machine without the sops key. Decryption
  and the NAS mount are now skipped until the key exists.
- The NAS mount on the deck needed a passwordless sudo rule that only exists on
  the NixOS host. The deck now mounts with rclone, which needs no sudo and
  reconnects when the LAN or VPN comes back.
- `nix flake check --all-systems` failed because `iterm-automation` was defined
  for Linux. The shell is now only defined on `aarch64-darwin`.
- The Duplicati tray autostart entry used the NixOS host's home directory on the
  deck. It now follows `services.duplicati.dataDir`.
- The Neovim plugin ownership check called the macOS form of `/usr/bin/stat`,
  which misreads the owner on the deck. It now uses `stat` from nixpkgs.
- Home Manager packages on the NixOS host now follow `nixpkgs-latest`, as the
  2026-09-28 entry describes. The `_module.args.pkgsPath` setting it mentions
  was missing from `flake.nix`, so modules using plain `pkgs` (Firefox, VS Code,
  Claude Code, ...) stayed on the system channel and `nix-update --latest` did
  not update them.
- KDE Connect is pinned to `pkgsSystem`, because its plugins must match the
  system's Plasma.
- Saved HTTPS Git logins on the NixOS host and the deck. The credential helper
  pointed at `/run/current-system/sw/bin`, where Home Manager never installs
  `git-credential-manager`; it now uses the package's store path.
- `nix-apply` failed on both Macs because WezTerm and `gfxstream`, which Colima
  pulls in, do not compile with the Clang 23 in the updated `nixpkgs-latest`. The
  Macs now build them with that error turned back into a warning.
- Discord didn't start at login on NixOS and the deck, because the autostart entry
  ran a command that the Flatpak doesn't provide.

## 2026-09-28

### Changed

- Home Manager packages on the NixOS host now come from the `nixpkgs-latest`
  application channel via `_module.args.pkgsPath`. Home Manager always reused
  the system channel before, which made `home-manager.follows` and
  `useGlobalPkgs` no-ops. Result: libation 13.5.0 → 14.2.2, calibre 9.14.0,
  firefox 156.0.1, nodejs 24.20.0, starship 1.26.0.
- `nixpkgs` 2026-07-23 → 2026-09-28 and `sops-nix` 2026-03-30 → 2026-09-27.
- `pkgsSystem` now means "the channel the system was built from" and is used
  for Plasma-dependent packages: Konsole, Yakuake and `discover`.
- Kernel 7.1 → 7.2 on the NixOS host; 7.1 reached end-of-life and was removed
  from nixpkgs.
- The deck and both macOS hosts now receive `pkgsLatest`, `pkgsSystem` and
  `sopsAgeKeyFile` as Home Manager extra args. The deck configuration could not
  be evaluated at all before.

### Fixed

- Deprecated `stdenv.isDarwin` usage in `modules/home/zsh/zsh.nix`.
- Dangling `pkgs` references in `modules/home/base.nix` left over from the
  switch to `pkgsLatest`.

### Known issues

- `nix flake check` fails on `modules/shells/iterm-automation.nix` (iTerm2 is
  aarch64-darwin only, but devShells are generated for every system).
  Pre-existing and unrelated to the above.

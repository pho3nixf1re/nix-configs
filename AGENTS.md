# Instructions for Coding Agents

This document provides guidelines for AI assistants and human contributors working on this Nix configuration repository.

## Golden Rules

### Do NOT

- ❌ Add system services or kernel config to Home Manager modules
- ❌ Put host-specific logic in use cases or modules—use `hosts/` instead
- ❌ Assume SteamOS system files are writable or persistent
- ❌ Create circular dependencies between modules
- ❌ Duplicate configuration across hosts—use a use case instead

### Do

- ✅ Keep modules minimal and single-purpose
- ✅ Prefer use cases for composing functionality
- ✅ Test that Home Manager configs work standalone
- ✅ Document non-obvious configuration choices
- ✅ Keep defaults minimal—users opt-in to features
- ✅ Flag temporary workarounds with a `FOLLOWUP` comment (format in the README)

## Platform Considerations

### NixOS

Full system control is available:

- Systemd services
- Kernel parameters
- Boot configuration
- Network management
- User creation

Place system-level config in `modules/system/`.

### SteamOS (and Immutable Distros)

**Critical constraints:**

- Root filesystem resets on updates
- System packages may be overwritten
- Only `$HOME` is reliably persistent

All SteamOS configuration must live in Home Manager. Never assume:

- Ability to install system packages
- Persistent `/etc` modifications
- Control over system services

### Generic Linux

For other distros (Ubuntu, Fedora, Arch):

- Add the machine to `hosts.nix` with `class = "homeManager"`
- Nix handles package installation via user profile
- No assumptions about system Nix installation method

## Module Guidelines

### Home Manager Modules

Place Home Manager modules in `modules/home/`.

### MacOS Modules

Place MacOS (darwin) modules in `modules/darwin/`.

### NixOS Modules

Place NixOS system modules in `modules/system/`.

### Use Cases (`usecases/`)

Each file holds one use case, with its parts for each system type:
`flake.modules.nixos.<name>`, `flake.modules.darwin.<name>` and
`flake.modules.homeManager.<name>`. `hosts.nix` lists the use cases of each
machine. Examples:

- **`core.nix`** — Shell, terminal, Git and editor on every machine.
- **`personal.nix`** — Apps for personal machines only.
- **`work.nix`** — Cvent settings and tools.

A use case must not import another one, because lists such as Homebrew casks
would then contain duplicates.

## Adding Features

### Checklist

1. **Identify scope**: Is this user-level or system-level? Is this MacOS or Linux?
2. **Choose location**:
   - User-level -> `modules/home/`
   - MacOS-specific -> `modules/darwin/`
   - System-level -> `modules/system/`
3. **Create focused module**: One concern per file
4. **Update the use case**: Import the new module in the matching `usecases/` file

## Common Patterns

### Conditional Configuration

```nix
{ config, lib, pkgs, ... }:

{
  # Only enable if another program is enabled
  programs.starship = lib.mkIf config.programs.zsh.enable {
    enable = true;
  };
}
```

### Package Overlays

Set `nixpkgs.overlays` in a module, and import that module from the use case that
needs it. `modules/darwin/clang-23-fixes.nix` is an example.

### Extra Arguments to Modules

`flake-modules/hosts.nix` passes these to modules, besides the usual `pkgs`:

- `pkgsLatest`: the application channel, for Home Manager modules on every
  machine and NixOS modules.
- `pkgsSystem`: the system channel, for Home Manager modules on Linux. Use it for
  packages that must match the running system, such as `kdePackages`.
- `primaryUser`: the user name, for NixOS modules and Home Manager on NixOS.

Add new ones there, in `specialArgs` (NixOS) or `extraSpecialArgs` (Home Manager).

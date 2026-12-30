{
  description = "NixOS configuration";

  inputs = {
    # System channel — updated deliberately (kernel, Plasma, system-level packages)
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    # Application channel — updated frequently (HM packages, apps, devShells)
    nixpkgs-latest.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      # home-manager follows the fast channel so HM packages stay current
      inputs.nixpkgs.follows = "nixpkgs-latest";
    };
    # See https://github.com/nix-community/nixpkgs-xr
    nixpkgs-xr.url = "github:nix-community/nixpkgs-xr";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs-latest";
    };
    import-tree.url = "github:vic/import-tree";
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs-latest";
    };
    nix-flatpak.url = "github:gmodena/nix-flatpak/latest";
    nix-darwin = {
      url = "github:LnL7/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs-latest";
    };
    nix-homebrew = {
      url = "github:zhaofengli/nix-homebrew";
    };

    # Optional: Declarative tap management
    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };
    homebrew-orca = {
      url = "github:stablyai/homebrew-orca";
      flake = false;
    };
  };

  outputs =
    inputs:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "aarch64-darwin"
        "x86_64-linux"
        "aarch64-linux"
      ];
      imports = [
        (inputs.import-tree ./flake-modules)
        (inputs.import-tree ./usecases)
        inputs.flake-parts.flakeModules.modules
        ./hosts.nix
      ];
    };
}

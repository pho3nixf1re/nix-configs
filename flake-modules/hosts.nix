{
  config,
  inputs,
  lib,
  ...
}:

let
  inherit (inputs)
    home-manager
    nix-darwin
    nix-flatpak
    nix-homebrew
    nixpkgs
    nixpkgs-latest
    nixpkgs-xr
    plasma-manager
    sops-nix
    ;

  # The application channel.
  mkPkgsLatest =
    system:
    import nixpkgs-latest {
      inherit system;
      config.allowUnfree = true;
    };

  linuxHomeModules = [
    plasma-manager.homeModules.plasma-manager
    sops-nix.homeManagerModules.sops
    nix-flatpak.homeManagerModules.nix-flatpak
  ];

  hostsOfClass = class: lib.filterAttrs (_: host: host.class == class) config.hosts;

  useCaseNames = lib.unique (lib.concatMap lib.attrNames (lib.attrValues config.flake.modules));

  # The parts of a host's use cases that exist for one class.
  partsFor =
    class: host:
    lib.concatMap (
      name: lib.optional (config.flake.modules.${class} ? ${name}) config.flake.modules.${class}.${name}
    ) host.useCases;

  homeModules =
    host:
    [
      {
        home.username = host.user;
        home.homeDirectory = (if host.class == "darwin" then "/Users/" else "/home/") + host.user;
        home.stateVersion = "26.05";
      }
    ]
    ++ partsFor "homeManager" host
    ++ host.home;

  mkNixos =
    host:
    let
      sharedArgs = {
        primaryUser = host.user;
        pkgsLatest = mkPkgsLatest "x86_64-linux";
      };
    in
    nixpkgs.lib.nixosSystem {
      specialArgs = sharedArgs;
      modules = [
        (
          { pkgs, ... }:
          {
            # pkgsSystem is for packages that must match the running system,
            # such as kdePackages.
            home-manager.extraSpecialArgs = sharedArgs // {
              pkgsSystem = pkgs;
            };
          }
        )
        nixpkgs-xr.nixosModules.nixpkgs-xr
      ]
      ++ partsFor "nixos" host
      ++ host.system
      ++ [
        sops-nix.nixosModules.sops
        nix-flatpak.nixosModules.nix-flatpak
        home-manager.nixosModules.home-manager
        {
          home-manager = {
            useGlobalPkgs = false;
            useUserPackages = true;
            backupFileExtension = "backup";
            sharedModules = linuxHomeModules;
            users.${host.user} = {
              _module.args.pkgsPath = nixpkgs-latest.outPath;
              nixpkgs.config.allowUnfree = true;
              imports = homeModules host;
            };
          };
        }
      ];
    };

  mkHome =
    host:
    let
      pkgs = mkPkgsLatest "x86_64-linux";
    in
    home-manager.lib.homeManagerConfiguration {
      inherit pkgs;
      extraSpecialArgs = {
        # There is no separate system channel here, so both names are the same.
        pkgsLatest = pkgs;
        pkgsSystem = pkgs;
      };
      modules = linuxHomeModules ++ homeModules host;
    };

  mkDarwin =
    host:
    nix-darwin.lib.darwinSystem {
      modules = [
        (
          { pkgs, ... }:
          {
            home-manager.extraSpecialArgs.pkgsLatest = mkPkgsLatest pkgs.stdenv.hostPlatform.system;
          }
        )
        nix-homebrew.darwinModules.nix-homebrew
      ]
      ++ partsFor "darwin" host
      ++ host.system
      ++ [
        home-manager.darwinModules.home-manager
        (
          { config, ... }:
          {
            nix-homebrew = {
              enable = true;
              # Also install Homebrew under the Intel prefix for Rosetta 2.
              enableRosetta = true;
              inherit (host) user;
              # Migrate existing Homebrew installations.
              autoMigrate = true;
              taps = {
                "homebrew/homebrew-core" = inputs.homebrew-core;
                "homebrew/homebrew-cask" = inputs.homebrew-cask;
              };
            };
            homebrew.taps = builtins.attrNames config.nix-homebrew.taps;

            system.primaryUser = host.user;
            users.users.${host.user} = {
              name = host.user;
              home = "/Users/${host.user}";
            };

            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "backup";
              sharedModules = [
                sops-nix.homeManagerModules.sops
                nix-flatpak.homeManagerModules.nix-flatpak
              ];
              users.${host.user}.imports = homeModules host;
            };
          }
        )
      ];
    };

  moduleList = lib.mkOption {
    type = lib.types.listOf lib.types.raw;
    default = [ ];
  };
in
{
  options.hosts = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          class = lib.mkOption {
            type = lib.types.enum [
              "nixos"
              "darwin"
              "homeManager"
            ];
          };
          user = lib.mkOption { type = lib.types.str; };
          useCases = lib.mkOption { type = lib.types.listOf (lib.types.enum useCaseNames); };
          system = moduleList;
          home = moduleList;
        };
      }
    );
    default = { };
  };

  config.flake = {
    nixosConfigurations = lib.mapAttrs (_: mkNixos) (hostsOfClass "nixos");
    darwinConfigurations = lib.mapAttrs (_: mkDarwin) (hostsOfClass "darwin");
    homeConfigurations = lib.mapAttrs (_: mkHome) (hostsOfClass "homeManager");
  };
}

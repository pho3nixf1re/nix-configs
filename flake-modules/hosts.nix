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
  ];

  sopsAgeKeyFile = host: "/home/${host.user}/.config/sops/age/keys.txt";

  hostsOfClass = class: lib.filterAttrs (_: host: host.class == class) config.hosts;

  mkNixos =
    host:
    let
      sharedArgs = {
        primaryUser = host.user;
        sopsAgeKeyFile = sopsAgeKeyFile host;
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
      ++ host.system
      ++ [
        sops-nix.nixosModules.sops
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
              imports = host.home;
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
        sopsAgeKeyFile = sopsAgeKeyFile host;
      };
      modules = linuxHomeModules ++ host.home;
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

            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "backup";
              sharedModules = [ sops-nix.homeManagerModules.sops ];
              users.${host.user}.imports = host.home;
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

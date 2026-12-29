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
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-latest,
      home-manager,
      nixpkgs-xr,
      plasma-manager,
      sops-nix,
      nix-darwin,
      nix-homebrew,
      homebrew-core,
      homebrew-cask,
      ...
    }:
    let
      # The application channel.
      mkPkgsLatest =
        system:
        import nixpkgs-latest {
          inherit system;
          config.allowUnfree = true;
        };
      pkgsLatest = mkPkgsLatest "x86_64-linux";
      deckPkgs = pkgsLatest;
      # Hands the application channel to every host's Home Manager so shared
      # modules can reference `pkgsLatest` regardless of the host platform.
      hmLatestArg =
        { pkgs, ... }:
        {
          home-manager.extraSpecialArgs.pkgsLatest = mkPkgsLatest pkgs.stdenv.hostPlatform.system;
        };
      forAllSystems = nixpkgs-latest.lib.genAttrs [
        "aarch64-darwin"
        "x86_64-linux"
        "aarch64-linux"
      ];
      lint = forAllSystems (
        system:
        import ./modules/checks {
          nixpkgs = nixpkgs-latest;
          src = self;
          inherit system;
        }
      );
      primaryUser = "pho3nixf1re";
      primaryUserSopsAgeKeyFile = "/home/${primaryUser}/.config/sops/age/keys.txt";
    in
    {
      nixosConfigurations = {
        pho3nixf1re-nixos = nixpkgs.lib.nixosSystem {
          specialArgs = {
            inherit primaryUser;
            sopsAgeKeyFile = primaryUserSopsAgeKeyFile;
            # Available in any system module for packages that need to be on
            # the latest channel (e.g. a driver not yet in the pinned system
            # channel).
            inherit pkgsLatest;
          };
          modules = [
            (
              { pkgs, ... }:
              {
                home-manager.extraSpecialArgs = {
                  inherit primaryUser pkgsLatest;
                  sopsAgeKeyFile = primaryUserSopsAgeKeyFile;
                  # pkgsSystem gives HM modules access to the slow-pinned system
                  # channel. Use this for packages that must match the running
                  # system (e.g. kdePackages — Konsole/Yakuake must match Plasma).
                  pkgsSystem = pkgs;
                };
              }
            )
            nixpkgs-xr.nixosModules.nixpkgs-xr
            ./hosts/pho3nixf1re-nixos/configuration.nix
            ./modules/system/common.nix
            ./modules/system/store-cleanup.nix
            ./modules/system/vr.nix
            ./modules/system/utils.nix
            ./modules/system/wireless-ap
            ./modules/system/wired-vr-router
            sops-nix.nixosModules.sops
            home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = false;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "backup";
              home-manager.sharedModules = [
                plasma-manager.homeModules.plasma-manager
                sops-nix.homeManagerModules.sops
              ];
              home-manager.users = {
                ${primaryUser} =
                  { ... }:
                  {
                    _module.args.pkgsPath = nixpkgs-latest.outPath;
                    nixpkgs.config.allowUnfree = true;
                    imports = [
                      ./hosts/pho3nixf1re-nixos/home.nix
                      ./profiles/personal.nix
                      ./profiles/desktop-system.nix
                      ./profiles/common.nix
                    ];
                  };
              };
            }
          ];
        };
      };

      homeConfigurations."deck" = home-manager.lib.homeManagerConfiguration {
        pkgs = deckPkgs;
        # The deck runs on the application channel already, but shared modules
        # still expect the argument to be available.
        extraSpecialArgs = {
          pkgsLatest = deckPkgs;
          # The deck has no separate system channel, so Plasma-matching
          # packages come from the same pkgs the deck already runs on.
          pkgsSystem = deckPkgs;
          # Module arguments must be declared even when the module has a
          # default, so mirror the default in profiles/personal.nix.
          sopsAgeKeyFile = "/home/deck/.config/sops/age/keys.txt";
        };
        modules = [
          plasma-manager.homeModules.plasma-manager
          sops-nix.homeManagerModules.sops
          ./hosts/steam-deck/home.nix
          ./profiles/personal.nix
          ./profiles/common.nix
        ];
      };

      darwinConfigurations = {
        pho3nixf1re-macos = nix-darwin.lib.darwinSystem {
          modules = [
            hmLatestArg
            nix-homebrew.darwinModules.nix-homebrew
            ./hosts/pho3nixf1re-macos/configuration.nix
            ./modules/darwin/macos-apps.nix
            ./modules/darwin/personal-apps.nix
            ./modules/darwin/appearance.nix
            ./modules/darwin/clang-23-fixes.nix
            ./modules/darwin/store-cleanup.nix
            ./modules/system/common.nix
            home-manager.darwinModules.home-manager
            {
              nix-homebrew = {
                enable = true;

                # Apple Silicon backwards compatibility: Also install Homebrew
                # under the default Intel prefix for Rosetta 2.
                enableRosetta = true;

                user = "pho3nixf1re";

                # Automatically migrate existing Homebrew installations.
                autoMigrate = true;

                # Declarative tap management
                taps = {
                  "homebrew/homebrew-core" = homebrew-core;
                  "homebrew/homebrew-cask" = homebrew-cask;
                };
              };
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "backup";
              home-manager.sharedModules = [
                sops-nix.homeManagerModules.sops
              ];
              home-manager.users.pho3nixf1re = {
                imports = [
                  ./profiles/common.nix
                  ./profiles/macos.nix
                ];
              };
            }
            # Align homebrew taps config with nix-homebrew
            (
              { config, ... }:
              {
                homebrew.taps = builtins.attrNames config.nix-homebrew.taps;
              }
            )
          ];
        };

        cvent-macos = nix-darwin.lib.darwinSystem {
          modules = [
            hmLatestArg
            nix-homebrew.darwinModules.nix-homebrew
            ./hosts/cvent-macos/configuration.nix
            ./modules/darwin/macos-apps.nix
            ./modules/darwin/appearance.nix
            ./modules/darwin/clang-23-fixes.nix
            ./modules/darwin/store-cleanup.nix
            ./modules/system/common.nix
            home-manager.darwinModules.home-manager
            {
              nix-homebrew = {
                enable = true;

                # Apple Silicon backwards compatibility: Also install Homebrew
                # under the default Intel prefix for Rosetta 2.
                enableRosetta = true;

                user = "mturney";

                # Automatically migrate existing Homebrew installations.
                autoMigrate = true;

                # Declarative tap management
                taps = {
                  "homebrew/homebrew-core" = homebrew-core;
                  "homebrew/homebrew-cask" = homebrew-cask;
                };
              };
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupFileExtension = "backup";
              home-manager.sharedModules = [
                sops-nix.homeManagerModules.sops
              ];
              home-manager.users.mturney = {
                imports = [
                  ./profiles/cvent.nix
                  ./profiles/common.nix
                ];
              };
            }
            # Align homebrew taps config with nix-homebrew
            (
              { config, ... }:
              {
                homebrew.taps = builtins.attrNames config.nix-homebrew.taps;
              }
            )
          ];
        };
      };

      # Run with `nix fmt`
      formatter = forAllSystems (system: lint.${system}.formatter);

      # Run with `nix flake check`
      checks = forAllSystems (system: lint.${system}.checks);

      # Named so CI can cache it
      packages = forAllSystems (system: {
        inherit (lint.${system}) shuck;
      });

      # Run these with `nix run`
      apps = forAllSystems (
        system:
        let
          pkgs = nixpkgs-latest.legacyPackages.${system};
        in
        {
          setup-secrets = {
            type = "app";
            program = nixpkgs-latest.lib.getExe (
              pkgs.writeShellApplication {
                name = "setup-secrets";
                # `op` comes from the machine's own configuration because
                # desktop app integration needs the installed copy.
                runtimeInputs = with pkgs; [
                  age
                  coreutils
                  gnugrep
                  openssh
                  ssh-to-age
                ];
                runtimeEnv.SOPS_CONFIG = ./.sops.yaml;
                text = builtins.readFile ./setup-secrets.sh;
              }
            );
            meta.description = "Fetch the sops key from 1Password and start the services that need it";
          };
        }
      );

      # Run these shells with `nix develop`
      devShells = forAllSystems (
        system:
        {
          lint = lint.${system}.devShell;
          database-tools = import ./modules/shells/database-tools.nix {
            nixpkgs = nixpkgs-latest;
            inherit system;
          };
          bun = import ./modules/shells/bun.nix {
            nixpkgs = nixpkgs-latest;
            inherit system;
          };
        }
        // nixpkgs-latest.lib.optionalAttrs (system == "aarch64-darwin") {
          iterm-automation = import ./modules/shells/iterm-automation.nix {
            nixpkgs = nixpkgs-latest;
            inherit system;
          };
        }
      );
    };
}

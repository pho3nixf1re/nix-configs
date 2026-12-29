{
  flake.modules.homeManager.core =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [
        ../modules/home/base.nix
        ../modules/home/zsh/zsh.nix
        ../modules/home/starship/starship.nix
        ../modules/home/wezterm/wezterm.nix
        ../modules/home/neovim/neovim.nix
        ../modules/home/git/git.nix
        ../modules/home/lazygit/lazygit.nix
        ../modules/home/mise/mise.nix
        ../modules/home/ssh/ssh.nix
      ];
      programs.obsidian.enable = true;

      # NixOS and macOS set this for the whole system, below.
      nix = lib.mkIf config.targets.genericLinux.enable {
        package = pkgs.nix;
        settings.experimental-features = [
          "nix-command"
          "flakes"
        ];
      };
    };

  flake.modules.nixos.core = {
    imports = [
      ../modules/system/common.nix
      ../modules/system/store-cleanup.nix
      ../modules/system/utils.nix
    ];
    nixpkgs.config.allowUnfree = true;
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
  };

  flake.modules.darwin.core = { pkgs, ... }: {
    imports = [
      ../modules/system/common.nix
      ../modules/darwin/store-cleanup.nix
      ../modules/darwin/appearance.nix
      ../modules/darwin/clang-23-fixes.nix
    ];
    nix.settings.experimental-features = [
      "nix-command"
      "flakes"
    ];
    # Auto-upgrade nix package.
    nix.package = pkgs.nix;
    nixpkgs.config.allowUnfree = true;
    # Read `darwin-rebuild changelog` before changing.
    system.stateVersion = 5;
    nixpkgs.hostPlatform = "aarch64-darwin";
    # Touch ID for sudo.
    security.pam.services.sudo_local.touchIdAuth = true;
    # The default is `$HOME/.zshrc` on macOS but I prefer XDG file layout standards.
    environment.variables.ZDOTDIR = "$HOME/.config/zsh";
    homebrew = {
      enable = true;
      onActivation = {
        autoUpdate = false;
        # Don't clean up unmanaged brews.
        cleanup = "none";
      };
      # Other programs expect zsh to be in Homebrew.
      brews = [ "zsh" ];
      casks = [
        # Used by Claude Cowork and other automation tools.
        "google-chrome"
        "firefox"
        "alfred"
        "bartender"
      ];
      masApps = {
        "DaisyDisk" = 411643860;
        "Keka" = 470158793;
        "Keynote" = 361285480;
        "Magnet" = 441258766;
        "Microsoft Remote Desktop" = 1295203466;
        "Numbers" = 361304891;
        "Pages" = 361309726;
        "WiFi Explorer" = 494803304;
      };
    };
  };
}

{
  flake.modules.darwin.personal.homebrew = {
    casks = [ "discord" ];
    masApps."WireGuard" = 1451685025;
  };

  flake.modules.homeManager.personal = { lib, pkgs, ... }: {
    home.packages =
      with pkgs;
      [
        proton-vpn
      ]
      ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
        libreoffice
        # Linux only: on macOS 26 it makes Alfred hang. The Mac uses Element X,
        # installed by hand from the App Store because mas can't install iPad apps:
        # https://github.com/mas-cli/mas/issues/321
        element-desktop
        # FOLLOWUP(pr NixOS/nixpkgs#587988 in nixpkgs-latest): use pkgs.claude-desktop, and remove modules/home/claude-desktop and its update workflow
        (pkgs.callPackage ../modules/home/claude-desktop/package.nix { })
      ];

    # Linux only: Macs ignore this and use the cask above.
    services.flatpak.packages = [ "com.discordapp.Discord" ];

    # 1Password doesn't work well with the Nix version on macOS, so the Macs use
    # Homebrew's.
    programs.firefox.enable = pkgs.stdenv.hostPlatform.isLinux;
    programs.chromium = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      enable = true;
      extensions = [
        { id = "fuoeoabgfenejglbffodgkkbkcdhcgfn"; } # Claude
      ];
    };
  };
}

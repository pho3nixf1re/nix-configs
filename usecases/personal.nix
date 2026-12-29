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
        # This causes Alfred to hang on macOS, so only install on Linux due to a
        # bug in macOS 26 (Tahoe) that causes mds to index the entire app bundle. Or
        # something like that. Either way this specific app causes Alfred to choke.
        element-desktop
      ];

    programs.firefox.enable = true;
    programs.chromium = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
      enable = true;
      extensions = [
        { id = "fuoeoabgfenejglbffodgkkbkcdhcgfn"; } # Claude
      ];
    };
  };
}

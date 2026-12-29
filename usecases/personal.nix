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

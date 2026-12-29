{
  flake.modules.darwin.onepassword.homebrew.casks = [
    "1password"
    "1password-cli"
  ];

  flake.modules.homeManager.onepassword =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [ ../modules/home/1password/1password.nix ];
      home.packages = lib.mkIf config.targets.genericLinux.enable [
        pkgs._1password-gui
        pkgs._1password-cli
      ];
      xdg.configFile."autostart/1password.desktop" = lib.mkIf (config.programs.plasma.enable or false) {
        source = ../modules/home/1password/autostart.desktop;
      };
    };
}

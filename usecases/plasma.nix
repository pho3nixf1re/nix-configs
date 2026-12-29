{
  flake.modules.nixos.plasma = { config, primaryUser, ... }: {
    # Installs the apps that the user's Home Manager config lists.
    services.flatpak = {
      enable = true;
      inherit (config.home-manager.users.${primaryUser}.services.flatpak) packages;
    };
    services.displayManager.sddm = {
      enable = true;
      wayland.enable = true;
    };
    services.desktopManager.plasma6.enable = true;
  };

  flake.modules.homeManager.plasma =
    {
      config,
      lib,
      pkgsSystem,
      ...
    }:
    {
      imports = [
        ../modules/home/display.nix
        ../modules/home/plasma/plasma.nix
      ];
      # On NixOS the system installs the apps instead, above.
      services.flatpak.enable = config.targets.genericLinux.enable;
      # discover writes the session config the system channel's Plasma reads, so
      # it has to come from that same channel.
      home.packages = lib.mkIf (!config.targets.genericLinux.enable) [ pkgsSystem.kdePackages.discover ];
    };
}

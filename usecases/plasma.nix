{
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
      # discover writes the session config the system channel's Plasma reads, so
      # it has to come from that same channel.
      home.packages = lib.mkIf (!config.targets.genericLinux.enable) [ pkgsSystem.kdePackages.discover ];
    };
}

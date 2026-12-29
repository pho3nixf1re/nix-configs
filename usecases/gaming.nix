{
  flake.modules.nixos.gaming = { pkgs, ... }: {
    imports = [ ../modules/system/vr.nix ];

    # Support for the xbox controller USB dongle.
    hardware.xone.enable = true;
    programs.steam = {
      enable = true;
      remotePlay.openFirewall = true;
      localNetworkGameTransfers.openFirewall = true;
      gamescopeSession.enable = true;
      extraPackages = [ pkgs.jdk ];
    };
  };

  # Steam itself comes from NixOS above, or from SteamOS on the deck.
  flake.modules.homeManager.gaming = { pkgs, ... }: {
    home.packages = with pkgs; [
      heroic
      protonup-qt
    ];
  };
}

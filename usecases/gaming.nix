{
  flake.modules.nixos.gaming.imports = [ ../modules/system/vr.nix ];

  # Steam itself comes from the NixOS host file, or from SteamOS on the deck.
  flake.modules.homeManager.gaming = { pkgs, ... }: {
    home.packages = with pkgs; [
      heroic
      protonup-qt
    ];
  };
}

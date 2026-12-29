{
  hosts = {
    pho3nixf1re-nixos = {
      class = "nixos";
      user = "pho3nixf1re";
      useCases = [
        "core"
        "onepassword"
        "dev"
        "personal"
        "homelab"
        "plasma"
        "gaming"
        "books"
      ];
      system = [
        ./hosts/pho3nixf1re-nixos/configuration.nix
        ./modules/system/wireless-ap
        ./modules/system/wired-vr-router
      ];
    };

    deck = {
      class = "homeManager";
      # The default SteamOS user on the Steam Deck. It must be this value.
      user = "deck";
      useCases = [
        "core"
        "onepassword"
        "dev"
        "personal"
        "homelab"
        "plasma"
        "gaming"
      ];
      home = [ ./hosts/steam-deck/home.nix ];
    };

    pho3nixf1re-macos = {
      class = "darwin";
      user = "pho3nixf1re";
      useCases = [
        "core"
        "onepassword"
        "dev"
        "media"
        "personal"
        "homelab"
      ];
    };

    cvent-macos = {
      class = "darwin";
      user = "mturney";
      useCases = [
        "core"
        "onepassword"
        "dev"
        "media"
        "work"
      ];
    };
  };
}

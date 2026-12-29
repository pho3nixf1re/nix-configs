{
  hosts = {
    pho3nixf1re-nixos = {
      class = "nixos";
      user = "pho3nixf1re";
      system = [
        ./hosts/pho3nixf1re-nixos/configuration.nix
        ./modules/system/common.nix
        ./modules/system/store-cleanup.nix
        ./modules/system/vr.nix
        ./modules/system/utils.nix
        ./modules/system/wireless-ap
        ./modules/system/wired-vr-router
      ];
      home = [
        ./hosts/pho3nixf1re-nixos/home.nix
        ./profiles/personal.nix
        ./profiles/desktop-system.nix
        ./profiles/common.nix
      ];
    };

    deck = {
      class = "homeManager";
      user = "deck";
      home = [
        ./hosts/steam-deck/home.nix
        ./profiles/personal.nix
        ./profiles/common.nix
      ];
    };

    pho3nixf1re-macos = {
      class = "darwin";
      user = "pho3nixf1re";
      system = [
        ./hosts/pho3nixf1re-macos/configuration.nix
        ./modules/darwin/macos-apps.nix
        ./modules/darwin/personal-apps.nix
        ./modules/darwin/appearance.nix
        ./modules/darwin/clang-23-fixes.nix
        ./modules/darwin/store-cleanup.nix
        ./modules/system/common.nix
      ];
      home = [
        ./profiles/common.nix
        ./profiles/macos.nix
      ];
    };

    cvent-macos = {
      class = "darwin";
      user = "mturney";
      system = [
        ./hosts/cvent-macos/configuration.nix
        ./modules/darwin/macos-apps.nix
        ./modules/darwin/appearance.nix
        ./modules/darwin/clang-23-fixes.nix
        ./modules/darwin/store-cleanup.nix
        ./modules/system/common.nix
      ];
      home = [
        ./profiles/cvent.nix
        ./profiles/common.nix
      ];
    };
  };
}

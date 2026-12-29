{
  flake.modules.homeManager.work = { lib, pkgs, ... }: {
    imports = [ ../modules/home/cvent/cvent.nix ];
    home.packages = [ pkgs.jetbrains.datagrip ];

    # Offer the Cvent keys before the Private ones.
    xdg.configFile."1Password/ssh/agent.toml".text = lib.mkBefore ''
      [[ssh-keys]]
      vault = "Cvent"
    '';

    programs.awscli.enable = true;

    # Pin the LocalStack container image. The CLI otherwise starts
    # localstack/localstack:latest, which since 2026.3.0 requires an auth token.
    # 4.14.0 is the last image that runs without one; keep this in sync with
    # the pinned CLI formula in taps/homebrew-localstack.
    home.file.".localstack/default.env".text = ''
      IMAGE_NAME=localstack/localstack:4.14.0
    '';
  };

  flake.modules.darwin.work = { config, pkgs, ... }: {
    # Needed for Netskope MITM interception.
    nix.settings.ssl-cert-file = "/Users/${config.system.primaryUser}/.config/ssl/nscacert.pem";

    # Holds localstack pinned at 4.14.0, the last release that runs without a
    # LocalStack account. nix-homebrew taps must be packages, so wrap the in-repo
    # directory.
    nix-homebrew.taps."mturney/homebrew-localstack" =
      pkgs.runCommandLocal "homebrew-localstack" { }
        "cp -r ${../taps/homebrew-localstack} $out";

    # From Homebrew because the nixpkgs package tends to break on version bumps.
    # Fully qualified so it resolves to the pinned tap, not homebrew-core.
    homebrew.brews = [ "mturney/localstack/localstack" ];
  };
}

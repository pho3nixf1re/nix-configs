{
  flake.modules.homeManager.dev =
    {
      pkgs,
      pkgsLatest,
      lib,
      ...
    }:
    {
      imports = [ ../modules/home/containers/containers.nix ];

      programs.claude-code.enable = true;
      programs.vscode.enable = true;

      home.packages =
        with pkgsLatest;
        [
          # Development runtimes.
          nodejs
          python3
          python3.pkgs.pip
          uv

          # Nix development tools.
          nixfmt
          nil

          # Shell development tools.
          shellcheck
          shfmt

          # JavaScript/TypeScript tooling.
          oxfmt
          oxlint

          # General development tools and utilities.
          serve

          github-copilot-cli

          # Package managers to support tool installations.
          # rust
          cargo
        ]
        # On macOS opencode comes from Homebrew, below.
        ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgsLatest.opencode ];
    };

  flake.modules.darwin.dev.homebrew = {
    brews = [
      "circleci"
      "opencode"
    ];
    casks = [
      "iterm2"
      "dash"
      "bruno"
      "switchhosts"
      "dbeaver-community"
      "tableplus"
    ];
    masApps = {
      "Developer" = 640199958;
      "Xcode" = 497799835;
    };
  };
}

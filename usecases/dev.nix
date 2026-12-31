{ inputs, ... }:

{
  flake.modules.homeManager.dev =
    {
      pkgs,
      pkgsLatest,
      lib,
      ...
    }:
    {
      imports = [
        ../modules/home/agent-rules/agent-rules.nix
        ../modules/home/containers/containers.nix
      ];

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
        # On macOS these come from Homebrew, below.
        ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
          opencode
          # FOLLOWUP(pr NixOS/nixpkgs#585502 in nixpkgs-latest): use pkgsLatest.orca-ide and remove modules/home/orca
          ((callPackage ../modules/home/orca/package.nix { }).overrideAttrs {
            preFixup = "gappsWrapperArgs+=(--set-default ORCA_TELEMETRY_DISABLED 1)";
          })
        ];
    };

  flake.modules.darwin.dev = {
    nix-homebrew.taps."stablyai/homebrew-orca" = inputs.homebrew-orca;

    # Reaches apps opened from the Dock or Finder, which don't read shell variables.
    launchd.user.agents.orca-telemetry-off.serviceConfig = {
      ProgramArguments = [
        "/bin/launchctl"
        "setenv"
        "ORCA_TELEMETRY_DISABLED"
        "1"
      ];
      RunAtLoad = true;
    };

    homebrew = {
      brews = [
        "circleci"
        "opencode"
      ];
      casks = [
        "iterm2"
        "dash"
        "bruno"
        "switchhosts"
        # Fully qualified because homebrew-cask has an unrelated "orca".
        "stablyai/orca/orca"
      ];
      masApps = {
        "Developer" = 640199958;
        "Xcode" = 497799835;
      };
    };
  };
}

{ lib, pkgs, ... }:

let
  # Joined here because opencode doesn't expand `@file` references.
  agentsFile = pkgs.writeText "AGENTS.md" (
    lib.concatMapStringsSep "\n" builtins.readFile [
      ./nix.md
      ./context7.md
    ]
  );
in
{
  # The global instructions for every coding agent. Orca needs nothing of its own:
  # the agents it starts read the files below.
  home.file.".agents/AGENTS.md".source = agentsFile;

  # A rule and not ~/.claude/CLAUDE.md, so that it can't take the place of a
  # project's AGENTS.md, which Claude Code skips when it finds a CLAUDE.md.
  programs.claude-code.rules.agents = "@~/.agents/AGENTS.md\n";

  # opencode and Copilot don't follow a reference from their global file to a file
  # outside it, so link the whole file.
  xdg.configFile."opencode/AGENTS.md".source = agentsFile;
  home.file.".copilot/copilot-instructions.md".source = agentsFile;
}

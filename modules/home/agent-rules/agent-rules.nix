{
  config,
  lib,
  pkgs,
  ...
}:

let
  rules = ./nix.md;
in
{
  # Orca needs nothing of its own: the agents it starts read these same files.
  programs.claude-code.rules.nix = rules;

  # opencode and Copilot each read one global instructions file, which other tools
  # such as Context7 also write to. Merge into it instead of linking it.
  home.activation.mergeAgentRules = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    for file in \
      "${config.xdg.configHome}/opencode/AGENTS.md" \
      "${config.home.homeDirectory}/.copilot/copilot-instructions.md"; do
      run ${pkgs.runtimeShell} ${./merge-rules.sh} ${rules} "$file"
    done
  '';
}

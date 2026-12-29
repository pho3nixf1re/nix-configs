{ inputs, lib, ... }:

{
  # Run with `nix run .#setup-secrets`
  perSystem =
    { system, ... }:
    let
      pkgs = inputs.nixpkgs-latest.legacyPackages.${system};
    in
    {
      apps.setup-secrets = {
        type = "app";
        program = lib.getExe (
          pkgs.writeShellApplication {
            name = "setup-secrets";
            # `op` comes from the machine's own configuration because
            # desktop app integration needs the installed copy.
            runtimeInputs = with pkgs; [
              age
              coreutils
              gnugrep
              openssh
              ssh-to-age
            ];
            runtimeEnv.SOPS_CONFIG = ../.sops.yaml;
            text = builtins.readFile ../setup-secrets.sh;
          }
        );
        meta.description = "Fetch the sops key from 1Password and start the services that need it";
      };
    };
}

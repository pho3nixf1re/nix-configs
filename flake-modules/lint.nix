{ inputs, ... }:

{
  perSystem =
    { system, ... }:
    let
      lint = import ../modules/checks {
        nixpkgs = inputs.nixpkgs-latest;
        src = inputs.self;
        inherit system;
      };
    in
    {
      # Run with `nix fmt`
      inherit (lint) formatter;

      # Run with `nix flake check`
      inherit (lint) checks;

      # Named so CI can cache it
      packages = { inherit (lint) shuck; };

      devShells.lint = lint.devShell;
    };
}

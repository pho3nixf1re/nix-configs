{ inputs, lib, ... }:

{
  # Run these shells with `nix develop`
  perSystem =
    { system, ... }:
    let
      mkShells = lib.mapAttrs (
        _: file:
        import file {
          nixpkgs = inputs.nixpkgs-latest;
          inherit system;
        }
      );
    in
    {
      devShells = mkShells (
        {
          database-tools = ../modules/shells/database-tools.nix;
          bun = ../modules/shells/bun.nix;
        }
        // lib.optionalAttrs (system == "aarch64-darwin") {
          iterm-automation = ../modules/shells/iterm-automation.nix;
        }
      );
    };
}

let
  allowPointerMismatch =
    pkg:
    pkg.overrideAttrs (old: {
      env = (old.env or { }) // {
        NIX_CFLAGS_COMPILE = "-Wno-error=incompatible-pointer-types";
      };
    });
in
{
  nixpkgs.overlays = [
    (_final: prev: {
      # FOLLOWUP(pr NixOS/nixpkgs#607718 in nixpkgs-latest): remove the gfxstream override
      gfxstream = allowPointerMismatch prev.gfxstream;
      # FOLLOWUP(cached wezterm for aarch64-darwin in nixpkgs-latest): remove the wezterm override
      wezterm = allowPointerMismatch prev.wezterm;
    })
  ];
}

{ rustPlatform, src }:
rustPlatform.buildRustPackage {
  pname = "shuck";
  version = "0.2.9";
  inherit src;
  cargoLock.lockFile = "${src}/Cargo.lock";
  cargoBuildFlags = [
    "--package"
    "shuck-cli"
  ];
  # Upstream's tests download other projects' scripts.
  doCheck = false;
  meta.mainProgram = "shuck";
}

{ rustPlatform, fetchFromGitHub }:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "shuck";
  version = "0.2.9";
  src = fetchFromGitHub {
    owner = "ewhauser";
    repo = "shuck";
    tag = "v${finalAttrs.version}";
    hash = "sha256-bREqeKtLNRBuESlrhiM7XWDPLSMiGLAMsMJ/kaK7oUM=";
  };
  cargoHash = "sha256-+8OZ/3fKYxH3RAEbXOt//0Ytd5ADy6DnShW00NqeZB0=";
  cargoBuildFlags = [
    "--package"
    "shuck-cli"
  ];
  # Upstream's tests download other projects' scripts.
  doCheck = false;
  meta.mainProgram = "shuck";
})

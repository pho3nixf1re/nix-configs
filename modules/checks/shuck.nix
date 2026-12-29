{ rustPlatform, fetchFromGitHub }:
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "shuck";
  version = "0.2.13";
  src = fetchFromGitHub {
    owner = "ewhauser";
    repo = "shuck";
    tag = "v${finalAttrs.version}";
    hash = "sha256-OZxxcRRFvtfhKyUubjNsSCxa0JCSEzXKau95D+ODm0M=";
  };
  cargoHash = "sha256-HQWOYQ2hnDyLEw9S5ltrd9TD29ZDneQ5vjAOP6q0TvA=";
  cargoBuildFlags = [
    "--package"
    "shuck-cli"
  ];
  # Upstream's tests download other projects' scripts.
  doCheck = false;
  meta.mainProgram = "shuck";
})

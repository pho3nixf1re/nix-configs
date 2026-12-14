{
  # localstack is installed via Homebrew in hosts/cvent-macos/configuration.nix.
  programs.awscli.enable = true;

  # Pin the LocalStack container image. The CLI otherwise starts
  # localstack/localstack:latest, which since 2026.3.0 requires an auth token.
  # 4.14.0 is the last image that runs without one; keep this in sync with
  # the pinned CLI formula in taps/homebrew-localstack.
  home.file.".localstack/default.env".text = ''
    IMAGE_NAME=localstack/localstack:4.14.0
  '';
}

{ pkgs, ... }:

{
  # SteamOS runs KDE Plasma under X11.
  custom.display.server = "x11";

  # Allows apps to appear in menu.
  # Note: triggers a GPU driver warning on SteamOS, but it is harmless.
  targets.genericLinux.enable = true;

  # SteamOS has no sudo rule for mounts, and the deck is often off the LAN.
  services.smb-mounts.backend = "rclone";

  home.packages = [ pkgs.home-manager ];
}

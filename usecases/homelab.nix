{
  # Allows SMB mounts, see `modules/home/feliciterra-fileshares.nix`.
  flake.modules.nixos.homelab = { primaryUser, ... }: {
    security.sudo.extraRules = [
      {
        users = [ primaryUser ];
        commands = [
          {
            command = "/run/wrappers/bin/mount -t cifs //10.0.0.105/feliciterra-storage /home/${primaryUser}/mnt/feliciterra *";
            options = [ "NOPASSWD" ];
          }
          {
            command = "/run/wrappers/bin/umount /home/${primaryUser}/mnt/feliciterra";
            options = [ "NOPASSWD" ];
          }
        ];
      }
    ];
  };

  flake.modules.homeManager.homelab =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      inherit (pkgs.stdenv.hostPlatform) isLinux isDarwin;
    in
    {
      imports = [
        ../modules/home/duplicati/duplicati.nix
        ../modules/home/feliciterra-fileshares.nix
      ];
      services.duplicati = {
        enable = true;
        trayIcon = isDarwin;
      };
      services.smb-mounts = {
        enable = isLinux;
        mounts.feliciterra = {
          share = "//10.0.0.105/feliciterra-storage";
          mountPoint = "mnt/feliciterra";
        };
      };
      sops = lib.mkIf isLinux {
        defaultSopsFile = ../secrets/smb.yaml;
        age.keyFile = "${config.xdg.configHome}/sops/age/keys.txt";
      };

      # Without the key, skip decryption instead of failing the switch.
      systemd.user.services.sops-nix = lib.mkIf (config.sops.secrets != { }) {
        Unit.ConditionPathExists = config.sops.age.keyFile;
      };
    };
}

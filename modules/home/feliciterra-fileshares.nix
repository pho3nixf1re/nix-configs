{
  config,
  lib,
  pkgs,
  ...
}:

with lib;

let
  cfg = config.services.smb-mounts;
in
{
  options.services.smb-mounts = {
    enable = mkEnableOption "SMB network mounts";

    backend = mkOption {
      type = types.enum [
        "cifs"
        "rclone"
      ];
      default = "cifs";
      description = ''
        `cifs` is the kernel mount. It needs a passwordless sudo rule and the
        server to be reachable when the service starts.
        `rclone` mounts as the user without sudo, and keeps working across
        lost connections.
      '';
    };

    mounts = mkOption {
      type = types.attrsOf (
        types.submodule {
          options = {
            share = mkOption {
              type = types.str;
              example = "//nas/media";
            };

            mountPoint = mkOption {
              type = types.str;
              example = "mnt/nas";
            };

            mountOptions = mkOption {
              type = types.listOf types.str;
              default = [
                "file_mode=0644"
                "dir_mode=0755"
                "vers=3.1.1"
              ];
              description = "Options for the `cifs` backend.";
            };
          };
        }
      );
      default = { };
    };
  };

  config = mkIf cfg.enable {

    home.packages = optional (cfg.backend == "cifs") pkgs.cifs-utils;

    # sops env file per mount
    sops.secrets = mapAttrs' (
      name: _:
      nameValuePair "smb/${name}/env" {
        sopsFile = ../../secrets/smb.yaml;
        mode = "0400";
      }
    ) cfg.mounts;

    systemd.user.services = mapAttrs' (
      name: mount:
      let
        envFile = config.sops.secrets."smb/${name}/env".path;
        mountPoint = "${config.home.homeDirectory}/${mount.mountPoint}";

        extraOpts = concatStringsSep "," mount.mountOptions;

        mountCmd =
          "sudo -n mount -t cifs \"${mount.share}\" \"${mountPoint}\" "
          + "-o username=$SMB_USERNAME,password=$SMB_PASSWORD,uid=$(id -u),gid=$(id -g)${
            optionalString (extraOpts != "") ",${extraOpts}"
          }";

        umountCmd = "sudo -n umount \"${mountPoint}\"";

        shareParts = splitString "/" (removePrefix "//" mount.share);

        rcloneMount = pkgs.writeShellScript "smb-rclone-mount-${name}" ''
          export RCLONE_CONFIG=/dev/null
          export RCLONE_SMB_HOST=${escapeShellArg (head shareParts)}
          export RCLONE_SMB_USER="$SMB_USERNAME"
          RCLONE_SMB_PASS="$(printf %s "$SMB_PASSWORD" | ${getExe pkgs.rclone} obscure -)"
          export RCLONE_SMB_PASS
          exec ${getExe pkgs.rclone} mount \
            ${escapeShellArg ":smb:${concatStringsSep "/" (tail shareParts)}"} \
            ${escapeShellArg mountPoint} \
            --vfs-cache-mode writes \
            --contimeout 5s \
            --low-level-retries 1 \
            --dir-cache-time 30s
        '';

        backendService =
          if cfg.backend == "rclone" then
            {
              Type = "notify";
              # rclone needs the distribution's setuid fusermount3.
              Environment = [ "PATH=/run/wrappers/bin:/usr/bin:/bin" ];
              ExecStart = "${rcloneMount}";
              Restart = "on-failure";
              RestartSec = "30s";
            }
          else
            {
              Type = "oneshot";
              RemainAfterExit = true;
              ExecStart = "${pkgs.runtimeShell} -c ${escapeShellArg mountCmd}";
              ExecStop = "${pkgs.runtimeShell} -c ${escapeShellArg umountCmd}";
            };
      in
      nameValuePair "smb-mount-${name}" {

        Unit = {
          Description = "Mount SMB share: ${mount.share}";
          After = [
            "network-online.target"
            "sops-nix.service"
          ];
          Wants = [ "network-online.target" ];
          # Skipped until `nix run .#setup-secrets` has run.
          ConditionPathExists = envFile;
        };

        Service = backendService // {
          EnvironmentFile = envFile;

          ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p ${mountPoint}";

          StandardOutput = "journal";
          StandardError = "journal";
        };

        Install.WantedBy = [ "default.target" ];
      }
    ) cfg.mounts;
  };
}

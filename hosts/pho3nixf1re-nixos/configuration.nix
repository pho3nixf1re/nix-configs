{
  config,
  pkgs,
  primaryUser,
  ...
}:

{
  hardware.enableRedistributableFirmware = true;

  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
  ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.kernelPackages = pkgs.linuxPackages_7_3;

  # Prevents warning when running `nixos-rebuild switch`. See:
  # - https://github.com/NixOS/nix/issues/11728
  # - https://github.com/NixOS/nix/pull/14614
  nix.settings.download-buffer-size = 524288000;
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  boot.supportedFilesystems = [ "ntfs" ];

  # Auto-mount NTFS drives at boot (using labels for stability)
  fileSystems."/run/media/${primaryUser}/Sabrent Rocket 2TB" = {
    device = "/dev/disk/by-label/Sabrent\\x20Rocket\\x202TB";
    fsType = "ntfs3";
    options = [
      "rw"
      "uid=1000"
      "gid=100"
      "dmask=022"
      "fmask=133"
      "force"
      "nofail"
    ];
  };

  fileSystems."/run/media/${primaryUser}/850 Evo" = {
    device = "/dev/disk/by-label/850\\x20Evo";
    fsType = "ntfs3";
    options = [
      "rw"
      "uid=1000"
      "gid=100"
      "dmask=022"
      "fmask=133"
      "force"
      "nofail"
    ];
  };

  fileSystems."/run/media/${primaryUser}/WD 5000" = {
    device = "/dev/disk/by-label/WD\\x205000";
    fsType = "ntfs3";
    options = [
      "rw"
      "uid=1000"
      "gid=100"
      "dmask=022"
      "fmask=133"
      "force"
      "nofail"
    ];
  };

  fileSystems."/run/media/${primaryUser}/OCZ Vertex4" = {
    device = "/dev/disk/by-label/OCZ\\x20Vertex4";
    fsType = "ntfs3";
    options = [
      "rw"
      "uid=1000"
      "gid=100"
      "dmask=022"
      "fmask=133"
      "force"
      "nofail"
    ];
  };

  # Auto-mount other drives at boot.
  fileSystems."/run/media/${primaryUser}/linux-extras" = {
    device = "/dev/disk/by-label/linux-extras";
    fsType = "ext4";
    options = [
      "defaults"
      "nofail"
    ];
  };

  systemd.tmpfiles.rules = [
    "z /run/media/${primaryUser}/linux-extras 0755 ${primaryUser} users -"
  ];

  networking.hostName = "${primaryUser}-nixos";

  # Enable networking
  networking.networkmanager.enable = true;
  # This was generated using `sudo su -c "cd /etc/NetworkManager/system-connections && nix --extra-experimental-features 'nix-command flakes' run github:Janik-Haag/nm2nix | nix --extra-experimental-features 'nix-command flakes' run nixpkgs#nixfmt-rfc-style"`
  networking.networkmanager.ensureProfiles.profiles = {
    "Wired connection 1" = {
      connection = {
        autoconnect-priority = "10";
        id = "Wired connection 1";
        type = "ethernet";
        uuid = "6e0e0c70-085e-3e24-9a60-c5ae7e6e9d46";
        interface-name = "enp39s0";
      };
      ethernet = { };
      ipv4 = {
        method = "auto";
      };
      ipv6 = {
        addr-gen-mode = "stable-privacy";
        method = "auto";
      };
      proxy = { };
    };
  };

  # Open ports
  networking.firewall.allowedTCPPorts = [
    # krdp for remote desktop connections.
    3389
    # Synergy kvm sharing over the network.
    24802
    # kde connect (phone app) port.
    1716
  ];

  # mDNS daemon.
  services.avahi = {
    enable = true;
    # Enables .local TLD resolution.
    nssmdns4 = true;
  };

  # Set your time zone.
  time.timeZone = "America/Chicago";

  # Select internationalization properties.
  # Select internationalization properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  # Enable the KDE Plasma Desktop Environment with wayland.
  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
  };
  services.desktopManager.plasma6.enable = true;

  # Configure keymap for login screen.
  services.xserver.xkb = {
    layout = "us,us";
    variant = "dvorak,";
    options = "caps:swapescape,grp:alt_shift_toggle";
  };

  # Configure console keymap, separate from desktop environment.
  console.keyMap = "dvorak";

  services.printing.enable = true;

  # Fixes error "Failed to start Refresh fwupd metadata and update motd." when rebuilding.
  services.fwupd.enable = true;

  # Used to remap mouse buttons and other things.
  services.input-remapper.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;

  security.sudo = {
    enable = true;
    extraConfig = ''



      Defaults timestamp_timeout=60
    '';
    extraRules = [
      {
        users = [ primaryUser ];
        commands = [
          # Allows SMB mounts, see `modules/home/feliciterra-fileshares.nix`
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

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  users.users.${primaryUser} = {
    isNormalUser = true;
    description = "Matthew Turney";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    packages = with pkgs.kdePackages; [
      kate
      kfind
      #  thunderbird
    ];
    shell = pkgs.zsh;
  };

  services.flatpak.enable = true;
  environment.etc = {
    "flatpak/remotes.d/flathub.flatpakrepo".source = pkgs.fetchurl {
      url = "https://dl.flathub.org/repo/flathub.flatpakrepo";
      # Let this run once and you will get the hash as an error.
      hash = "sha256-M3HdJQ5h2eFjNjAHP+/aFTzUQm9y9K+gwzc64uj+oDo=";
    };
  };

  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    # Flakes clones its dependencies through the git command, so git must be installed first.
    git

    # Allows global menu to function in KDE Plasma for some apps (eg. VS Code).
    libdbusmenu

    # Development tools for building software (needed by mise)
    gcc
    gnumake
    pkg-config
    openssl
    zlib
    readline
    sqlite
    libffi
    bzip2
    ncurses
    xz
    tk
  ];

  programs.zsh.enable = true;

  programs._1password.enable = true;
  programs._1password-gui = {
    enable = true;
    # Certain features, including CLI integration and system authentication
    # support, require enabling PolKit integration on some desktop environments
    # (e.g. Plasma).
    polkitPolicyOwners = [ primaryUser ];
  };

  hardware.bluetooth.enable = true;

  # Support for the xbox controller USB dongle.
  hardware.xone.enable = true;
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    localNetworkGameTransfers.openFirewall = true;
    gamescopeSession.enable = true;
    extraPackages = with pkgs; [
      jdk
    ];
  };

  programs.java.enable = true;

  # Enable nix-ld to run unpatched binaries on NixOS (needed for mise and other tools)
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      # Common libraries that pre-built binaries need
      glibc
      libgcc

      # Python build dependencies
      bzip2
      libffi
      readline
      sqlite
      xz
      ncurses

      # Default libraries included.
      zlib
      zstd
      stdenv.cc.cc
      curl
      openssl
      attr
      libssh
      bzip2
      libxml2
      acl
      libsodium
      util-linux
      xz
      systemd
    ];
  };

  services = {
    envfs = {
      enable = true;
    };
  };

  sops.age.keyFile = config.home-manager.users.${primaryUser}.sops.age.keyFile;

  # Enable custom wireless AP for VR streaming over dedicated connection.
  local.wirelessAp = {
    enable = false;
    wlanInterface = "wlp42s0f3u1";
    wanInterface = "enp39s0";
    ssid = "VR-Streaming";
    channel = 149;
  };

  # USB-attached wired router path for VR streaming experiments.
  local.wiredVrRouter = {
    enable = true;
    lanInterface = "enp49s0f3u1c2";
    wanInterface = "enp39s0";
    lanConnectionName = "PrismmXR";
    routerProvidesDhcp = true;
  };

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It's perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.11"; # Did you read the comment?
}

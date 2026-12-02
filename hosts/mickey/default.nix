# mickey: low-end kiosk-style desktop (Plasma X11) for mike, administered
# remotely via RustDesk and SSH over tailscale.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: {
  imports = [
    ../../common/nixos/base.nix
    ../../common/nixos/impermanence.nix
    ../../common/nixos/desktop.nix
    ../../common/nixos/remote-admin.nix
    ../../common/nixos/rustdesk.nix
    ./hardware.nix
    ./disko.nix
  ];

  networking.hostName = "mickey";
  system.stateVersion = "26.05";
  sops.defaultSopsFile = ./secrets.yaml;

  # ---------------------------------------------------------------------------
  # Users
  # ---------------------------------------------------------------------------

  users.users = {
    mike = {
      isNormalUser = true;
      uid = 1001;
      extraGroups = ["networkmanager" "video" "audio" "input"];
      hashedPasswordFile = config.sops.secrets."mike-password".path;
    };

    purps = {
      isNormalUser = true;
      uid = 1000;
      extraGroups = ["wheel" "networkmanager" "video" "audio" "input" "tailscale"];
      shell = pkgs.fish;
      hashedPassword = "!";
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIC6oz9GSx/BDWu4m6gfaBh8QJUsoc3I86kYWX0W151UD purps@navi"
      ];
    };
  };

  home-manager.users = {
    mike = ./users/mike;
    purps = ../../users/purps.nix;
  };

  sops.secrets = let
    ownedBy = owner: group: {
      inherit owner group;
      mode = "0600";
    };
  in {
    "mike-password".neededForUsers = true;
    "github-ssh-key" = ownedBy "purps" "users";
    "rustdesk-server" = ownedBy "purps" "users";
    "rustdesk-key" = ownedBy "root" "root";
    "rustdesk-password" = ownedBy "root" "root";
  };

  # ---------------------------------------------------------------------------
  # Desktop: Plasma 6.7 on X11
  # ---------------------------------------------------------------------------

  # WORKAROUND: Plasma 6.8 dropped X11; KDE stack held at 6.7, see WORKAROUNDS.md
  # Only kdePackages (Plasma, Frameworks, their Qt, SDDM) comes from the pinned
  # nixpkgs; kernel, Mesa, Xorg, Firefox, RustDesk etc. stay on the shared one.
  nixpkgs.overlays = [
    (final: prev: {
      inherit (inputs.nixpkgs-plasma-x11.legacyPackages.${prev.stdenv.hostPlatform.system}) kdePackages;
    })
  ];
  # The current plasma6 module no longer installs kwin-x11 (the plasmax11
  # session needs it); the pinned plasma-workspace still ships the session.
  environment.systemPackages = [pkgs.kdePackages.kwin-x11];

  services = {
    xserver = {
      enable = true;
      displayManager.setupCommands = ''
        # Force the login screen to 1080p so scaling is perfect and RustDesk doesn't choke on 4K
        CONNECTED_DISP=$(${pkgs.xrandr}/bin/xrandr | ${pkgs.gnugrep}/bin/grep " connected" | ${pkgs.coreutils}/bin/head -n 1 | ${pkgs.gawk}/bin/awk '{ print $1 }')
        if [ -n "$CONNECTED_DISP" ]; then
          ${pkgs.xrandr}/bin/xrandr --output "$CONNECTED_DISP" --mode 1920x1080 || true
        fi
        # Grant root access to the display so the RustDesk system service can attach
        ${pkgs.xhost}/bin/xhost +SI:localuser:root
      '';
    };

    displayManager.sddm = {
      enable = true;
      wayland.enable = false;
      settings.Users.HideUsers = "purps";
    };

    desktopManager.plasma6.enable = true;
    displayManager.defaultSession = "plasmax11";
  };

  # ---------------------------------------------------------------------------
  # Hardware and network
  # ---------------------------------------------------------------------------

  # Hardware video decode on the N150 iGPU (intel-media-driver = iHD VAAPI).
  # Offloads browser video decode from the 4 E-cores to the GPU.
  hardware.graphics = {
    enable = true;
    extraPackages = [pkgs.intel-media-driver];
  };

  # SSH and ActivityWatch reachable over tailscale only.
  networking.firewall.interfaces."tailscale0".allowedTCPPorts = [22 5600];

  systemd.timers.fwupd-refresh.enable = false;

  # ---------------------------------------------------------------------------
  # Persistence (on top of common/nixos/impermanence.nix)
  # ---------------------------------------------------------------------------

  environment.persistence."/persist" = {
    directories = [
      "/var/lib/systemd/coredump"
      "/var/lib/NetworkManager"
      "/var/lib/bluetooth"
      "/etc/NetworkManager/system-connections"
      "/etc/rustdesk"
      "/root/.config/rustdesk"
      "/root/.local/share/rustdesk"
    ];

    files = [
      "/etc/ssh/ssh_host_ed25519_key"
      "/etc/ssh/ssh_host_ed25519_key.pub"
      "/etc/ssh/ssh_host_rsa_key"
      "/etc/ssh/ssh_host_rsa_key.pub"
    ];

    users = {
      mike = {
        directories = [
          "Downloads"
          "Documents"
          "Desktop"
          ".config"
          ".local/share/kwalletd"
          ".local/share/kactivitymanagerd"
          ".local/share/kscreen"
          ".local/share/activitywatch"
        ];
      };

      purps = {
        directories = [".ssh"];
        files = [".local/share/fish/fish_history"];
      };
    };
  };
}

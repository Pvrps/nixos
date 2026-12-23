# navi: purps's gaming and development PC (niri on Wayland).
{
  config,
  lib,
  pkgs,
  ...
}: {
  imports = [
    ../../common/nixos/base.nix
    ../../common/nixos/impermanence.nix
    ../../common/nixos/btrfs-rollback.nix
    ../../common/nixos/desktop.nix
    ../../common/nixos/gaming.nix
    ../../common/nixos/nvidia.nix
    ../../common/nixos/beszel-agent.nix
    ./hardware.nix
    ./disko.nix
    ./session.nix
  ];

  networking.hostName = "navi";
  system.stateVersion = "26.05";
  sops.defaultSopsFile = ./secrets.yaml;

  # ---------------------------------------------------------------------------
  # Users
  # ---------------------------------------------------------------------------

  users.users.purps = {
    isNormalUser = true;
    uid = 1000;
    # gamemode: required by the polkit rule shipped in the gamemode package
    # (share/polkit-1/rules.d/gamemode.rules) which only grants the
    # governor/gpu/cpu/procsys helpers to members of this group. Without it
    # gamemoded's pkexec calls fail with "Not authorized" and every game
    # silently loses the CPU governor and split-lock optimisations.
    extraGroups = ["wheel" "networkmanager" "video" "audio" "input" "hardware-control" "tailscale" "gamemode"];
    shell = pkgs.fish;
    hashedPasswordFile = config.sops.secrets."purps-password".path;
  };

  home-manager.users.purps.imports = [
    ../../users/purps.nix
    ./users/purps
  ];

  sops.secrets =
    {"purps-password".neededForUsers = true;}
    // lib.genAttrs [
      "ciela-purps-key"
      "windwaker-purps-key"
      "mickey-purps-key"
      "github-ssh-key"
      "github-token"
      "context7-api-key"
      "rustdesk-server"
      "rustdesk-key"
    ] (_: {
      owner = "purps";
      group = "users";
      mode = "0600";
    });

  # ---------------------------------------------------------------------------
  # Hardware
  # ---------------------------------------------------------------------------

  # Bluetooth GUI tools (the tray applet is started by niri).
  environment.systemPackages = with pkgs; [
    gnome-bluetooth
    blueman
  ];

  # WORKAROUND: 620.85.02 stalls the GPU queue under vkd3d-proton, see WORKAROUNDS.md
  hardware.nvidia.branch = "legacy_580";

  # NZXT Kraken: liquidctl's uaccess tag requires logind ACL at plug-in time,
  # which doesn't fire for always-connected devices. Grant access to the
  # hardware-control group rather than every normal user.
  services.udev.packages = [pkgs.liquidctl];
  services.udev.extraRules = ''
    SUBSYSTEMS=="usb", ATTRS{idVendor}=="1e71", ATTRS{idProduct}=="300c", GROUP="hardware-control", MODE="0660"
  '';

  # ---------------------------------------------------------------------------
  # Network
  # ---------------------------------------------------------------------------

  # roc-toolkit mic stream from ciela (inori): receiver ports for the RTP
  # source/repair/control endpoints, scoped to the tailscale interface only.
  networking.firewall.interfaces."tailscale0".allowedUDPPorts = [10001 10002 10003];

  # windwaker's data disk over SSHFS, mounted on first access. The mount runs
  # as root, so the host key is pinned here instead of trusted on first use.
  fileSystems."/mnt/windwaker" = {
    device = "purps@10.0.10.16:/mnt/";
    fsType = "sshfs";
    options = [
      "noauto"
      "x-systemd.automount"
      "x-systemd.mount-timeout=15"
      "_netdev"
      "allow_other"
      "reconnect"
      "ServerAliveInterval=15"
      "ServerAliveCountMax=3"
      "IdentityFile=${config.sops.secrets."windwaker-purps-key".path}"
      "StrictHostKeyChecking=yes"
      "UserKnownHostsFile=${pkgs.writeText "windwaker-known_hosts" "10.0.10.16 ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFzhmSCILV7cN4qukQz50I2YpEsPiT6DfsJiPdLf9pUr\n"}"
    ];
  };

  # ---------------------------------------------------------------------------
  # Persistence (on top of common/nixos/impermanence.nix)
  # / and /home are btrfs subvolumes wiped on boot, declared in disko.nix.
  # purps's own persisted paths are in his Home Manager config.
  # ---------------------------------------------------------------------------

  environment.persistence."/persist".directories = [
    "/var/lib/systemd/coredump"
    "/var/lib/NetworkManager"
    "/var/lib/greetd"
    "/var/lib/bluetooth"
    "/etc/NetworkManager/system-connections"
  ];
}

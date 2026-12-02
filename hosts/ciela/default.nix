# ciela: inori's gaming PC (Plasma 6 on Wayland). purps administers it over
# SSH and RustDesk.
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
    ../../common/nixos/remote-admin.nix
    ../../common/nixos/rustdesk.nix
    ./hardware.nix
    ./disko.nix
    ./session.nix
  ];

  networking.hostName = "ciela";
  system.stateVersion = "26.05";
  sops.defaultSopsFile = ./secrets.yaml;

  # ---------------------------------------------------------------------------
  # Users
  # ---------------------------------------------------------------------------

  users.users = {
    inori = {
      isNormalUser = true;
      uid = 1000;
      extraGroups = ["networkmanager" "video" "audio" "input" "hardware-control" "tailscale"];
      shell = pkgs.fish;
      hashedPasswordFile = config.sops.secrets."inori-password".path;
    };

    purps = {
      isNormalUser = true;
      uid = 1001;
      extraGroups = ["wheel"];
      shell = pkgs.fish;
      hashedPassword = "!";
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAXv49nmdpRIsAIHxrcDcvhDzxPGxKHzqjnKYg6Kn109 purps@navi"
      ];
    };
  };

  home-manager.users = {
    inori = ./users/inori;
    purps = ../../users/purps.nix; # admin baseline only
  };

  sops.secrets = let
    ownedBy = owner: {
      inherit owner;
      group = "users";
      mode = "0600";
    };
  in {
    "inori-password".neededForUsers = true;
    "github-ssh-key" = ownedBy "purps";
    # Read by the RustDesk daemon (root) and by inori's client.
    "rustdesk-server" = ownedBy "inori";
    "rustdesk-key" = ownedBy "inori";
    "rustdesk-password" = ownedBy "inori";
  };

  # ---------------------------------------------------------------------------
  # Network
  # ---------------------------------------------------------------------------

  # SSH reachable only on the physical LAN interface, not on all interfaces.
  networking.firewall.interfaces."enp9s0".allowedTCPPorts = [22];

  # ---------------------------------------------------------------------------
  # Persistence (on top of common/nixos/impermanence.nix)
  # / and /home are btrfs subvolumes wiped on boot, declared in disko.nix.
  # ---------------------------------------------------------------------------

  environment.persistence."/persist" = {
    directories = [
      # Intentionally NOT persisting /var/lib/systemd/coredump: stale dumps
      # accumulate and DrKonqi replays them as crash popups on every login.
      "/var/lib/NetworkManager"
      "/var/lib/sddm"
      "/var/lib/bluetooth"
      "/etc/NetworkManager/system-connections"
    ];

    files = [
      "/etc/ssh/ssh_host_ed25519_key"
      "/etc/ssh/ssh_host_ed25519_key.pub"
      "/etc/ssh/ssh_host_rsa_key"
      "/etc/ssh/ssh_host_rsa_key.pub"
    ];

    users.purps = {
      directories = [".ssh"];
      files = [".local/share/fish/fish_history"];
    };
  };
}

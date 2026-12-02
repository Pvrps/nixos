# windwaker: low-end homelab server. Everything it serves runs as a podman
# container (see containers/).
{
  config,
  lib,
  pkgs,
  ...
}: {
  imports = [
    ../../common/nixos/base.nix
    ../../common/nixos/impermanence.nix
    ../../common/nixos/remote-admin.nix
    ./hardware.nix
    ./disko.nix
    ./containers
  ];

  networking.hostName = "windwaker";
  system.stateVersion = "26.05";
  sops.defaultSopsFile = ./secrets.yaml;

  # ---------------------------------------------------------------------------
  # Users
  # ---------------------------------------------------------------------------

  users.users = {
    purps = {
      isNormalUser = true;
      uid = 1000;
      # wheel: sudo for anything requiring root
      extraGroups = ["wheel" "video" "audio" "input"];
      shell = pkgs.fish;
      hashedPassword = "!"; # SSH-key-only login
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIKXahrPYpFxiNEPA+IFJYRnn6DwABTtHy0H26HkoWbEw purps@navi"
      ];
    };

    podman-admin = {
      isNormalUser = true;
      uid = 1001;
      extraGroups = ["podman"];
      shell = pkgs.bash;
      hashedPasswordFile = config.sops.secrets."podman-admin-password".path;
    };
  };

  home-manager.users.purps = ../../users/purps.nix;

  sops.secrets = {
    "podman-admin-password".neededForUsers = true;
    "github-ssh-key" = {
      owner = "purps";
      group = "users";
      mode = "0600";
    };
  };

  # ---------------------------------------------------------------------------
  # Network
  # ---------------------------------------------------------------------------

  # systemd-networkd for the static address and the VLAN sub-interface.
  networking.useNetworkd = true;

  systemd.network = {
    enable = true;

    netdevs = {
      # VLAN 120 — DMZ (tagged on the wire)
      "10-vlan120" = {
        netdevConfig = {
          Name = "eno1.120";
          Kind = "vlan";
        };
        vlanConfig.Id = 120;
      };
    };

    networks = {
      # Physical NIC: carries untagged VLAN 10 traffic directly + spawns VLAN 120
      "10-eno1" = {
        matchConfig.Name = "eno1";
        networkConfig = {
          Address = "10.0.10.16/24";
          Gateway = "10.0.10.1";
          DNS = ["10.0.10.1"];
          VLAN = ["eno1.120"];
          LinkLocalAddressing = "no";
        };
      };

      # VLAN 120 — DMZ: brought up with no address. It is only the parent of
      # the dmz_bridge macvlan (containers/network.nix); the host itself has no
      # business in the DMZ. An address here also breaks the DMZ containers'
      # DNS: Pi-hole's replies would leave by this interface rather than back
      # through the router, and a macvlan parent cannot reach its children.
      "20-vlan120" = {
        matchConfig.Name = "eno1.120";
        linkConfig.RequiredForOnline = "no";
        networkConfig = {
          LinkLocalAddressing = "no";
        };
      };
    };
  };

  networking.firewall = {
    enable = true;
    # Podman manages its own rules for published container ports, so those
    # bypass this firewall. podmanN are the bridge interfaces of the quadlet
    # networks (lan_bridge, immich_internal).
    trustedInterfaces = ["podman0" "podman1" "podman2" "tailscale0"];
    # SSH and Cockpit on the LAN interface (native VLAN 10) only.
    interfaces."eno1".allowedTCPPorts = [
      22
      9090
    ];
  };

  # ---------------------------------------------------------------------------
  # Podman and Cockpit
  # ---------------------------------------------------------------------------

  # quadlet-nix enables virtualisation.podman automatically; these options
  # layer on top for the docker socket and auto-pruning.
  virtualisation.podman = {
    dockerSocket.enable = true; # keeps homepage's /var/run/docker.sock mount working
    autoPrune.enable = true;
  };

  # Auto-update containers: the podman-auto-update timer pulls newer images for
  # every container labelled io.containers.autoupdate=registry (mkContainer sets
  # this by default) and restarts the unit, rolling back on failure. Images
  # pinned by an exact version tag are left alone and must still be bumped
  # manually in their container file. Digest-pinned images (e.g. immich's
  # valkey) must set `autoUpdate = null`: a tag+digest reference makes the
  # whole podman-auto-update run fail.
  virtualisation.quadlet.autoUpdate = {
    enable = true;
    calendar = "*-*-* 04:00:00";
  };

  # Cockpit web UI with the Podman plugin.
  # NPM proxies to https://10.0.10.16:9090 (Cockpit keeps its own TLS).
  # In NPM: scheme=https, host=10.0.10.16, port=9090, websockets on.
  services.cockpit = {
    enable = true;
    port = 9090;
    openFirewall = false; # exposed only on the LAN interface above
    plugins = [pkgs.cockpit-podman];
    settings = {
      WebService.Origins = lib.mkForce "https://podman.windwaker.ca wss://podman.windwaker.ca";
      WebService.ProtocolHeader = "X-Forwarded-Proto";
      Session.Environment = "CONTAINER_HOST=unix:///run/podman/podman.sock";
    };
  };

  # Allow podman-admin to run cockpit-bridge --privileged as root without a password.
  # This is the minimum needed for Cockpit to show system services and containers.
  # The command path is pinned to the exact cockpit store path to prevent privilege escalation.
  security.sudo.extraRules = [
    {
      users = ["podman-admin"];
      commands = [
        {
          command = "${pkgs.cockpit}/bin/cockpit-bridge --privileged";
          options = ["NOPASSWD"];
        }
      ];
    }
  ];

  # ---------------------------------------------------------------------------
  # Monitoring
  # ---------------------------------------------------------------------------

  # Beszel agent. The hub runs on this host too (containers/beszel-hub.nix),
  # so no hub URL or token is needed.
  services.beszel.agent = {
    enable = true;
    openFirewall = false;
    extraPath = [pkgs.intel-gpu-tools];
    environment = {
      # Public key of the hub. Not secret.
      KEY = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIEQAj+3OR1B8cBF0GrVs1jmTuy5snr6zoRaK67v+j42D";
      INTEL_GPU_DEVICE = "drm:/dev/dri/card0";
      EXTRA_FILESYSTEMS = "sda,sdb";
    };
  };

  # GPU monitoring: intel_gpu_top needs CAP_PERFMON and access to /dev/dri.
  systemd.services.beszel-agent.serviceConfig = {
    AmbientCapabilities = "CAP_PERFMON";
    PrivateDevices = lib.mkForce false;
    PrivateUsers = lib.mkForce false;
    ProtectKernelModules = lib.mkForce false;
    SystemCallFilter = lib.mkForce [];
  };

  # ---------------------------------------------------------------------------
  # Persistence (on top of common/nixos/impermanence.nix)
  # ---------------------------------------------------------------------------

  environment.persistence."/persist" = {
    directories = [
      "/var/lib/systemd/coredump"
      # Podman state and layer cache (grows over time; lives on sda btrfs)
      "/var/lib/containers"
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

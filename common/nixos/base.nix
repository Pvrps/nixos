# Every host: boot loader, kernel, Nix settings, locale, account policy,
# sops, tailscale and the Home Manager wiring.
{
  inputs,
  self,
  lib,
  pkgs,
  ...
}: {
  boot = {
    # Track mainline rather than the LTS the nixpkgs default pins, on every
    # host. nvidia-open and v4l2loopback are both prebuilt against it on
    # cache.nixos.org, so this costs nothing at build time.
    kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;
    loader = {
      systemd-boot = {
        enable = true;
        configurationLimit = 3;
      };
      efi.canTouchEfiVariables = true;
    };
    blacklistedKernelModules = [
      "dccp"
      "sctp"
      "rds"
      "tipc"
      "ax25"
      "netrom"
      "x25"
      "rose"
      "decnet"
      "econet"
      "af_802154"
      "ipx"
      "appletalk"
      "firewire-core"
      "firewire-ohci"
    ];
    kernel.sysctl = {
      # kptr_restrict is omitted: nixpkgs already defaults it to 1.
      "kernel.yama.ptrace_scope" = 1;
      "kernel.unprivileged_bpf_disabled" = 1;
      # 1 = harden unprivileged JIT only. 2 hardens root's BPF too, which taxes
      # sched_ext schedulers for no gain here, since unprivileged BPF is
      # already disabled.
      "net.core.bpf_jit_harden" = 1;
    };
  };

  services.resolved.enable = true;
  services.tailscale.enable = true;

  time.timeZone = "America/New_York";
  i18n.defaultLocale = "en_US.UTF-8";

  nixpkgs.config.allowUnfree = true;

  nix = {
    package = pkgs.lix;
    settings = {
      experimental-features = ["nix-command" "flakes"];
      substituters = [
        "https://nix-community.cachix.org"
        "https://mic92.cachix.org"
        "https://cache.numtide.com"
        "https://devenv.cachix.org"
        "https://noctalia.cachix.org"
      ];
      trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "mic92.cachix.org-1:vL3/V4C9t6xBFZ8c4hA29EfGaKjXcruzjxj815V/V24="
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        "devenv.cachix.org-1:w1cLUi8dv3hnoSPGAuibQv+f9TZLr6cv/Hm9XgU50cw="
        "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      ];
      trusted-users = ["root" "@wheel"];
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };
    optimise.automatic = true;
  };

  # Allow prebuilt dynamically-linked binaries (e.g. JREs bundled in VSCode
  # marketplace extensions) to run on NixOS by providing the dynamic linker
  # stub at /lib64/ld-linux-x86-64.so.2.
  programs.nix-ld.enable = true;

  programs.nh.enable = true;
  programs.fish.enable = true;

  users.mutableUsers = false;
  users.users.root.hashedPassword = lib.mkDefault "!";

  sops.age.keyFile = lib.mkDefault "/persist/system/sops/age/keys.txt";

  home-manager = {
    # Reuse the system nixpkgs instance instead of evaluating a private one
    # per user (inherits allowUnfree from above). Home Manager modules must
    # not set nixpkgs.* as a result; see common/home/theme.nix.
    useGlobalPkgs = true;
    useUserPackages = true;
    backupFileExtension = "backup";
    extraSpecialArgs = {inherit inputs self;};
    sharedModules = [
      ../home/base.nix
      inputs.nix-index-database.homeModules.nix-index
    ];
  };
}

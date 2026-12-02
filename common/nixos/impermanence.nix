# Every host: btrfs /persist with an ephemeral / (tmpfs, or a btrfs subvolume
# wiped on boot, see btrfs-rollback.nix). Hosts add their own paths on top.
{inputs, ...}: {
  imports = [inputs.impermanence.nixosModules.impermanence];

  environment.persistence."/persist" = {
    hideMounts = true;

    directories = [
      "/var/log"
      "/var/lib/nixos"
      "/var/lib/tailscale"
    ];

    files = [
      "/etc/machine-id"
    ];
  };

  programs.fuse.userAllowOther = true;
}

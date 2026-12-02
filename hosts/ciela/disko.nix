import ../../common/nixos/disko-btrfs.nix {
  device = "/dev/nvme0n1";
  rootSize = "1500G";
  # Disk-backed ephemeral / and /home (wiped by common/nixos/btrfs-rollback.nix).
  ephemeral = "btrfs";
}

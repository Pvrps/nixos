# windwaker's containers (podman quadlets). One file per service or stack.
# A commented-out import is a parked container: its file stays intact and can
# be turned back on by uncommenting the line.
{inputs, ...}: {
  imports = [
    inputs.quadlet-nix.nixosModules.quadlet
    ./network.nix
    ./rustdesk.nix
    ./homepage.nix
    ./immich.nix
    ./audiobookshelf.nix
    ./cwa.nix
    ./suwayomi.nix
    ./asf.nix
    ./twitchpointminer.nix
    ./beszel-hub.nix
    ./qbittorrent.nix
    ./purps-ca.nix
    #./dragonwilds.nix
    #./skyrim-together.nix
  ];
}

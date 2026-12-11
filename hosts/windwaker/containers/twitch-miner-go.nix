# twitch-miner-go: channel points, drops, badges and raids for every Twitch
# account in one container. Each account is configs/<twitch_username>.yaml on
# the data disk (not managed by Nix); the miner hot-reloads edits within ~5s.
# First start of a new account prints a device code in the journal to enter at
# twitch.tv/activate; the resulting cookie is kept in data/.
{lib, ...}: let
  inherit (import ./lib.nix lib) mkContainer dockerVolumeDir;
  dir = "${dockerVolumeDir}/twitch-miner-go";
in {
  # podman refuses to start a container whose bind-mount source is missing.
  systemd.tmpfiles.rules = [
    "d ${dir}/configs 0755 root root -"
    "d ${dir}/data    0755 root root -"
  ];

  virtualisation.quadlet.containers.twitch-miner-go = mkContainer {
    containerConfig = {
      image = "ghcr.io/guliveer/twitch-miner-go:latest";
      publishPorts = ["55000:8080"]; # analytics dashboard
      environments = {
        DATA_DIR = "/data";
        # Anonymous usage heartbeats are on by default upstream.
        TELEMETRY_AGREE = "false";
        # journald already timestamps lines, and the banner is an animation.
        LOG_NO_TIME = "true";
        NO_BANNER = "true";
      };
      volumes = [
        "${dir}/configs:/configs:ro"
        "${dir}/data:/data"
      ];
    };
  };
}

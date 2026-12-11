# twitch-miner-go: channel points, drops, badges and raids for every Twitch
# account in one container. Each account is configs/<twitch_username>.yaml on
# the data disk (not managed by Nix); the miner hot-reloads edits within ~5s.
# First start of a new account prints a device code in the journal to enter at
# twitch.tv/activate; the resulting cookie is kept in data/, encrypted with
# COOKIE_ENCRYPTION_KEY from the sops env file so a copy of the data disk or
# its backups does not carry usable Twitch tokens.
{
  config,
  lib,
  ...
}: let
  inherit (import ./lib.nix lib) mkContainer dockerVolumeDir;
  dir = "${dockerVolumeDir}/twitch-miner-go";
in {
  sops.secrets."twitch-miner-go-env".sopsFile = ./secrets.yaml;

  # podman refuses to start a container whose bind-mount source is missing.
  # Owned like the rest of /mnt/docker: tmpfiles rejects a root-owned directory
  # under a purps-owned one as an unsafe path transition. The container runs
  # as root, so it can still write here. data/ holds the Twitch login tokens.
  systemd.tmpfiles.rules = [
    "d ${dir}         0755 purps users -"
    "d ${dir}/configs 0755 purps users -"
    "d ${dir}/data    0700 purps users -"
  ];

  virtualisation.quadlet.containers.twitch-miner-go = mkContainer {
    containerConfig = {
      image = "ghcr.io/guliveer/twitch-miner-go:latest";
      publishPorts = ["55000:8080"]; # analytics dashboard
      environmentFiles = [config.sops.secrets."twitch-miner-go-env".path];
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

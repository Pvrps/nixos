# Helpers for the container files in this directory.
#   let inherit (import ./lib.nix lib) mkContainer dockerVolumeDir; in ...
lib: rec {
  # Bind-mount root for container data (the USB SSD, see ../hardware.nix).
  dockerVolumeDir = "/mnt/docker";

  # A quadlet container with this host's unit boilerplate baked in: autostart,
  # Restart=always, RequiresMountsFor the volume root, the lan_bridge network
  # and the auto-update label. A file only supplies what varies.
  #
  #   network / networks  one network name (default "lan_bridge"), or the
  #                       full list
  #   tz                  TZ env; null (default) leaves it unset
  #   requiresMounts      false for containers that mount nothing from the
  #                       volume root
  #   autoUpdate          io.containers.autoupdate label: "registry"
  #                       (default), "local", or null to opt out. The
  #                       podman-auto-update timer pulls newer images for
  #                       tag-tracked containers and restarts them. Digest- or
  #                       version-pinned images are left untouched by podman.
  #   containerConfig, serviceConfig, unitConfig
  #                       passed through to quadlet, merged over the defaults
  mkContainer = {
    network ? "lan_bridge",
    networks ? null,
    tz ? null,
    requiresMounts ? true,
    autoUpdate ? "registry",
    containerConfig ? {},
    serviceConfig ? {},
    unitConfig ? {},
    autoStart ? true,
  }: let
    # Always carry the caller's environments through; layer TZ on top only
    # when a timezone is requested.
    environments =
      lib.optionalAttrs (tz != null) {TZ = tz;}
      // (containerConfig.environments or {});
  in {
    inherit autoStart;
    containerConfig =
      {
        networks =
          if networks != null
          then networks
          else [network];
      }
      // lib.optionalAttrs (autoUpdate != null) {inherit autoUpdate;}
      // lib.optionalAttrs (environments != {}) {inherit environments;}
      // (builtins.removeAttrs containerConfig ["environments"]);
    serviceConfig =
      {
        Restart = "always";
        RestartSec = "10";
      }
      // serviceConfig;
    unitConfig =
      lib.optionalAttrs requiresMounts {
        RequiresMountsFor = [dockerVolumeDir];
      }
      // unitConfig;
  };
}

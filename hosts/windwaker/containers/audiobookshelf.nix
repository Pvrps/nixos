{lib, ...}: let
  inherit (import ./lib.nix lib) mkContainer dockerVolumeDir;
in {
  virtualisation.quadlet.containers.audiobookshelf = mkContainer {
    tz = "America/Toronto";
    containerConfig = {
      image = "ghcr.io/advplyr/audiobookshelf:latest";
      publishPorts = ["13378:80"];
      volumes = [
        "${dockerVolumeDir}/audiobookshelf/audiobooks:/app/Library"
        "${dockerVolumeDir}/audiobookshelf/podcasts:/podcasts"
        "${dockerVolumeDir}/audiobookshelf/config:/config"
        "${dockerVolumeDir}/audiobookshelf/metadata:/metadata"
      ];
    };
  };
}

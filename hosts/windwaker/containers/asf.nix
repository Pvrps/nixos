{lib, ...}: let
  inherit (import ./lib.nix lib) mkContainer dockerVolumeDir;
in {
  virtualisation.quadlet.containers.archi-steam-farm = mkContainer {
    containerConfig = {
      image = "docker.io/justarchi/archisteamfarm:latest";
      volumes = [
        "${dockerVolumeDir}/archi_steam_farm/config:/app/config"
        "${dockerVolumeDir}/archi_steam_farm/config:/app/logs"
      ];
    };
  };
}

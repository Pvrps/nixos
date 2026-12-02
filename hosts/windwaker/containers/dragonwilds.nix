{
  config,
  lib,
  ...
}: let
  inherit (import ./lib.nix lib) mkContainer dockerVolumeDir;
in {
  sops.secrets."dragonwilds-env".sopsFile = ./secrets.yaml;

  virtualisation.quadlet.containers.runescape-dragonwilds = mkContainer {
    containerConfig = {
      image = "docker.io/indifferentbroccoli/runescape-dragonwilds-server-docker:latest";
      publishPorts = ["55180:55180/udp"];
      environmentFiles = [config.sops.secrets."dragonwilds-env".path];
      environments = {
        PUID = "1000";
        PGID = "1000";
        OWNER_ID = "0002ae80ae5c49c684eb9fdd41395eb7";
        SERVER_NAME = "DragonWildsServer";
        DEFAULT_WORLD_NAME = "MyWorld";
        DEFAULT_PORT = "55180";
        MAX_PLAYERS = "6";
        UPDATE_ON_START = "true";
      };
      volumes = [
        "${dockerVolumeDir}/runescape-dragonwilds/server-files:/home/steam/server-files"
      ];
    };
  };
}

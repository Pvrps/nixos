{
  config,
  lib,
  ...
}: let
  inherit (import ./lib.nix lib) mkContainer dockerVolumeDir;
in {
  sops.secrets."beszel-hub-env".sopsFile = ./secrets.yaml;

  virtualisation.quadlet.containers.beszel-hub = mkContainer {
    containerConfig = {
      image = "docker.io/henrygd/beszel:latest";
      publishPorts = ["8090:8090"];
      environmentFiles = [config.sops.secrets."beszel-hub-env".path];
      volumes = [
        "${dockerVolumeDir}/beszel/data:/beszel_data"
      ];
    };
  };
}

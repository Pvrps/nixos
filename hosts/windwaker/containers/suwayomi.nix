{lib, ...}: let
  inherit (import ./lib.nix lib) mkContainer dockerVolumeDir;
in {
  virtualisation.quadlet.containers.suwayomi = mkContainer {
    tz = "America/Toronto";
    containerConfig = {
      image = "ghcr.io/suwayomi/suwayomi-server:stable";
      publishPorts = ["45126:4567"];
      volumes = [
        "${dockerVolumeDir}/suwayomi/downloads:/home/suwayomi/.local/share/Tachidesk/downloads"
        "${dockerVolumeDir}/suwayomi/data:/home/suwayomi/.local/share/Tachidesk"
      ];
    };
  };
}

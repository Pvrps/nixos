---
name: windwaker container
description: Add, change, park or re-enable a podman container on the windwaker homelab server. Use for anything under hosts/windwaker/containers/.
---

Every service on windwaker is a podman quadlet container, one file per
service or stack, listed in `hosts/windwaker/containers/default.nix`.

## Adding one

1. Create `hosts/windwaker/containers/<name>.nix`:

   ```nix
   {lib, ...}: let
     inherit (import ./lib.nix lib) mkContainer dockerVolumeDir;
   in {
     virtualisation.quadlet.containers.<name> = mkContainer {
       containerConfig = {
         image = "docker.io/<org>/<image>:latest";
         publishPorts = ["<host port>:<container port>"];
         volumes = ["${dockerVolumeDir}/<name>/config:/config"];
       };
     };
   }
   ```

2. Add `./<name>.nix` to the import list in `default.nix`.

`mkContainer` (see `lib.nix`) supplies autostart, `Restart=always`, the
`lan_bridge` network, a mount dependency on the data disk and the auto-update
label. Its arguments cover the rest: `tz`, `network` / `networks`,
`requiresMounts = false` for containers with no bind mounts, `autoUpdate`,
`serviceConfig`, `unitConfig`.

## Things to get right

- Data lives under `/mnt/docker/<name>/` (`dockerVolumeDir`), on the USB SSD.
  Nothing else on that disk is managed by Nix.
- Published ports bypass the host firewall (podman adds its own rules). A
  port that must be reachable through the firewall on the LAN is opened with
  `networking.firewall.interfaces."eno1".allowed{TCP,UDP}Ports` in the
  container's file.
- Secrets are env files:
  `sops.secrets."<name>-env".sopsFile = ./secrets.yaml;` plus
  `environmentFiles = [config.sops.secrets."<name>-env".path];`. The user adds
  the value with `just secrets containers/secrets` on windwaker.
- Images tracking a tag are updated nightly by podman-auto-update. An image
  pinned to an exact version or digest needs a `# MAINTENANCE:` comment and a
  row in `MAINTENANCE.md`. A digest-pinned image must set `autoUpdate = null`.
- An image whose built-in health check fails during startup makes
  `nixos-rebuild` report a failed unit; set `healthCmd = "none"` (see
  `homepage.nix`).
- Containers that face the internet go on `dmz_bridge` with a fixed IP and MAC
  (see `purps-ca.nix` and `network.nix`).

## Parking and re-enabling

Comment out the import line in `default.nix` to park a container, and
uncomment it to bring it back. Leave the file as it is.

## Finish

Run the `verify` skill. Only windwaker should change.

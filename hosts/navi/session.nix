# navi's session: greetd/tuigreet + niri (the tearing fork).
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: let
  # WORKAROUND: niri tearing fork (urayde/niri), see WORKAROUNDS.md
  # Adds screen tearing via the `allow-tearing` window rule and explicit sync.
  # Built locally (no binary cache), tests skipped.
  niriTearing = (inputs.niri-tearing.overlays.default pkgs pkgs).niri.overrideAttrs {
    doCheck = false;
  };
in {
  programs = {
    niri = {
      enable = true;
      package = niriTearing;
      useNautilus = false;
    };
    gpu-screen-recorder.enable = true;
  };

  security.pam.services.greetd.enableGnomeKeyring = true;

  services.greetd = {
    enable = true;
    # F3 in tuigreet lists every installed session.
    # --remember-session's choice lives in /var/cache/tuigreet, which is
    # wiped every boot (ephemeral /), so each boot starts on niri.
    settings.default_session = {
      command = lib.concatStringsSep " " [
        "${pkgs.tuigreet}/bin/tuigreet"
        "--time --remember --remember-session"
        "--sessions ${config.services.displayManager.sessionData.desktops}/share/wayland-sessions"
        "--cmd niri-session"
      ];
      user = "greeter";
    };
  };

  environment.systemPackages = [pkgs.seahorse];
}

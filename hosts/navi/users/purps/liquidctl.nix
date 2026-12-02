# NZXT Kraken LCD: show a GIF on the cooler's screen at login. Device access
# comes from the hardware-control group (see the host's default.nix).
{pkgs, ...}: let
  liquidctl = "${pkgs.liquidctl}/bin/liquidctl --match \"Kraken\"";
in {
  home.packages = [pkgs.liquidctl];

  systemd.user.services.liquidctl-lcd = {
    Unit = {
      Description = "Set NZXT Kraken LCD screen image";
      After = ["graphical-session.target"];
      PartOf = ["graphical-session.target"];
    };
    Service = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "liquidctl-lcd-set" ''
        ${liquidctl} initialize
        ${liquidctl} set lcd screen brightness 100
        ${liquidctl} set lcd screen orientation 270
        ${liquidctl} set lcd screen gif ${./files/master-sword.gif}
      '';
      RemainAfterExit = true;
    };
    Install = {
      WantedBy = ["graphical-session.target"];
    };
  };
}

# ActivityWatch time tracking, with the server reachable over the network
# (the host firewall only opens port 5600 on tailscale).
{pkgs, ...}: let
  watcher = description: bin: {
    Unit = {
      Description = description;
      After = ["graphical-session.target"];
      PartOf = ["graphical-session.target"];
      Requires = ["activitywatch.service"];
    };
    Service = {
      ExecStart = "${pkgs.activitywatch}/bin/${bin}";
      Restart = "on-failure";
      RestartSec = 3;
    };
    Install = {
      WantedBy = ["graphical-session.target"];
    };
  };
in {
  xdg.configFile."activitywatch/aw-server-rust/config.toml".text = ''
    address = "0.0.0.0"
    cors = ["http://mickey:5600"]
  '';

  home.packages = [pkgs.activitywatch];

  systemd.user.services = {
    activitywatch = {
      Unit = {
        Description = "ActivityWatch Server";
        After = ["graphical-session.target"];
        PartOf = ["graphical-session.target"];
      };
      Service = {
        ExecStart = "${pkgs.activitywatch}/bin/aw-server";
        Restart = "on-failure";
        RestartSec = 3;
      };
      Install = {
        WantedBy = ["graphical-session.target"];
      };
    };

    # The stock X11 watchers (mickey runs Plasma on X11).
    activitywatch-window = watcher "ActivityWatch Window Watcher" "aw-watcher-window";
    activitywatch-afk = watcher "ActivityWatch AFK Watcher" "aw-watcher-afk";
    activitywatch-input = watcher "ActivityWatch Input Watcher" "aw-watcher-input";
  };
}

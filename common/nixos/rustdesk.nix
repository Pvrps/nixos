# ciela, mickey: RustDesk system daemon (pre-login access and Wayland input
# control). The host declares the three sops secrets used below.
{
  config,
  pkgs,
  ...
}: let
  scripts = import ../rustdesk-scripts.nix;
  secret = name: config.sops.secrets.${name}.path;
in {
  environment.systemPackages = [pkgs.rustdesk-flutter];

  # Write RustDesk2.toml for root when it is missing or points at the wrong
  # server. rustdesk owns the file otherwise; we don't overwrite.
  systemd.services.rustdesk-config = {
    description = "Write RustDesk system config on first boot";
    before = ["rustdesk.service"];
    wantedBy = ["rustdesk.service"];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = scripts.mkConfigScript {
      configFile = "/root/.config/rustdesk/RustDesk2.toml";
      serverFile = secret "rustdesk-server";
      keyFile = secret "rustdesk-key";
    };
  };

  # Runs `rustdesk --service` as root (upstream's packaging model). The
  # daemon watches logind sessions and spawns the per-session server as
  # the logged-in user (so Wayland screen capture still goes through the
  # user's desktop portal), while providing the privileged uinput IPC
  # services required for keyboard/mouse injection on Wayland. Without
  # this daemon, a plain user-mode `rustdesk --server` on Wayland is
  # view-only: input events are silently dropped.
  systemd.services.rustdesk = {
    description = "RustDesk system daemon (pre-login access, Wayland input)";
    after = ["display-manager.service"];
    wants = ["display-manager.service"];
    wantedBy = ["multi-user.target"];
    # The daemon shells out to bare command names: it spawns the session
    # server via `sudo -E -u <user> <exe> --server` and probes the desktop
    # with ps/awk/getent/xargs/w/pgrep/xrandr/which. None of those are on
    # the default systemd unit PATH, and NixOS's setuid sudo only lives in
    # /run/wrappers/bin. Without this the spawn fails with ENOENT forever,
    # nothing registers with hbbs, and the ID shows offline.
    path = [
      "/run/wrappers"
      pkgs.procps
      pkgs.gawk
      pkgs.getent
      pkgs.which
      pkgs.xrandr
    ];
    # HOME only. Do NOT set XDG_CONFIG_HOME/XDG_DATA_HOME: the session
    # server is spawned with `sudo -E`, which leaks them into the user
    # process. It then tries to read root's 0600 config, fails, falls back
    # to defaults and registers with the public rs-ny.rustdesk.com instead
    # of our server. (RustDesk overrides HOME for the child, so HOME is safe;
    # root's config still resolves to /root/.config via HOME.)
    environment.HOME = "/root";
    serviceConfig = {
      Type = "simple";
      Restart = "always";
      RestartSec = "5s";
      KillMode = "mixed";
      LimitNOFILE = 100000;
      ExecStart = "${pkgs.rustdesk-flutter}/bin/rustdesk --service";
      # Enforce the permanent password before the daemon starts. Read at
      # runtime from the sops-managed file; only the path is in the store.
      ExecStartPre = "${pkgs.writeShellScript "rustdesk-set-password" (scripts.mkPasswordScript {
        configFile = "/root/.config/rustdesk/RustDesk.toml";
        passwordFile = secret "rustdesk-password";
      })}";
    };
  };
}

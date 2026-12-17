# purps on navi, on top of the everywhere baseline in users/purps.nix.
{
  pkgs,
  osConfig,
  ...
}: {
  imports = [
    ../../../../common/home/theme.nix
    ../../../../common/home/desktop.nix
    ../../../../common/home/flatpak.nix
    ../../../../common/home/zen.nix
    ../../../../common/home/steam.nix
    ../../../../common/home/discord.nix
    # Parked: arRPC only feeds Vencord on the Electron client, and it takes the
    # discord-ipc-0 socket that Phoenix's own Rich Presence server wants.
    # ../../../../common/home/arrpc.nix
    ../../../../common/home/bolt.nix
    ../../../../common/home/osu.nix
    ../../../../common/home/obs.nix
    ../../../../common/home/spotify.nix
    ../../../../common/home/rustdesk.nix
    ../../../../common/home/easyeffects.nix
    ../../../../common/home/nuvio.nix
    ../../../../common/home/apps.nix
    ./niri.nix
    ./noctalia.nix
    ./terminal.nix
    ./dev.nix
    ./scrcpy.nix
    ./liquidctl.nix
    ./scripts.nix
  ];

  stylix.image = ./files/wallpaper.png;

  # On top of the desktop baseline (common/home/desktop.nix).
  home.persistence."/persist".directories = [
    ".ssh"
    ".putty"
    "Development"
    # Nix fetcher cache: keeps locked git revs (e.g. the niri fork's smithay)
    # resolvable after the upstream force-pushes them away.
    ".cache/nix"
  ];

  # ---------------------------------------------------------------------------
  # Apps
  # ---------------------------------------------------------------------------

  home.packages = with pkgs; [
    chatterino2
    imv

    # Thunar as the graphical file manager
    thunar
    thunar-volman
    thunar-archive-plugin
    tumbler
    file-roller
  ];

  services.flatpak.packages = [
    "org.vinegarhq.Sober"
    "com.usebottles.bottles"
  ];

  xdg.mimeApps.defaultApplications =
    {
      "inode/directory" = "thunar.desktop";
      "x-scheme-handler/file" = "thunar.desktop";
    }
    // pkgs.lib.genAttrs [
      "image/bmp"
      "image/gif"
      "image/jpeg"
      "image/jpg"
      "image/png"
      "image/svg+xml"
      "image/tiff"
      "image/webp"
    ] (_: "imv.desktop");

  xdg.configFile."imv/config".text = ''
    [options]
    overlay = true
    overlay_font = GeistMono Nerd Font:12
    background = checks
  '';

  # No forced gfx/webgl/media prefs for Zen: since Zen Twilight 1.25t
  # (2026-11-11 build) forcing them past gfxInfo on NVIDIA renders video as a
  # green frame and hangs the browser. Zen's defaults play video fine here.
  programs.zen-browser.policies.ExtensionSettings = {
    "@windscribeff" = {
      install_url = "https://addons.mozilla.org/firefox/downloads/latest/windscribe/latest.xpi";
      installation_mode = "force_installed";
    };
    # MAL-Sync
    "{c84d89d9-a826-4015-957b-affebd9eb603}" = {
      install_url = "https://addons.mozilla.org/firefox/downloads/latest/mal-sync/latest.xpi";
      installation_mode = "force_installed";
    };
    # Music Score Downloader
    "{c88c53f2-6af9-4575-bea0-48e206743baf}" = {
      install_url = "https://addons.mozilla.org/firefox/downloads/latest/music-score-downloader/latest.xpi";
      installation_mode = "force_installed";
    };
  };

  # Compositor-aware Steam launcher: focus an existing Steam window instead of
  # spawning a second instance.
  xdg.desktopEntries.steam = {
    name = "Steam";
    genericName = "Application Distribution Platform";
    exec = "${pkgs.writeShellScript "launch-steam" ''
      jq=${pkgs.jq}/bin/jq
      notToast='(.title | test("^notificationtoasts") | not)'
      if [ -n "''${NIRI_SOCKET:-}" ]; then
          id=$(${pkgs.niri}/bin/niri msg -j windows | $jq -r ".[] | select(.app_id == \"steam\" and $notToast) | .id" | head -n 1)
          [ -n "$id" ] && exec ${pkgs.niri}/bin/niri msg action focus-window --id "$id"
      fi
      nohup env STEAM_DISABLE_BROWSER_COMPOSITOR_STEAM_HEADER=1 steam -system-composer "$@" > /dev/null 2>&1 &
    ''} %U";
    icon = "steam";
    terminal = false;
    categories = [
      "Network"
      "FileTransfer"
      "Game"
    ];
    mimeType = [
      "x-scheme-handler/steam"
      "x-scheme-handler/steamlink"
    ];
  };

  # ---------------------------------------------------------------------------
  # SSH to the other machines
  # ---------------------------------------------------------------------------

  programs.ssh.settings = let
    host = name: {
      HostName = name;
      User = "purps";
      IdentityFile = osConfig.sops.secrets."${name}-purps-key".path;
    };
  in {
    windwaker = host "windwaker";
    ciela = host "ciela";
    mickey = host "mickey";
  };

  # ---------------------------------------------------------------------------
  # Mic stream from ciela
  # ---------------------------------------------------------------------------

  # Receives inori's mic stream (sent from hosts/ciela/users/inori) as a
  # "ciela-inori-mic" PipeWire source node, which OBS can capture as an
  # independent audio source. The firewall ports are opened in the host's
  # default.nix.
  #
  # module-roc-source runs inside the PipeWire daemon and creates a real
  # Audio/Source node, so no null-sink + roc-recv pair is needed.
  xdg.configFile."pipewire/pipewire.conf.d/94-mic-stream-recv.conf".text = ''
    context.modules = [
      {
        name = libpipewire-module-roc-source
        flags = [ nofail ]
        args = {
          fec.code = rs8m
          local.ip = 0.0.0.0
          local.source.port = 10001
          local.repair.port = 10002
          local.control.port = 10003
          sess.latency.msec = 100
          source.props = {
            # Without this the module defaults to a playback stream that
            # plays the received audio out the default sink; we want a
            # virtual mic-like source that OBS can capture instead.
            media.class = "Audio/Source"
            node.name = "ciela-inori-mic"
            node.description = "Ciela (Inori) Mic"
            audio.position = [ FL FR ]
          }
        }
      }
    ]
  '';
}

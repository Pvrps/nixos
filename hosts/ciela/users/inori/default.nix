# inori on ciela.
{
  inputs,
  pkgs,
  osConfig,
  ...
}: let
  rustdeskScripts = import ../../../../common/rustdesk-scripts.nix;

  steamAutostart = "nm-online -q --timeout=30 || true; STEAM_DISABLE_BROWSER_COMPOSITOR_STEAM_HEADER=1 SLSsteam -system-composer -silent > /dev/null 2>&1";
in {
  imports = [
    ../../../../common/home/shell.nix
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
    ./wallpaper-engine.nix
    inputs.sls-steam.homeModules.sls-steam
  ];

  home = {
    username = "inori";
    homeDirectory = "/home/inori";
    stateVersion = "26.05";

    packages = with pkgs; [
      nerd-fonts.jetbrains-mono
      noto-fonts
      fastfetch
      # SLSsteam: Steam Family Share bypass, launched instead of plain `steam`
      inputs.sls-steam.packages.${pkgs.stdenv.hostPlatform.system}.wrapped
    ];

    # PowerDevil's ddcutil backend spins up a thread per monitor and can hang on
    # some displays; disable it (brightness via DBus still works).
    sessionVariables.POWERDEVIL_NO_DDCUTIL = "1";
  };

  # ---------------------------------------------------------------------------
  # Theme: brighter default text, and KDE's own Qt theming
  # ---------------------------------------------------------------------------

  stylix = {
    # Swap the foreground pair for higher contrast.
    base16Scheme =
      import ../../../../common/home/palette.nix
      // {
        base05 = "f2f1ef"; # fg2 (Default Text - high contrast)
        base06 = "c5c9c7"; # fg  (Dimmer Text / Comments)
      };
    targets.kde.enable = false;
    targets.qt.enable = false;
  };

  # Stylix's qt target only supports qtct and warns for any other platform,
  # where all it does is set these three options. Set them directly instead.
  qt = {
    enable = true;
    style.name = "breeze";
    platformTheme.name = "kde";
  };

  # ---------------------------------------------------------------------------
  # Steam through SLSsteam
  # ---------------------------------------------------------------------------

  services.sls-steam.config = {
    DisableFamilyShareLock = true;
    UseWhitelist = false;
    AutoFilterList = true;
    PlayNotOwnedGames = false;
    SafeMode = false;
  };

  xdg.desktopEntries.steam = {
    name = "Steam";
    exec = "SLSsteam %U";
    icon = "steam";
    terminal = false;
    type = "Application";
    categories = ["Network" "FileTransfer" "Game"];
    mimeType = ["x-scheme-handler/steam" "x-scheme-handler/steamlink"];
    settings = {
      PrefersNonDefaultGPU = "true";
      "X-KDE-RunOnDiscreteGpu" = "true";
    };
  };

  # Start Steam minimised with the session, once the network is up.
  xdg.configFile."autostart/steam.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Steam
    Exec=bash -c '${steamAutostart}'
    Icon=steam
    Terminal=false
    X-KDE-autostart-after=panel
  '';

  # ---------------------------------------------------------------------------
  # RustDesk tray
  # ---------------------------------------------------------------------------

  # Tray/GUI only. Do NOT start `rustdesk --server` here: on Wayland a
  # user-mode server is view-only and it conflicts with the session server
  # spawned by the system daemon (common/nixos/rustdesk.nix), which is what
  # gives purps input control.
  systemd.user.services.rustdesk-tray = {
    Unit = {
      Description = "RustDesk Tray";
      After = ["graphical-session.target"];
      PartOf = ["graphical-session.target"];
    };
    Service = {
      ExecStart = "${pkgs.rustdesk-flutter}/bin/rustdesk --tray";
      Restart = "on-failure";
      RestartSec = 3;
      # Enforce the permanent password in the *user* config before the tray
      # starts; the daemon-spawned session server runs as this user and
      # authenticates against this config. Read at runtime from the
      # sops-managed file; only the path is in the store.
      ExecStartPre = "${pkgs.writeShellScript "rustdesk-set-password" (rustdeskScripts.mkPasswordScript {
        configFile = "$HOME/.config/rustdesk/RustDesk.toml";
        passwordFile = osConfig.sops.secrets."rustdesk-password".path;
      })}";
    };
    Install = {
      WantedBy = ["graphical-session.target"];
    };
  };

  # ---------------------------------------------------------------------------
  # Mic stream to navi
  # ---------------------------------------------------------------------------

  # Streams her processed mic (post-EasyEffects) to navi over Tailscale so
  # purps can capture her voice in OBS without unmuting her on Discord (she
  # stays muted there to avoid a room-echo loop for remote friends). The
  # receiving end is in hosts/navi/users/purps/default.nix.
  #
  # module-roc-sink creates a sink node that streams whatever is played
  # into it; the loopback pins the mic to that sink. Both run inside the
  # PipeWire daemon (realtime-scheduled), so game load can't starve the stream
  # and xrun the graph.
  # nofail: roc-sink fails to load if the host doesn't resolve (e.g.
  # Tailscale/MagicDNS down), which would otherwise abort PipeWire entirely.
  xdg.configFile."pipewire/pipewire.conf.d/94-mic-stream-send.conf".text = ''
    context.modules = [
      {
        name = libpipewire-module-roc-sink
        flags = [ nofail ]
        args = {
          fec.code = rs8m
          remote.ip = "navi"
          remote.source.port = 10001
          remote.repair.port = 10002
          remote.control.port = 10003
          sink.props = {
            node.name = "mic-stream-roc-sink"
            node.description = "Mic Stream (ROC send to navi)"
            audio.position = [ FL FR ]
          }
        }
      }
      {
        name = libpipewire-module-loopback
        flags = [ nofail ]
        args = {
          node.description = "Mic Stream loopback"
          capture.props = {
            node.name = "mic-stream-loopback-capture"
            node.passive = true
            target.object = "easyeffects_source"
            stream.dont-remix = true
          }
          playback.props = {
            node.name = "mic-stream-loopback-playback"
            target.object = "mic-stream-roc-sink"
            node.dont-reconnect = true
            # If the roc-sink failed to load (nofail), don't fall back to
            # the default sink -- that would play her mic into her own ears.
            node.dont-fallback = true
            node.linger = true
          }
        }
      }
    ]
  '';
}

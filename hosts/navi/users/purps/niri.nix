# The whole niri config, as one KDL document. Autostart, key binds and the
# window rules for every app live here, because navi is the only niri machine.
#
# The tearing fork (hosts/navi/session.nix) is what accepts `allow-tearing`.
{
  osConfig,
  pkgs,
  ...
}: let
  pactl = "${pkgs.pulseaudio}/bin/pactl";
  # Wait until the network is up, then start minimised.
  afterNetwork = command: "nm-online -q --timeout=30 || true; ${command} > /dev/null 2>&1";

  niriConfig = pkgs.writeText "niri-config.kdl" ''
    environment {
        DISPLAY ":11"
    }

    hotkey-overlay {
        skip-at-startup
    }

    // -------------------------------------------------------------------------
    // Autostart
    // -------------------------------------------------------------------------

    // Make the EasyEffects-processed mic the default source once it exists.
    spawn-at-startup "bash" "-c" "for i in {1..20}; do ${pactl} list short sources | grep -q 'easyeffects_source' && { ${pactl} set-default-source easyeffects_source; break; }; sleep 0.5; done"
    spawn-at-startup "bash" "-c" "${afterNetwork "STEAM_DISABLE_BROWSER_COMPOSITOR_STEAM_HEADER=1 steam -system-composer -silent"}"
    spawn-at-startup "noctalia"
    spawn-at-startup "blueman-applet"
    spawn-at-startup "${pkgs.xwayland-satellite}/bin/xwayland-satellite" ":11"
    spawn-at-startup "${pkgs.gnome-keyring}/bin/gnome-keyring-daemon" "--start" "--components=secrets"
    spawn-at-startup "bash" "-c" "${afterNetwork "discord --start-minimized"}"

    // -------------------------------------------------------------------------
    // Input and outputs
    // -------------------------------------------------------------------------

    input {
        keyboard {
            xkb {
            }
        }
        mouse {
            accel-profile "flat"
            accel-speed 0
        }
        touchpad {
            tap
            natural-scroll
        }
    }

    prefer-no-csd

    output "DP-1" {
        mode "2560x1440@144"
        position x=0 y=0
        scale 1.5
        variable-refresh-rate on-demand=true
        focus-at-startup
    }

    output "DP-3" {
        mode "2560x1440@144"
        position x=1707 y=0
        scale 1.5
        variable-refresh-rate on-demand=true
    }

    output "HDMI-A-3" {
        off
    }

    layout {
        gaps 6
        default-column-width { proportion 0.5; }
        focus-ring {
            off
        }
        border {
            off
        }
        struts {
            left -6
            right -6
        }
    }

    // -------------------------------------------------------------------------
    // Window rules. Later rules win, so the catch-all rules come last.
    // -------------------------------------------------------------------------

    // Steam
    window-rule {
        match app-id=r#"^steam$"# title=r#"^notificationtoasts_\d+_desktop$"#
        open-floating true
        open-maximized false
        open-focused false
        default-floating-position x=10 y=10 relative-to="bottom-right"
        focus-ring { width 0; }
        block-out-from "screencast"
    }

    window-rule {
        match app-id=r#"^steam$"# title=r#"^Friends List$"#
        open-floating true
    }

    // Games: turn on VRR while visible, on outputs configured with
    // `variable-refresh-rate on-demand=true` (desktop stays fixed-rate).
    window-rule {
        match app-id=r#"^steam_app_"#
        variable-refresh-rate true
    }

    // Games: present immediately (tear) instead of waiting for the next
    // vblank. Combined with the VRR rule above this is "G-Sync + V-Sync off":
    // below the max refresh VRR follows the game tear-free, above it frames
    // tear instead of queueing.
    window-rule {
        match app-id=r#"^steam_app_"#
        allow-tearing true
    }

    // osu!: same VRR + tearing setup as Steam games
    window-rule {
        match app-id=r#"^osu!$"#
        variable-refresh-rate true
    }

    window-rule {
        match app-id=r#"^osu!$"#
        allow-tearing true
    }

    // Bolt (RuneScape launcher) and its clients
    window-rule {
        match app-id=r#"^com\.adamcake\.Bolt$"#
        open-floating true
        open-maximized false
    }

    window-rule {
        match app-id=r#"^RuneLite$"#
        open-maximized true
    }

    window-rule {
        match app-id=r#"^jagex_launcher$"#
        open-maximized true
    }

    // Discord
    window-rule {
        match app-id="discord" title="Discord Updater"
        match app-id="discord" title="Checking for updates..."
        open-floating true
        open-maximized false
    }

    // Everything
    window-rule {
        open-maximized true
    }

    window-rule {
        geometry-corner-radius 0
        clip-to-geometry true
    }

    // Keep notifications out of screen captures.
    layer-rule {
        match namespace=r#"^noctalia-notification"#
        block-out-from "screen-capture"
    }

    // -------------------------------------------------------------------------
    // Key binds
    // -------------------------------------------------------------------------

    binds {
        Mod+Return { spawn "foot"; }

        // Capture tools (scripts.nix)
        Mod+Shift+S { spawn "screenshot-tool"; }
        Mod+Shift+C { spawn "recording-tool"; }
        Mod+Shift+R { spawn "recording-tool" "monitor"; }
        Mod+Shift+O { spawn "ocr-tool"; }
        Mod+Shift+E { spawn "editing-tool"; }

        // Noctalia shell
        Mod+D { spawn "noctalia" "msg" "panel-toggle" "launcher"; }
        Mod+C { spawn "noctalia" "msg" "panel-toggle" "control-center"; }
        Mod+Shift+L { spawn "noctalia" "msg" "session" "lock"; }

        Mod+Q { close-window; }
        Mod+Shift+Grave { quit; }
        Mod+Tab { toggle-overview; }

        Mod+Left  { focus-column-or-monitor-left; }
        Mod+Right { focus-column-or-monitor-right; }
        Mod+Up    { focus-window-or-workspace-up; }
        Mod+Down  { focus-window-or-workspace-down; }
        Mod+Z     { toggle-window-floating; }
        Mod+Ctrl+Left  { focus-monitor-left; }
        Mod+Ctrl+Right { focus-monitor-right; }

        Mod+Shift+Left  { move-column-left-or-to-monitor-left; }
        Mod+Shift+Right { move-column-right-or-to-monitor-right; }
        Mod+Shift+Up    { move-window-up-or-to-workspace-up; }
        Mod+Shift+Down  { move-window-down-or-to-workspace-down; }
        Mod+Ctrl+Shift+Left  { set-column-width "-5%"; }
        Mod+Ctrl+Shift+Right { set-column-width "+5%"; }
        Mod+Ctrl+Shift+Up    { set-window-height "-5%"; }
        Mod+Ctrl+Shift+Down  { set-window-height "+5%"; }
        Mod+Shift+Z { switch-focus-between-floating-and-tiling; }
        Mod+F { maximize-column; }
        Mod+Shift+F { fullscreen-window; }
    }

    gestures {
        hot-corners {
            off
        }
    }

    screenshot-path "~/Pictures/Screenshots/%Y-%m-%d-%H-%M-%S.png"

    // Runtime-managed window rules (written/cleared by `just run` in the osrs
    // project). Optional so a missing file is a warning, not an error; niri
    // live-reloads when it appears, changes, or is removed.
    include optional=true "~/.config/niri/runtime-rules.kdl"
  '';
in {
  # Validate at build time with the same niri that will read the file, so a
  # typo fails the build instead of the next login.
  xdg.configFile."niri/config.kdl".source = pkgs.runCommand "niri-config-validated.kdl" {} ''
    ${osConfig.programs.niri.package}/bin/niri validate --config ${niriConfig}
    cp ${niriConfig} $out
  '';
}

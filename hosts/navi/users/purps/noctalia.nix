# Noctalia shell (v5): bar, launcher, notifications, lock screen. niri starts
# it and binds its panels (niri.nix).
{
  inputs,
  config,
  pkgs,
  ...
}: let
  # Wayland output used for the lock screen and notifications.
  primaryMonitor = "DP-1";
in {
  programs.noctalia = {
    enable = true;
    package = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;

    # Started by niri (`spawn-at-startup` in niri.nix) as a plain compositor
    # child, not a systemd user unit, so leave the module's own service
    # off.
    systemd.enable = false;

    settings = {
      dock.enabled = false;
      wallpaper.enabled = true;

      location = {
        address = "Ontario"; # fallback only; auto_locate wins when it resolves
        auto_locate = true;
      };

      weather.enabled = true; # required for the weather widget/data to work at all

      calendar.enabled = true;

      # Theme mode/palette/opacity/font/wallpaper-path come from Stylix's
      # own built-in `noctalia` target (auto-enabled; see
      # home-manager's modules/noctalia/hm.nix), not set here — it maps
      # the same base16 scheme to the same mPrimary/mOnPrimary/... roles
      # v4's hand-written colorschemes/Stylix.json used, plus terminal
      # colors, dock/notification/osd opacity, and the shell font.
      theme.templates = {
        enable_builtin_templates = true;
        builtin_ids = ["btop" "foot" "starship" "niri"];
      };

      # v4's four independent radiusRatio/iRadiusRatio/boxRadiusRatio/
      # screenRadiusRatio knobs (all 0) collapse into one v5 scale.
      shell = {
        corner_radius_scale = 0;
        card_borders = true; # v4: ui.boxBorderEnabled
        # v4: appLauncher.overviewLayer — type-to-launch from niri overview.
        niri_overview_type_to_launch_enabled = true;

        # Open the control center under the bar widget that was clicked
        # instead of centred along the bar.
        panel.open_near_click_control_center = true;

        launcher = {
          # Open on the All view (ranked by sort_by_usage) rather than the
          # chronological Recent view, which became the default in 5.2.
          # Valid values: recent | pinned | all | categories.
          default_view = "all";
          sort_by_usage = true; # v4: appLauncher.sortByMostUsed
          categories = false;
          compact = true;
        };

        # Used by `noctalia msg screenshot-region`/`annotate`, which the
        # screenshot-tool and editing-tool scripts call (scripts.nix).
        screenshot = {
          directory = "${config.home.homeDirectory}/Pictures/Screenshots";
          filename_pattern = "%Y-%m-%d_%H-%M-%S";
          save_to_file = true;
          copy_to_clipboard = true;
          freeze_screen = true;
          annotate = false;
          close_on_copy = true;
        };
      };

      accessibility.ui_scale = 0.75; # v4: general.scaleRatio

      lockscreen.monitors = [primaryMonitor]; # v4: general.lockScreenMonitors

      notification = {
        position = "top_right";
        monitors = [primaryMonitor];
      };

      # Disable OSD popups entirely (volume/brightness/media/etc.) — they
      # render as attached bubbles that can overlap other windows.
      osd.enabled = false;

      bar.default = {
        scale = 1.0;
        margin_ends = 0; # bar spans the full screen width
        radius = 0;
        capsule = true;

        # `media` leads the end lane as its own pill, left of the tray.
        start = ["launcher" "group:info" "group:sysmon" "active_window"];
        center = ["workspaces"];
        end = ["media" "tray" "notifications" "battery" "volume" "control-center"];

        capsule_group = [
          {
            id = "info";
            members = ["clock" "weather"];
          }
          {
            id = "sysmon";
            members = ["cpu" "gpu"];
          }
        ];
      };

      widget = {
        cpu = {
          type = "sysmon";
          stat = "cpu_usage";
        };
        # v4: SystemMonitor.showGpuTemp — dedicated GPU stat widget, since
        # v5 shows one stat per sysmon instance (hover still surfaces the
        # rest of the sampled stats on either widget).
        gpu = {
          type = "sysmon";
          stat = "gpu_temp";
        };

        # Standalone pill — hide it rather than leave an empty capsule.
        media.hide_when_no_media = true;
      };
    };
  };

  home.persistence."/persist".directories = [".cache/noctalia"];
}

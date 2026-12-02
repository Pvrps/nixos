# Steam's user side: MangoHud, Millennium plugins and persistence. Steam
# itself is installed by common/nixos/gaming.nix. Autostart and window rules
# belong to each user's desktop (niri config on navi, KDE autostart on ciela).
{
  pkgs,
  lib,
  ...
}: let
  # MAINTENANCE: version-pinned release zips, see MAINTENANCE.md
  # Keyed by plugin directory name under ~/.local/share/millennium/plugins.
  millenniumPlugins = {
    extendium = {
      url = "https://github.com/BossSloth/Extendium/releases/download/v2.0.4/extendium-2.0.4.zip";
      sha256 = "sha256-ecchVQE6Syk+WJt+jMs1ZHk254Z/Gl2JArajsnyB26Q=";
    };
    achievement-groups = {
      url = "https://github.com/BossSloth/SteamHunter-plugin/releases/download/v2.1.0/Achievement-Groups-plugin-2.1.0.zip";
      sha256 = "sha256-Lu7ORsn9uRRb83FkbBOxH137ulJyohgwmqqvzJlqAx8=";
    };
  };
in {
  programs.mangohud = {
    enable = true;
    settings = {
      round_corners = 20;
      text_outline = false;
      font_size = lib.mkForce 24;

      position = "top-right";
      table_columns = 3;
      cell_padding_vertical = 8;

      # Index 1 is the Raphael iGPU on navi's 7800X3D: permanently idle, and it
      # contributed both the GPU1 and VRAM1 rows. Show the discrete card only.
      gpu_list = 0;

      gpu_stats = true;
      gpu_temp = true;

      cpu_stats = true;
      cpu_temp = true;

      ram = true;
      vram = true;

      fps = true;
      frametime = true;
      frame_timing = 1;

      histogram_height = 24;

      # The overlay is loaded into every Steam game (MANGOHUD=1 is set in
      # programs.steam's FHS env), but stays off screen until asked for.
      no_display = true;
      toggle_hud = "Shift_R+F12";
    };
  };

  home.persistence."/persist".directories = [".steam"];

  xdg.dataFile = lib.mapAttrs' (name: plugin:
    lib.nameValuePair "millennium/plugins/${name}" {
      source = pkgs.fetchzip {
        inherit (plugin) url sha256;
      };
    })
  millenniumPlugins;
}

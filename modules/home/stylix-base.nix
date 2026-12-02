# Shared stylix theme base. Both users share the same scheme/wallpaper/cursor/
# fonts/icons; only the foreground contrast (base05/06 ordering) and the KDE
# stylix targets differ, exposed as options.
{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.custom.theme;

  # Foreground pair. "standard" uses the dimmer fg as default text (purps);
  # "high" swaps to the brighter fg for higher contrast (inori).
  fg = {
    standard = {
      base05 = "c5c9c7"; # fg  (Default Text)
      base06 = "f2f1ef"; # fg2 (Brighter Text / Highlights)
    };
    high = {
      base05 = "f2f1ef"; # fg2 (Default Text - high contrast)
      base06 = "c5c9c7"; # fg  (Dimmer Text / Comments)
    };
  };
in {
  options.custom.theme = {
    enable = lib.mkEnableOption "Shared stylix theme base";
    foregroundContrast = lib.mkOption {
      type = lib.types.enum ["standard" "high"];
      default = "standard";
      description = "Which foreground pairing to use for base05/base06.";
    };
    kdeTargets = lib.mkEnableOption "KDE-native Qt theming (KDE platform theme, stylix kde and qt targets disabled)";
  };

  config = lib.mkIf cfg.enable {
    stylix = lib.mkMerge [
      {
        enable = true;

        base16Scheme = {
          base00 = "14171d"; # inkBg0     (Background)
          base01 = "1f1f26"; # inkBg1     (Lighter BG / Status)
          base02 = "393B44"; # inkBg3     (Selection)
          base03 = "5C6066"; # gray5      (Comments)
          base04 = "75797f"; # gray4      (Dark FG)

          base05 = fg.${cfg.foregroundContrast}.base05;
          base06 = fg.${cfg.foregroundContrast}.base06;
          base07 = "ffffff"; # pearlWhite (Lightest Text / Maximum Contrast)

          # The Saturated Palette (Vibrant / Poppy)
          base08 = "C93134"; # redSaturated    (Variables / Errors)
          base09 = "BC8A6C"; # orangeSaturated (Integers)
          base0A = "E59F49"; # yellowSaturated (Classes / Search)
          base0B = "8FC055"; # greenSaturated  (Strings - Lime Green Pop)
          base0C = "6BAE97"; # green5Saturated (Cyan/Teal - Vibrant Aqua)
          base0D = "6EBBD4"; # blueSaturated   (Functions - Sky Blue)
          base0E = "8A88B0"; # violetSaturated (Keywords)
          base0F = "A08AA2"; # pinkSaturated   (Misc / Numbers)
        };

        # Vendored from noctalia's legacy-v4 branch so theming doesn't depend
        # on an upstream branch URL staying alive.
        image = ./assets/noctalia-wallpaper.png;

        polarity = "dark";

        opacity = {
          terminal = 1.0;
          popups = 1.0;
        };

        icons = {
          enable = true;
          package = pkgs.papirus-icon-theme;
          dark = "Papirus-Dark";
          light = "Papirus-Light";
        };

        cursor = {
          package = pkgs.bibata-cursors;
          name = "Bibata-Modern-Classic";
          size = 24;
        };

        fonts = {
          serif = {
            package = pkgs.eb-garamond;
            name = "EB Garamond";
          };
          sansSerif = {
            package = pkgs.geist-font;
            name = "Geist";
          };
          monospace = {
            package = pkgs.nerd-fonts.geist-mono;
            name = "GeistMono Nerd Font";
          };
          emoji = {
            package = pkgs.twitter-color-emoji;
            name = "Twitter Color Emoji";
          };
        };
      }
      (lib.mkIf cfg.kdeTargets {
        targets.kde.enable = false;
        targets.qt.enable = false;
      })
    ];

    # Stylix's qt target only supports qtct and warns for any other platform,
    # where all it does is set these three options. Set them directly instead.
    qt = lib.mkIf cfg.kdeTargets {
      enable = true;
      style.name = "breeze";
      platformTheme.name = "kde";
    };
  };
}

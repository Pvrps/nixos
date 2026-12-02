# foot terminal, themed from the Stylix palette, and the yazi patch that only
# matters under foot.
{
  config,
  pkgs,
  ...
}: let
  colors = config.lib.stylix.colors;
in {
  # Themed by hand below instead.
  stylix.targets.foot.enable = false;

  programs.foot = {
    enable = true;
    settings = {
      main = {
        font = "${config.stylix.fonts.monospace.name}:size=${toString config.stylix.fonts.sizes.terminal}";
        dpi-aware = "no";
        pad = "8x8";
      };
      # Standard base16 -> ANSI mapping (Chris Kempson scheme convention).
      "colors-dark" = {
        alpha = config.stylix.opacity.terminal;
        foreground = colors.base05;
        background = colors.base00;
        regular0 = colors.base00; # black
        regular1 = colors.base08; # red
        regular2 = colors.base0B; # green
        regular3 = colors.base0A; # yellow
        regular4 = colors.base0D; # blue
        regular5 = colors.base0E; # magenta
        regular6 = colors.base0C; # cyan
        regular7 = colors.base05; # white
        bright0 = colors.base03;
        bright1 = colors.base08;
        bright2 = colors.base0B;
        bright3 = colors.base0A;
        bright4 = colors.base0D;
        bright5 = colors.base0E;
        bright6 = colors.base0C;
        bright7 = colors.base07;
        "16" = colors.base09;
        "17" = colors.base0F;
        "18" = colors.base01;
        "19" = colors.base02;
        "20" = colors.base04;
        "21" = colors.base06;
      };
    };
  };

  # WORKAROUND: yazi Sixel alpha compositing (foot), see WORKAROUNDS.md
  programs.yazi.package = pkgs.yazi.override {
    yazi-unwrapped = pkgs.yazi-unwrapped.overrideAttrs (old: {
      patches = (old.patches or []) ++ [./files/yazi-sixel-alpha.patch];
    });
  };
}

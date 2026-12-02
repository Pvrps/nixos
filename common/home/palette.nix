# The household base16 palette. theme.nix uses it as is; a user who wants a
# variation imports this file and overrides individual colours.
{
  base00 = "14171d"; # inkBg0     (Background)
  base01 = "1f1f26"; # inkBg1     (Lighter BG / Status)
  base02 = "393B44"; # inkBg3     (Selection)
  base03 = "5C6066"; # gray5      (Comments)
  base04 = "75797f"; # gray4      (Dark FG)

  base05 = "c5c9c7"; # fg         (Default Text)
  base06 = "f2f1ef"; # fg2        (Brighter Text / Highlights)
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
}

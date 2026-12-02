# Stylix theme shared by the desktop users: palette, cursor, icons and fonts.
{
  inputs,
  lib,
  pkgs,
  ...
}: {
  imports = [inputs.stylix.homeModules.stylix];

  stylix = {
    enable = true;

    # home-manager.useGlobalPkgs = true reuses the system nixpkgs, so any
    # nixpkgs.overlays set from a home-manager module are ignored (and will
    # soon be an error). Stylix's NixOS module disables this automatically,
    # but stylix is only imported on the home-manager side here, so do it
    # explicitly. Only the recolored NixOS logo and the gtksourceview syntax
    # theme are affected; all other stylix theming is file-based.
    overlays.enable = false;

    # Auto-enabled target that still sets the renamed `programs.rofi.font`
    # option; rofi is not used.
    targets.rofi.enable = false;

    base16Scheme = lib.mkDefault (import ./palette.nix);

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
  };
}

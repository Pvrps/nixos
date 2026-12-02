# Wallpaper Engine renderer plus a small Qt GUI to pick wallpapers. Workshop
# assets come from the Steam install.
{
  pkgs,
  lib,
  ...
}: let
  # WORKAROUND: wallpaperengine-gui is not in nixpkgs, see WORKAROUNDS.md
  wallpaperengine-gui = pkgs.stdenv.mkDerivation {
    pname = "wallpaperengine-gui";
    version = "1.2.0";
    src = pkgs.fetchFromGitHub {
      owner = "MikiDevLog";
      repo = "wallpaperengine-gui";
      rev = "c109483936c4b2b26b0cad145fa59bb9d4c2c673";
      hash = "sha256-ICS/NI+xS7U1POSG2yTWOw9DNU4CFFnitoHiKJNaEhM=";
    };
    nativeBuildInputs = [pkgs.cmake pkgs.qt6.wrapQtAppsHook];
    buildInputs = [pkgs.qt6.qtbase];
    qtWrapperArgs = [
      "--prefix PATH : ${lib.makeBinPath [pkgs.linux-wallpaperengine]}"
    ];
  };
in {
  home.packages = [pkgs.linux-wallpaperengine wallpaperengine-gui];
}

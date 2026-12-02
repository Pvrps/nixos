# Apps both desktop users have that need little or no configuration.
{pkgs, ...}: {
  imports = [./flatpak.nix];

  home.packages = [
    pkgs.stremio-linux-shell
    pkgs.celluloid
    pkgs.kdePackages.okular
    (pkgs.openrgb.withPlugins [pkgs.openrgb-plugin-effects])
    # Prism Launcher with specific Temurin Java versions bundled for Minecraft
    (pkgs.prismlauncher.override {
      jdks = [
        pkgs.temurin-bin-8
        pkgs.temurin-bin-17
        pkgs.temurin-bin-21
        pkgs.temurin-bin-25
      ];
    })
  ];

  services.flatpak.packages = ["com.github.PintaProject.Pinta"];

  xdg.mimeApps.defaultApplications = let
    celluloid = "io.github.celluloid_player.Celluloid.desktop";
    okular = "okularApplication_pdf.desktop";
  in {
    "video/mp4" = celluloid;
    "video/webm" = celluloid;
    "video/x-matroska" = celluloid;
    "video/quicktime" = celluloid;

    "application/pdf" = okular;
    "application/x-gzpdf" = okular;
    "application/x-bzpdf" = okular;
    "application/x-wwf" = okular;
  };
}

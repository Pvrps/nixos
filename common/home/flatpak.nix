# Flatpak via nix-flatpak. Other files add to `services.flatpak.packages`.
{inputs, ...}: {
  imports = [inputs.nix-flatpak.homeManagerModules.nix-flatpak];

  # Make Flatpak-exported apps and icons visible to the session.
  home.sessionVariables.XDG_DATA_DIRS = "$XDG_DATA_DIRS:/var/lib/flatpak/exports/share:$HOME/.local/share/flatpak/exports/share";

  services.flatpak = {
    enable = true;

    remotes = [
      {
        name = "flathub";
        location = "https://dl.flathub.org/repo/flathub.flatpakrepo";
      }
    ];

    update.auto.enable = false;
    uninstallUnmanaged = false;

    packages = ["com.github.tchx84.Flatseal"];
  };
}

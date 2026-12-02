# Baseline for a desktop user on the gaming PCs: what survives a reboot, GTK
# defaults and a few common tools. Which programs a user runs is their own
# file's business.
{pkgs, ...}: {
  home = {
    packages = [pkgs.trash-cli];

    persistence."/persist" = {
      hideMounts = true;
      directories = [
        ".local"
        ".config"
        ".var"
        ".gnupg"
        ".pki"
        "Downloads"
        "Pictures"
        "Videos"
        "Documents"
        # GPU shader caches — avoid recompiling shaders every boot.
        ".cache/nvidia"
        ".cache/games"
        ".cache/mesa_shader_cache"
        ".cache/radv_builtin_shaders"
        ".cache/longshot" # Longshot's SPIR-V shader store (~3.5G)
      ];
    };

    # Tell Chromium/Electron apps to use the native Wayland backend.
    sessionVariables.NIXOS_OZONE_WL = "1";
  };

  dconf.settings = {
    "org/gtk/settings/file-chooser" = {
      show-hidden = true;
      sort-directories-first = true;
    };
    "org/gtk/gtk4/settings/file-chooser" = {
      show-hidden = true;
    };
  };

  gtk = {
    enable = true;
    gtk3.extraConfig.gtk-show-hidden = true;
    gtk4.extraConfig.gtk-show-hidden = true;
  };
}

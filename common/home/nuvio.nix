# Nuvio media streaming app. Not in nixpkgs; packaged in nuvio-package.nix.
{pkgs, ...}: {
  home.packages = [(pkgs.callPackage ./nuvio-package.nix {})];

  # Settings live in ~/.config/nuvio, but the login session (Supabase token)
  # goes through java.util.prefs, which writes ~/.java/.userPrefs/prefs.xml.
  # Without this the app comes up signed out after every reboot.
  home.persistence."/persist".directories = [".java/.userPrefs"];
}

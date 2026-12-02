# Nuvio media streaming app. Not in nixpkgs; packaged in nuvio-package.nix.
{pkgs, ...}: {
  home.packages = [(pkgs.callPackage ./nuvio-package.nix {})];
}

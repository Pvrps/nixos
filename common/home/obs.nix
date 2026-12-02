# OBS Studio with the PipeWire audio capture plugin (per-application audio
# sources). NVENC works out of the box: nixpkgs' OBS finds the NVIDIA
# libraries through the driver runpath.
{pkgs, ...}: {
  programs.obs-studio = {
    enable = true;
    plugins = [pkgs.obs-studio-plugins.obs-pipewire-audio-capture];
  };
}

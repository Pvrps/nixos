# OBS Studio with the PipeWire audio capture plugin (per-application audio
# sources).
{pkgs, ...}: {
  programs.obs-studio = {
    enable = true;
    # cudaSupport is what makes NVENC work: it adds the NVIDIA driver
    # directory to the library path of every binary in the package. Without
    # it OBS's own modules get that path but its `obs-nvenc-test` helper does
    # not, the probe fails, and OBS hides the NVENC encoders.
    package = pkgs.obs-studio.override {cudaSupport = true;};
    plugins = [pkgs.obs-studio-plugins.obs-pipewire-audio-capture];
  };
}

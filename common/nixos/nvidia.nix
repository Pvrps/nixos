# navi, ciela: NVIDIA GPU. Open kernel modules, VAAPI, and Proton/GLX env.
{
  config,
  lib,
  pkgs,
  ...
}: {
  hardware = {
    graphics = {
      enable = true;
      enable32Bit = true;
    };
    nvidia = {
      # WORKAROUND: 615.x shader compiler crash in libnvidia-gpucomp, see WORKAROUNDS.md
      branch = lib.mkDefault "production";
      modesetting.enable = true;
      open = true;
    };
  };

  services.xserver.videoDrivers = ["nvidia"];

  environment = {
    systemPackages = with pkgs; [
      nvidia-vaapi-driver
      libva-utils
    ];
    sessionVariables = {
      __GLX_VENDOR_LIBRARY_NAME = "nvidia";
      LIBVA_DRIVER_NAME = "nvidia";
      NVD_BACKEND = "direct";
      PROTON_ENABLE_NVAPI = "1";
    };

    # Work around an NVIDIA driver bug where VRAM freed by a GL-based
    # Wayland compositor isn't released back to the pool (should stay
    # ~100MiB; without this it climbs toward ~1GiB over a session). Left
    # unmitigated this leads to GPU clients (e.g. Zen's WebRender) failing
    # to allocate new EGL surfaces mid-session, producing visible rendering
    # corruption until restart. Only needed under niri.
    # https://github.com/NVIDIA/egl-wayland/issues/126#issuecomment-2379945259
    etc = lib.mkIf config.programs.niri.enable {
      "nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json".text = builtins.toJSON {
        rules = [
          {
            pattern = {
              feature = "procname";
              matches = "niri";
            };
            profile = "Limit Free Buffer Pool On Wayland Compositors";
          }
        ];
        profiles = [
          {
            name = "Limit Free Buffer Pool On Wayland Compositors";
            settings = [
              {
                key = "GLVidHeapReuseRatio";
                value = 0;
              }
            ];
          }
        ];
      };
    };
  };
}

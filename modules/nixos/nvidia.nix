# NVIDIA GPU: proprietary-open driver, VAAPI, and Proton/GLX env.
{
  config,
  lib,
  pkgs,
  ...
}: {
  options.custom.nvidia.enable = lib.mkEnableOption "NVIDIA GPU drivers and VAAPI env";

  config = lib.mkIf config.custom.nvidia.enable {
    hardware = {
      graphics = {
        enable = true;
        enable32Bit = true;
      };
      nvidia = {
        # WORKAROUND: 615.x shader compiler crash in libnvidia-gpucomp, see WORKAROUNDS.md
        branch = "production";
        # WORKAROUND: 620 open-module freeze and channel wedge (fixes unreleased), hold 595.112.07, see WORKAROUNDS.md
        package = config.boot.kernelPackages.nvidiaPackages.mkDriver {
          version = "595.112.07";
          sha256_64bit = "sha256-Gjjs1Tii2mIypzMBhAY69Z6fyUbJCMylVb0HkJhIufA=";
          sha256_aarch64 = "sha256-7qQuOKX9xS/wpKa+bEOqsS2euJjJu182vl+6UU6bxR0=";
          openSha256 = "sha256-nQnXGCcvo4i7eGaVft3Xc9dRUPPH0v9Zi87cfI4i/Ys=";
          settingsSha256 = "sha256-2bWSou/9J3EojhSRXBol/+yGGu2XZ6EuCptb5qXHM14=";
          persistencedSha256 = "sha256-cGMEUXN7WPu822zZDLTSu6Owj8VXG4PNmhe9oKqMMKI=";
        };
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
      # corruption until restart. Applied to niri and mango (scenefx/GLES).
      # https://github.com/NVIDIA/egl-wayland/issues/126#issuecomment-2379945259
      etc = lib.mkIf (config.programs.niri.enable || config.programs.mango.enable) {
        "nvidia/nvidia-application-profiles-rc.d/50-limit-free-buffer-pool-in-wayland-compositors.json".text = builtins.toJSON {
          rules =
            map (proc: {
              pattern = {
                feature = "procname";
                matches = proc;
              };
              profile = "Limit Free Buffer Pool On Wayland Compositors";
            })
            (lib.optional config.programs.niri.enable "niri"
              ++ lib.optional config.programs.mango.enable "mango");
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
  };
}

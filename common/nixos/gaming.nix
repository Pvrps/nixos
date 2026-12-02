# navi, ciela: everything the two gaming PCs share at system level. Steam and
# kernel tweaks, low-latency audio, Bluetooth for controllers, OpenRGB, the
# tablet driver, Flatpak, zram and a few desktop services.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: {
  imports = [inputs.nix-flatpak.nixosModules.nix-flatpak];

  # ---------------------------------------------------------------------------
  # Kernel and CPU
  # ---------------------------------------------------------------------------

  # amd-pstate-epp defaults to powersave. gamemoded flips it on demand, but only
  # for processes launched through gamemoderun; anything started outside that
  # path (and Steam's own shader compilation) stays on the low-power EPP hint.
  # Pin performance instead; C-states still idle the cores on a desktop part.
  powerManagement.cpuFreqGovernor = "performance";

  # uinput is required for Steam Input to create virtual controller devices.
  # The input group is powerful; keep this only for trusted local users.
  # ntsync exposes NT sync primitives in-kernel (/dev/ntsync). Proton 10+
  # wineservers use it automatically when the device exists (opt out per game
  # with PROTON_NO_NTSYNC=1), replacing fsync/esync and cutting the wineserver
  # round-trips that bottleneck CPU-bound titles. Built as a module (=m), so
  # nothing creates the device unless it's loaded explicitly.
  boot.kernelModules = ["uinput" "ntsync"];

  boot.kernel.sysctl = {
    # Split-lock mitigation stalls every core for the duration of a misaligned
    # atomic. Plenty of Windows games trip it under Proton and the resulting
    # system-wide hitching is the single biggest thing gamemode turns off
    # per-title; doing it globally means it applies regardless of how a game
    # was launched. Trade-off: a buggy or hostile process can now degrade the
    # whole machine with split locks, which is acceptable on a single-user
    # desktop.
    "kernel.split_lock_mitigate" = 0;
    # zram swap-in is far cheaper than dropping and re-reading page cache, so
    # bias reclaim toward swap (same values as Fedora/Pop!_OS with zram).
    "vm.swappiness" = lib.mkDefault 180;
    # Readahead is pointless on zram; swap in single pages.
    "vm.page-cluster" = lib.mkDefault 0;
  };

  # Compressed swap in RAM, used before the 8G btrfs swapfile (priority 5 vs
  # -1). Under a spike (e.g. a game ballooning) cold pages compress into RAM
  # instead of going to disk, so faulting them back in later doesn't stall.
  zramSwap = {
    enable = lib.mkDefault true;
    algorithm = lib.mkDefault "zstd";
    memoryPercent = lib.mkDefault 50;
  };

  # ---------------------------------------------------------------------------
  # Steam, gamemode, controllers
  # ---------------------------------------------------------------------------

  programs = {
    steam = {
      enable = true;
      gamescopeSession.enable = true;
      remotePlay.openFirewall = true;
      dedicatedServer.openFirewall = true;

      # MANGOHUD=1 only inside Steam's FHS env, so the overlay shows up on
      # games without leaking onto every other Vulkan/GL app on the system
      # (browsers, OBS, video players). Proton inherits it: pressure-vessel
      # passes the environment into the container and imports host Vulkan
      # layers by default. MangoHud's built-in blacklist already skips the
      # Steam client, steamwebhelper, gamescope and the usual launchers.
      # Native OpenGL titles still need the `mangohud` wrapper.
      package = pkgs.steam.override {
        extraEnv.MANGOHUD = true;
      };
    };

    # Opt-in per title via `gamemoderun %command%` in Steam launch options.
    # Do NOT wrap the Steam client itself in gamemoderun to get this for free:
    # LD_PRELOAD propagates to every process Steam spawns, and
    # libgamemodeauto inside steamwebhelper breaks the CEF transport
    # (Steam error 0x3009). The two effects worth having globally are applied
    # unconditionally instead: the performance governor and
    # kernel.split_lock_mitigate above.
    gamemode = {
      enable = true;
      settings.general = {
        # Renicing a game above the compositor can starve niri and make frame
        # pacing worse on Wayland; leave at the upstream default and treat it
        # as an A/B knob rather than a default.
        renice = 0;
      };
    };

    gamescope.enable = true;
  };

  # xpadneo: advanced Xbox/8BitDo BT driver, fixes GET_REPORT timeouts and ERTM issues.
  hardware.xpadneo.enable = true;

  # These settings are intentionally convenience-biased. Bluetooth pairing for
  # the 8BitDo Pro 2 controller was unreliable without them; revisit later.
  hardware.bluetooth = {
    enable = true;
    settings = {
      General = {
        Experimental = true;
        JustWorksRepairing = "always";
      };
      Policy = {
        AutoEnable = true;
        ReconnectAttempts = 7;
        ReconnectIntervals = "1,2,4,8,16,32,64";
      };
    };
  };

  # ---------------------------------------------------------------------------
  # Low-latency audio (on top of the plain PipeWire stack in desktop.nix)
  # ---------------------------------------------------------------------------

  security.rtkit.enable = true;

  # Allow user services (EasyEffects) to raise their scheduling priority to
  # Nice=-11 so DSP worker threads (DeepFilterNet) keep up when a game
  # saturates the CPU. Without this, systemd --user cannot apply a negative
  # Nice= (RLIMIT_NICE defaults to 0).
  security.pam.loginLimits = [
    {
      domain = "@users";
      item = "nice";
      type = "-";
      value = "-11";
    }
  ];

  services.pipewire = {
    wireplumber = {
      enable = true;
      extraConfig = {
        "10-disable-suspension" = {
          "monitor.alsa.rules" = [
            {
              matches = [
                {"node.name" = "~alsa_input.*";}
                {"node.name" = "~alsa_output.*";}
              ];
              actions = {
                update-props = {
                  "session.suspend-timeout-seconds" = 0;
                };
              };
            }
          ];
        };
        # USB audio is flagged "batch", which makes PipeWire keep an extra
        # period of headroom in the hardware ring (~37-47ms measured on the
        # fifine at period 512). Smaller periods and ignoring the flag cut
        # that to a few ms.
        "11-usb-low-latency" = {
          "monitor.alsa.rules" = [
            {
              matches = [
                {"node.name" = "~alsa_output.usb-.*";}
              ];
              actions = {
                update-props = {
                  "api.alsa.period-size" = 256;
                  "api.alsa.disable-batch" = true;
                };
              };
            }
          ];
        };
      };
    };

    extraConfig.pipewire = {
      "92-low-latency" = {
        "context.properties" = {
          "default.clock.rate" = 48000;
          "default.clock.quantum" = 512;
          # Apps that ask for less (osu!) may shrink the graph while active.
          "default.clock.min-quantum" = 128;
          "default.clock.max-quantum" = 2048;
          # Run two RT data loops so a heavy filter chain (e.g.
          # DeepFilterNet on the mic path, kept hot 24/7 by the mic stream)
          # cannot stall the output driver's cycle and crackle all
          # audio system-wide. Zero latency cost.
          "context.num-data-loops" = 2;
        };
      };
      "93-virtual-cable" = {
        "context.objects" = [
          {
            factory = "adapter";
            args = {
              "factory.name" = "support.null-audio-sink";
              "node.name" = "virtual-audio-sink-1";
              "node.description" = "Virtual Cable 1";
              "media.class" = "Audio/Sink";
              "audio.position" = "FL,FR";
            };
          }
        ];
      };
    };
  };

  # ---------------------------------------------------------------------------
  # Peripherals
  # ---------------------------------------------------------------------------

  # OpenRGB, plus a group for users allowed to drive RGB and cooler hardware.
  services.hardware.openrgb = {
    enable = true;
    motherboard = "amd";
  };
  users.groups.hardware-control = {};

  # OpenTabletDriver. NixOS's module blacklists the `wacom` kernel module, but
  # `hid_generic` still claims Wacom tablets and creates competing input
  # devices, which makes input draggy or duplicated. OTD reads the tablet
  # directly via hidraw, so the kernel's device is only interference.
  hardware.opentabletdriver = {
    enable = true;
    daemon.enable = true;
  };

  services.udev.extraRules = ''
    # uinput must be writable by the input group for Steam Input to create virtual devices.
    KERNEL=="uinput", GROUP="input", MODE="0660"
    KERNEL=="ntsync", MODE="0644"
    # Hide the kernel's raw Wacom device from libinput; OTD's virtual tablet replaces it.
    SUBSYSTEM=="input", ATTRS{idVendor}=="056a", ENV{LIBINPUT_IGNORE_DEVICE}="1"
  '';

  # libinput smooths tablet tool motion by default, which adds drag on top
  # of OTD's own (optional) filters. libinput only reads overrides from
  # /etc/libinput, so this can't live in the user's ~/.config.
  environment.etc."libinput/local-overrides.quirks".text = ''
    [OpenTabletDriver Virtual Tablet]
    MatchName=OpenTabletDriver*
    AttrTabletSmoothing=0
  '';

  # ---------------------------------------------------------------------------
  # Desktop services
  # ---------------------------------------------------------------------------

  services.flatpak.enable = true;

  # nix-flatpak's generated service only has After=multi-user.target and fails
  # on first boot attempt because DNS isn't available yet. Wait for
  # network-online.target so the flathub remote lookup succeeds on first try.
  systemd.services.flatpak-managed-install = {
    wants = ["network-online.target"];
    after = ["network-online.target"];
  };

  services = {
    upower.enable = true;
    gnome.gnome-keyring.enable = true;
  };

  # Geist must be a system-level font so Flatpak exposes it via
  # /run/host/fonts; home-manager fonts live in the Nix store and aren't
  # reachable inside the sandbox.
  fonts.packages = [pkgs.geist-font];

  environment.systemPackages = [pkgs.nix-your-shell];
}

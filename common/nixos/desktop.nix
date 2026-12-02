# Every machine with a screen (navi, ciela, mickey): quiet graphical boot,
# NetworkManager and the plain PipeWire stack.
{config, ...}: {
  boot = {
    plymouth = {
      enable = true;
      theme = "bgrt"; # Manufacturer logo with a spinner
    };
    consoleLogLevel = 0; # Hide kernel output during boot
    # `loglevel` is intentionally absent: consoleLogLevel = 0 above already
    # appends loglevel=0, and the kernel honours the last one on the cmdline.
    kernelParams = [
      "quiet"
      "splash"
      "rd.systemd.show_status=false"
      "rd.udev.log_level=3"
      "udev.log_priority=3"
    ];
  };

  networking.networkmanager = {
    enable = true;
    dns = "systemd-resolved";
  };

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # JACK clients are opt-in per app: `pw-jack <app>`. The global
  # `services.pipewire.jack.enable` is deprecated (it puts PipeWire's
  # libjack on everyone's LD_LIBRARY_PATH).
  environment.systemPackages = [config.services.pipewire.package.jack];
}

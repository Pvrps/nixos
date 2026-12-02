# scrcpy — mirror and control an Android device (phone, tablet, Android TV)
# over USB or TCP/IP.
#
# Two things here are not obvious:
#
#   1. `android-tools` is listed explicitly even though pkgs.scrcpy already
#      wrapProgram's adb onto its own PATH. That wrapper is private to the
#      scrcpy binary, so without this there is no `adb` in the shell for the
#      connect / devices / disconnect cycle that wireless use inevitably needs.
#
#   2. `.android` must be persisted. It holds adbkey/adbkey.pub, the keypair the
#      device authorises once via its on-screen "Allow debugging?" prompt. It
#      lives outside the persisted .config/.local, so on a tmpfs home it is lost
#      every reboot and the device re-prompts — and for a TV that means walking
#      to it with a remote each time.
#
# `scrcpy-wireless` connects to the downstairs TCL Google TV by default. It
# sits on the 10.0.20.0/24 VLAN, reachable from here but not on this L2
# segment, so it must be an IP: adb's mDNS discovery is multicast and does not
# cross the subnet boundary.
{pkgs, ...}: let
  # Wireless helper: adb reaches network devices only after an explicit
  # `adb connect`, and a device that dropped the connection lingers as
  # "offline" instead of reconnecting. Both are papered over here so the common
  # case is one command.
  scrcpy-wireless = pkgs.writeShellApplication {
    name = "scrcpy-wireless";
    runtimeInputs = [pkgs.android-tools pkgs.scrcpy pkgs.coreutils pkgs.gnugrep];
    text = builtins.readFile ./scripts/scrcpy-wireless.sh;
  };
in {
  home.packages = [
    pkgs.scrcpy
    pkgs.android-tools
    scrcpy-wireless
  ];

  # adbkey/adbkey.pub — see the header note.
  home.persistence."/persist".directories = [".android"];
}

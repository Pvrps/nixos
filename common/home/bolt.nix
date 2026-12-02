# Bolt launcher for RuneScape (Jagex Launcher + RuneLite) via Flatpak.
{
  pkgs,
  lib,
  config,
  ...
}: let
  # Bolt's own settings file. It lives inside the Flatpak per-app tree, which
  # is persisted wholesale via the ".var" entry in desktop.nix, so nothing
  # extra is needed to survive a reboot.
  launcherJson = "$HOME/.var/app/com.adamcake.Bolt/config/bolt-launcher/launcher.json";

  # Force the RS3 client's OpenGL onto zink (GL-on-Vulkan) instead of NVIDIA's
  # native GL driver.  Under XWayland the NVIDIA GLX/EGL path mishandles the
  # client's context, and zink — layered on top of the same NVIDIA Vulkan
  # driver — renders correctly with no measurable loss.
  #
  #   MESA_LOADER_DRIVER_OVERRIDE=zink   pick the zink gallium driver
  #   GALLIUM_DRIVER=zink                ...and again for the gallium loader
  #   __GLX_VENDOR_LIBRARY_NAME=mesa     override the system-wide "nvidia"
  #                                      value set in common/nixos/nvidia.nix
  #                                      so GLVND dispatches to Mesa, not to
  #                                      NVIDIA's own GLX vendor library
  #   LIBGL_KOPPER_DRI2=1                use the DRI2 path in kopper (zink's
  #                                      window-system integration); DRI3 under
  #                                      XWayland produces a black viewport
  # Only correct on NVIDIA: on AMD/Intel the native Mesa driver is already in
  # use and forcing zink would be a pure regression. Both users of this file
  # are on NVIDIA under Wayland.
  zinkLaunchCommand =
    "/usr/bin/env MESA_LOADER_DRIVER_OVERRIDE=zink "
    + "__GLX_VENDOR_LIBRARY_NAME=mesa GALLIUM_DRIVER=zink LIBGL_KOPPER_DRI2=1 %command%";

  # Bash function reporting whether Resizable BAR (AMD: Smart Access Memory)
  # is active on the NVIDIA GPU. ReBAR is firmware and runtime state,
  # invisible during evaluation, so it has to be probed at activation time.
  #
  # The probe reads BAR1 — the second entry of a device's sysfs `resource`
  # file, formatted as "<start> <end> <flags>" in 0x literals. Without ReBAR
  # that BAR is pinned to exactly 256 MiB; with ReBAR it grows to roughly the
  # full VRAM size, so "larger than 256 MiB" is the test.
  hasResizableBar = ''
    hasResizableBar() {
      local dev line start end
      for dev in /sys/bus/pci/devices/*; do
        [ -r "$dev/vendor" ] && [ -r "$dev/class" ] && [ -r "$dev/resource" ] || continue
        [ "$(< "$dev/vendor")" = "0x10de" ] || continue
        # 0x0300 VGA controller, 0x0302 3D controller (hybrid graphics)
        case "$(< "$dev/class")" in
          0x0300* | 0x0302*) ;;
          *) continue ;;
        esac
        { read -r _; read -r line; } < "$dev/resource"
        start=''${line%% *}
        end=''${line#* }
        end=''${end%% *}
        # bash reads the 0x prefixes; unused BARs read as 0 0, giving size 1.
        if [ "$((end - start + 1))" -gt $((256 * 1024 * 1024)) ]; then
          return 0
        fi
      done
      return 1
    }
  '';
in {
  imports = [./flatpak.nix];

  services.flatpak.packages = ["com.adamcake.Bolt"];

  # Java AWT/Swing fixes for Wayland compositors:
  #
  # _JAVA_AWT_WM_NONREPARENTING=1 — tells AWT that the window manager does
  #   not reparent windows (neither Xwayland WM does), so Java correctly
  #   tracks its own window bounds and responds to resize events.  Without
  #   this the game viewport stays at its initial small size and the rest of
  #   the window fills with black bars.  AWT reads it as an *environment
  #   variable* (a -D system property has no effect).
  #
  # sun.java2d.uiScale=2 — Xwayland apps see the outputs' physical
  #   resolution unscaled (niri via xwayland-satellite), so Java scales its
  #   UI itself to stay readable on the 1.5x-scaled HiDPI outputs.
  #
  # sun.java2d.opengl=false — disables the Java2D OpenGL pipeline.  When
  #   XWayland resizes a window the OpenGL context retains its old dimensions
  #   and tiles/repeats the stale framebuffer, producing a "split" or
  #   duplicated view of the RuneLite UI after any resize event.
  #
  # sun.java2d.xrender=false — disables the Java2D XRender (hardware)
  #   pipeline.  After disabling OpenGL, Java2D falls back to XRender, which
  #   has the same stale-surface problem when RuneLite's Swing layout changes
  #   size (e.g. opening/closing the sidebar panel).  Disabling XRender forces
  #   fully software-rendered Java2D painting, which correctly repaints after
  #   every layout change.  RuneLite's in-game rendering uses LWJGL directly
  #   and is unaffected by either flag.
  #
  # Xcursor theme env vars + filesystem access inside the Flatpak sandbox:
  #
  # Java AWT's Cursor.getPredefinedCursor(CROSSHAIR_CURSOR) calls
  # XCreateFontCursor() which returns an ugly core-font bitmap on its own.
  # However, XWayland intercepts the resulting XDefineCursor(), maps the
  # shape (XC_crosshair) back to the cursor name "crosshair", and loads
  # the themed cursor via libXcursor — *if* the theme files are reachable.
  #
  # Without these overrides the sandbox can't follow the symlinks that
  # home-manager puts in ~/.icons/Bibata-Modern-Classic → /nix/store/…,
  # so XWayland falls back to the un-themed core font cursor.
  xdg.dataFile."flatpak/overrides/com.adamcake.Bolt".text = ''
    [Environment]
    JAVA_TOOL_OPTIONS=-Dsun.java2d.uiScale=2 -Dsun.java2d.opengl=false -Dsun.java2d.xrender=false
    _JAVA_AWT_WM_NONREPARENTING=1
    XCURSOR_THEME=${config.stylix.cursor.name}
    XCURSOR_SIZE=${toString config.stylix.cursor.size}
    XCURSOR_PATH=${config.stylix.cursor.package}/share/icons

    [Context]
    filesystems=${config.stylix.cursor.package}/share/icons/${config.stylix.cursor.name}:ro
  '';

  # launcher.json cannot be a home-manager-managed file: it is a store
  # symlink (read-only) while Bolt rewrites it on every settings change, and
  # it also carries state Bolt owns — selected game/client, account ids, UI
  # toggles.  So we merge the single key we care about into the live file.
  #
  # `rs_launch_command` is the only launch hook Bolt scopes to RS3
  # specifically; RuneLite, OSRS and HDOS have their own keys, which are left
  # alone.  A Flatpak `[Environment]` override would apply to the whole
  # sandbox (and so to the launcher UI and every other client).
  home.activation.boltRs3LaunchCommand = lib.hm.dag.entryAfter ["writeBoundary"] ''
    cfg_file="${launcherJson}"
    want=${lib.escapeShellArg (builtins.toJSON zinkLaunchCommand)}

    # Write $1 (a JSON value) to .rs_launch_command, leaving every other key
    # alone. Creating the file with only this key is fine: Bolt fills in
    # defaults for absent keys, so RS3 is correct on the very first launch.
    boltSetRsLaunchCommand() {
      mkdir -p "$(dirname "$cfg_file")"
      local tmp="$cfg_file.tmp"
      if [ -f "$cfg_file" ]; then
        ${pkgs.jq}/bin/jq --argjson v "$1" '.rs_launch_command = $v' "$cfg_file" > "$tmp"
      else
        ${pkgs.jq}/bin/jq -n --argjson v "$1" '{rs_launch_command: $v}' > "$tmp"
      fi
      mv "$tmp" "$cfg_file"
    }

    boltRsLaunchCommandIs() {
      [ -f "$cfg_file" ] \
        && ${pkgs.jq}/bin/jq -e --argjson v "$1" '.rs_launch_command == $v' "$cfg_file" > /dev/null
    }

    # Without Resizable BAR the NVIDIA driver exposes only a 256 MiB
    # DEVICE_LOCAL|HOST_VISIBLE heap, and that heap is exactly what zink
    # streams its buffer uploads through; once it is exhausted zink spills to
    # non-device-local memory and the RS3 client runs far worse than it would
    # on NVIDIA's native GL driver.  So the override is worth applying only
    # when ReBAR is actually on — which is runtime state, hence a probe here
    # rather than a condition on the option default.
    ${hasResizableBar}

    if [[ -v DRY_RUN ]]; then
      echo "would ensure rs_launch_command in $cfg_file"
    elif ! hasResizableBar; then
      # Never apply without ReBAR, and revert the value if we are the ones
      # who wrote it (e.g. ReBAR was since turned off in firmware).  A
      # command set by hand in Bolt's UI is not ours to touch.
      if boltRsLaunchCommandIs "$want"; then
        boltSetRsLaunchCommand null
        echo "Bolt: Resizable BAR is off — reverted the zink rs_launch_command for RS3"
      else
        echo "Bolt: Resizable BAR is off — not applying the zink rs_launch_command for RS3"
      fi
    elif boltRsLaunchCommandIs "$want"; then
      : # already correct — leave Bolt's file alone so rebuilds are a no-op
    else
      boltSetRsLaunchCommand "$want"
      echo "Bolt: set rs_launch_command in $cfg_file"
    fi

    unset -f boltSetRsLaunchCommand boltRsLaunchCommandIs hasResizableBar
  '';

  home.persistence."/persist".directories = [".runelite"];
}

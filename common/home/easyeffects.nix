# EasyEffects mic processing with a mutable preset.
#
# The preset is edited in the EasyEffects GUI, so it cannot be a read-only
# store file. It lives in this repo next to the user's config
# (hosts/<host>/users/<user>/files/blue_yeti.json), is copied into place once,
# and `micsave` commits GUI changes back to the repo.
{
  config,
  pkgs,
  lib,
  osConfig,
  ...
}: let
  preset = "blue_yeti";
  repo = "/persist/etc/nixos";
  # A string, not a Nix path: the live repo file is used (and stays writable)
  # instead of a store copy.
  presetSource = "${repo}/hosts/${osConfig.networking.hostName}/users/${config.home.username}/files/${preset}.json";

  # Diffs the live preset against the copy in this repo and commits it back.
  micsave = pkgs.writeShellApplication {
    name = "micsave";
    runtimeInputs = with pkgs; [libnotify git delta jq coreutils];
    text =
      ''
        CONFIG_DIR="${repo}"
        GIT_PRESET_PATH="${presetSource}"
        LIVE_PRESET="$HOME/.local/share/easyeffects/input/${preset}.json"
      ''
      + builtins.readFile ./micsave.sh;
  };
in {
  services.easyeffects = {
    enable = true;
    inherit preset;
  };

  home.packages = [pkgs.easyeffects micsave];

  # DeepFilterNet's worker runs as a plain SCHED_OTHER thread; under
  # full CPU load (e.g. Overwatch) it falls behind realtime (RTF > 1)
  # and the whole graph crackles. A negative nice keeps it scheduled
  # ahead of game threads. Requires the RLIMIT_NICE bump granted by
  # security.pam.loginLimits in common/nixos/gaming.nix.
  systemd.user.services.easyeffects.Service.Nice = -11;

  home.activation.linkEasyEffectsPreset = lib.hm.dag.entryAfter ["writeBoundary"] ''
    PRESET_DIR="$HOME/.local/share/easyeffects/input"
    PRESET_FILE="$PRESET_DIR/${preset}.json"
    PRESET_SOURCE="${presetSource}"

    mkdir -p "$PRESET_DIR"

    if [ ! -e "$PRESET_FILE" ]; then
      # First install: no live file yet, just copy from Nix store
      cp "$PRESET_SOURCE" "$PRESET_FILE"
      chmod 644 "$PRESET_FILE"
      echo "EasyEffects preset installed: $PRESET_FILE"
    else
      # Live file exists as a real file: compare hashes to detect local edits
      LIVE_HASH=$(sha256sum "$PRESET_FILE"); LIVE_HASH=''${LIVE_HASH%% *}
      STORE_HASH=$(sha256sum "$PRESET_SOURCE"); STORE_HASH=''${STORE_HASH%% *}

      if [ "$LIVE_HASH" = "$STORE_HASH" ]; then
        # No local edits: preset is already up to date, nothing to do
        echo "EasyEffects preset up to date."
      else
        # Local edits detected: leave the live file alone
        echo "EasyEffects preset has local changes — skipping update. Run micsave to commit them."
      fi
    fi
  '';
}

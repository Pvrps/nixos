# List all available commands
default:
    @just --list

# Update flake inputs and the pinned OpenCode MCP tools
update:
    nix flake update
    nix shell nixpkgs#nodejs nixpkgs#prefetch-npm-deps -c scripts/update-opencode-tools

#   just secrets                               → hosts/<this host>/secrets.yaml
#   just secrets containers/secrets            → hosts/<this host>/containers/secrets.yaml
#   just secrets secrets windwaker             → another host's file
#   just secrets secrets windwaker /path/key   → with another age key (e.g. from a live USB)
[doc("Edit a sops-encrypted secrets file (run on the host that owns it)")]
secrets secretsfile="secrets" host=`hostname` keyfile="/persist/system/sops/age/keys.txt":
    @sudo SOPS_AGE_KEY_FILE={{ keyfile }} nix --extra-experimental-features "nix-command flakes" run nixpkgs#sops -- hosts/{{ host }}/{{ secretsfile }}.yaml

#   just verify            → working tree vs HEAD
#   just verify --diff     → also list what differs
#   just verify main~1     → against another commit
[doc("Show which hosts a change affects, without building")]
verify *args:
    @scripts/verify {{ args }}

# Build and set the new configuration for the next boot
boot host=`hostname`:
    nh os boot . -H {{ host }}

# Build and switch to the new configuration
switch host=`hostname`:
    nh os switch . -H {{ host }}
    @{{ just_executable() }} reactivate

# home-manager activation lives entirely in home-manager-<user>.service, and
# switch-to-configuration only restarts a unit whose *unit file* changed. That
# file embeds the generation store path, so when the home-manager closure is
# unchanged the unit is left alone and no activation script runs — silently
# skipping the ones that reconcile app-owned files (bolt, easyeffects,
# rustdesk, obs, osu). Restarting the unit is the only way to force them.
#
# Running this from a logged-in session is also strictly better than the
# activation that happens at boot: hm-setup-env imports DBUS_SESSION_BUS_ADDRESS,
# DISPLAY, WAYLAND_DISPLAY and XDG_RUNTIME_DIR from the live session, so
# reloadSystemd actually reloads user units instead of logging
# "User systemd daemon not running. Skipping reload."
[doc("Re-run home-manager activation, even when nothing has changed")]
reactivate user=`whoami`:
    sudo systemctl restart home-manager-{{ user }}.service
    @journalctl _SYSTEMD_INVOCATION_ID="$(systemctl show -p InvocationID --value home-manager-{{ user }}.service)" --no-pager -o cat

# Dry build the configuration without switching
build host=`hostname`:
    nh os build . -H {{ host }}

# Analyze build errors with full trace and formatted output
analyze host=`hostname`:
    @scripts/analyze {{ host }}

# Shows a size overview of /persist, lets you pick which folders over the
# threshold to keep, then writes <dest>/<host>-backup.tar.zst.age.
# install.sh finds and restores it automatically.
#   just backup /run/media/purps/External          → leave out folders >= 50G
#   just backup /run/media/purps/External 20G      → custom threshold
[doc("Back up /persist to an external drive (restored by install.sh)")]
backup dest threshold="50G":
    nix shell nixpkgs#age nixpkgs#zstd nixpkgs#pv nixpkgs#gum nixpkgs#gawk nixpkgs#btrfs-progs -c scripts/backup "{{ dest }}" "{{ threshold }}"

# Delete old generations and perform garbage collection
cleanup:
    nh clean all -k 3

# Get the sha256 SRI hash for a given URL (useful for pkgs.fetchurl)
hash url:
    @nix store prefetch-file --json "{{ url }}" | nix run nixpkgs#jq -- -r .hash

# How the pinned urayde/niri tearing fork compares to upstream niri: commits
# the fork adds, how far its base lags upstream main, and the rev in flake.lock
# (bumped by the nightly `flake update`).
[doc("Show how current the niri tearing fork is versus upstream")]
niri-fork-status:
    #!/usr/bin/env bash
    set -euo pipefail
    jq() { nix run nixpkgs#jq -- "$@"; }
    locked=$(jq -r '.nodes["niri-tearing"].locked | "\(.rev[0:9]) (\(.lastModified | todate))"' flake.lock)
    echo "flake.lock pin : $locked"
    curl -fsSL "https://api.github.com/repos/niri-wm/niri/compare/main...urayde:niri:main" \
      | jq -r '"fork vs upstream main: \(.ahead_by) ahead, \(.behind_by) behind",
               "fork base      : \(.merge_base_commit.commit.committer.date) \(.merge_base_commit.commit.message | split("\n")[0])",
               "fork head      : \(.commits[-1].sha[0:9]) \(.commits[-1].commit.committer.date)"'
    if command -v niri >/dev/null; then echo "running niri   : $(niri --version)"; fi

# Format Nix/Shell/YAML/JSON/Markdown files
format:
    nix fmt

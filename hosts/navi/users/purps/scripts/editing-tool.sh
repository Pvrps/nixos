set -uo pipefail

LOSSLESSCUT_TMP="${XDG_RUNTIME_DIR:-/tmp}/losslesscut-tmp"

# noctalia annotate only accepts a path on disk (no stdin), and
# owns save/copy/notify itself once the editor opens.
NOCTALIA_EDIT_SCRATCH="${XDG_RUNTIME_DIR:-/tmp}/noctalia-clipboard-edit.png"

annotate_image() {
  local input="$1"
  noctalia msg annotate "$input"
}

process_video() {
  local input="$1"
  # shellcheck disable=SC2086
  losslesscut --config-dir "$LOSSLESSCUT_TMP" --settings-json '{"autoSaveProjectFile":false}' -- "$input"
}

IMAGE_EXT="png jpg jpeg gif webp"
VIDEO_EXT="mp4 webm mkv mov avi"

if wl-paste --type image/png >/dev/null 2>&1; then
  wl-paste --type image/png >"$NOCTALIA_EDIT_SCRATCH"
  annotate_image "$NOCTALIA_EDIT_SCRATCH"

  exit 0
fi

CLIPBOARD_TEXT=$(wl-paste --type text/plain 2>/dev/null || true)

if [[ -n "$CLIPBOARD_TEXT" ]]; then
  if [[ -f "$CLIPBOARD_TEXT" ]]; then
    ext="${CLIPBOARD_TEXT##*.}"
    for e in $IMAGE_EXT; do
      if [[ "$ext" == "$e" ]]; then
        annotate_image "$CLIPBOARD_TEXT"
        exit 0
      fi
    done
    for e in $VIDEO_EXT; do
      if [[ "$ext" == "$e" ]]; then
        process_video "$CLIPBOARD_TEXT"
        exit 0
      fi
    done
  fi
fi

notify-send "Nothing to edit" "No image or video in clipboard"

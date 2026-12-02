UA="Mozilla/5.0 (X11; Linux x86_64; rv:125.0) Gecko/20100101 Firefox/125.0"

usage() {
  echo "Usage: abd <url> [output.m4b]"
  echo ""
  echo "Audiobook Downloader - download and convert an audiobook to M4B."
  echo ""
  echo "Supported sites:"
  echo "  goldenaudiobooks.com"
  echo ""
  echo "Arguments:"
  echo "  url         Page URL of the audiobook"
  echo "  output.m4b  Output file (default: derived from page title)"
  exit 1
}

[[ $# -ge 1 ]] || usage
PAGE_URL="$1"
OUTPUT_ARG="${2:-}"

# ── site dispatcher ────────────────────────────────────────────────────────
case "$PAGE_URL" in
*goldenaudiobooks.com*)
  SITE="goldenaudiobooks"
  ;;
*)
  echo "Error: unsupported site: $PAGE_URL"
  echo "Supported: goldenaudiobooks.com"
  exit 1
  ;;
esac

# ── fetch page HTML ────────────────────────────────────────────────────────
echo "Fetching page: $PAGE_URL"
HTML=$(curl -sS --fail --max-time 30 -H "User-Agent: $UA" "$PAGE_URL")

# ── extract MP3 URLs and title ─────────────────────────────────────────────
EXTRACTED=$(echo "$HTML" | python3 "$EXTRACTOR" "$SITE")

TITLE=$(echo "$EXTRACTED" | grep '^TITLE=' | head -1 | cut -d= -f2-)
mapfile -t MP3S < <(echo "$EXTRACTED" | grep '^MP3=' | sed 's/^MP3=//')

COUNT="${#MP3S[@]}"
if [[ "$COUNT" -eq 0 ]]; then
  echo "Error: no MP3 URLs found on page"
  exit 1
fi

echo "Found $COUNT MP3 file(s)  [title: ${TITLE:-unknown}]"

# ── determine output filename ──────────────────────────────────────────────
if [[ -n "$OUTPUT_ARG" ]]; then
  FINAL_OUTPUT="$OUTPUT_ARG"
elif [[ -n "$TITLE" ]]; then
  SAFE_TITLE=$(echo "$TITLE" | tr -d '/:*?"<>\\|' | tr ' ' '_')
  FINAL_OUTPUT="${SAFE_TITLE}.m4b"
else
  FINAL_OUTPUT="audiobook.m4b"
fi

# ── work directory ─────────────────────────────────────────────────────────
WORKDIR=$(mktemp -d --suffix=_abd)
trap 'rm -rf "$WORKDIR"' EXIT
echo "Working in $WORKDIR"

# ── download MP3s ──────────────────────────────────────────────────────────
MAX_PARALLEL=4
echo "Downloading $COUNT files ($MAX_PARALLEL at a time)..."
IDX=0
RUNNING=0
for URL in "${MP3S[@]}"; do
  IDX=$((IDX + 1))
  PADDED=$(printf '%04d' "$IDX")
  DEST="$WORKDIR/${PADDED}.mp3"
  echo "  [$IDX/$COUNT] $URL"
  curl -sS --fail --max-time 300 --retry 3 --retry-delay 2 \
    -H "User-Agent: $UA" \
    -o "$DEST" "$URL" &
  RUNNING=$((RUNNING + 1))
  if [[ "$RUNNING" -ge "$MAX_PARALLEL" ]]; then
    wait -n 2>/dev/null || wait
    RUNNING=$((RUNNING - 1))
  fi
done
wait || {
  echo "Error: one or more downloads failed"
  exit 1
}

# ── concatenate into a single MP3 ─────────────────────────────────────────
if [[ "$COUNT" -eq 1 ]]; then
  MERGED="$WORKDIR/0001.mp3"
else
  echo "Concatenating $COUNT files..."
  CONCAT_LIST="$WORKDIR/concat.txt"
  for F in "$WORKDIR"/*.mp3; do
    printf 'file %s\n' "$F" >>"$CONCAT_LIST"
  done
  MERGED="$WORKDIR/merged.mp3"
  ffmpeg -y -f concat -safe 0 -i "$CONCAT_LIST" \
    -c copy "$MERGED" -v error -nostats
fi

# ── convert to M4B via 2m4b ───────────────────────────────────────────────
echo "Converting to M4B: $FINAL_OUTPUT"
2m4b "$MERGED" "$FINAL_OUTPUT"

echo ""
echo "Done: $FINAL_OUTPUT"

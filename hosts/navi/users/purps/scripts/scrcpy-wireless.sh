addr=10.0.20.155:5555

# A leading '-' means it is a scrcpy flag, not an address, so the default
# still applies: `scrcpy-wireless --fullscreen` must keep working.
if [ $# -gt 0 ]; then
  case "$1" in
  -*) ;;
  *)
    addr="$1"
    shift
    ;;
  esac
fi

if [ -z "$addr" ]; then
  echo "usage: scrcpy-wireless [host[:port]] [scrcpy args...]" >&2
  echo "no address given and no default address is configured" >&2
  exit 1
fi

# Bare host: adb needs an explicit port, it does not assume 5555.
case "$addr" in
*:*) ;;
*) addr="$addr:5555" ;;
esac

# Clear a stale "offline" entry first, otherwise connect is a no-op and
# scrcpy then fails against a dead socket.
# Braces are required: shellcheck reads a bare $addr[ as an array index.
if adb devices | grep -q "^${addr}[[:space:]]*offline"; then
  adb disconnect "$addr" >/dev/null 2>&1 || true
fi

# adb connect exits 0 even when it failed, so match on the message.
out=$(adb connect "$addr" 2>&1) || true
printf '%s\n' "$out"
case "$out" in
*"connected to"*) ;;
*)
  echo "scrcpy-wireless: could not reach $addr" >&2
  echo "check the device is powered on and has wireless/network debugging enabled" >&2
  exit 1
  ;;
esac

# A new key must be accepted on the device before the state leaves
# "unauthorized"; say so rather than letting scrcpy fail opaquely.
state=""
warned=0
for _ in $(seq 1 30); do
  state=$(adb -s "$addr" get-state 2>/dev/null || true)
  [ "$state" = "device" ] && break
  if [ "$state" = "unauthorized" ] && [ "$warned" -eq 0 ]; then
    warned=1
    echo "scrcpy-wireless: accept the debugging prompt on the device to continue..." >&2
  fi
  sleep 1
done

if [ "$state" != "device" ]; then
  echo "scrcpy-wireless: $addr never became ready (state: ${state:-unknown})" >&2
  exit 1
fi

exec scrcpy -s "$addr" '--max-size=1280' '--video-bit-rate=8M' "$@"

#!/usr/bin/env bash
# Runs an app that integrates ScreenshotGenerator in the iOS Simulator, waits until every
# screenshot is written, stops the app and verifies the output.
#
# Usage:
#   Scripts/generate-screenshots.sh --bundle-id com.example.MyApp [options]
#
# Options:
#   --bundle-id ID   Bundle identifier of the app (required).
#   --app PATH       Built .app to install first (skip if it is already installed).
#   --device NAME    Simulator name or UDID (default: the booted simulator).
#   --out DIR        Output directory (default: ./StoreImages).
#   --replace        Re-render existing files (passes -ReplaceScreenshots).
#   --timeout SEC    Give up after this many seconds (default: 1200).
#   --no-verify      Skip Scripts/verify-store-images.sh afterwards.
#
# The app must be a Debug build: ScreenshotApp.root only reacts to -GenerateScreenshots in DEBUG.
# Exit code: 0 when generation and verification pass, 1 otherwise.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BUNDLE_ID=""
APP_PATH=""
DEVICE=""
OUT_DIR="$(pwd)/StoreImages"
REPLACE=0
TIMEOUT=1200
VERIFY=1

usage() { sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --bundle-id) BUNDLE_ID="$2"; shift 2 ;;
    --app) APP_PATH="$2"; shift 2 ;;
    --device) DEVICE="$2"; shift 2 ;;
    --out) OUT_DIR="$2"; shift 2 ;;
    --replace) REPLACE=1; shift ;;
    --timeout) TIMEOUT="$2"; shift 2 ;;
    --no-verify) VERIFY=0; shift ;;
    -h|--help) usage 0 ;;
    *) echo "Unknown option: $1" >&2; usage 1 ;;
  esac
done

[[ -n "$BUNDLE_ID" ]] || { echo "--bundle-id is required." >&2; usage 1; }

if [[ -z "$DEVICE" ]]; then
  DEVICE="$(xcrun simctl list devices booted | awk -F '[()]' '/Booted/ {print $2; exit}')"
  [[ -n "$DEVICE" ]] || { echo "No booted simulator. Boot one or pass --device." >&2; exit 1; }
else
  xcrun simctl boot "$DEVICE" 2>/dev/null || true
fi

mkdir -p "$OUT_DIR"
OUT_DIR="$(cd "$OUT_DIR" && pwd)"

if [[ -n "$APP_PATH" ]]; then
  echo "Installing $APP_PATH on $DEVICE"
  xcrun simctl install "$DEVICE" "$APP_PATH"
fi

LAUNCH_ARGS=(-GenerateScreenshots)
[[ "$REPLACE" -eq 1 ]] && LAUNCH_ARGS+=(-ReplaceScreenshots)

LOG="$(mktemp -t screenshot-generator)"
cleanup() {
  [[ -n "${LAUNCH_PID:-}" ]] && kill "$LAUNCH_PID" 2>/dev/null || true
  xcrun simctl terminate "$DEVICE" "$BUNDLE_ID" 2>/dev/null || true
}
trap cleanup EXIT

echo "Generating screenshots into $OUT_DIR (log: $LOG)"
# The simulator shares the host file system, so the app writes straight into OUT_DIR.
SIMCTL_CHILD_SCREENSHOT_OUTPUT_DIR="$OUT_DIR" \
  xcrun simctl launch --console-pty --terminate-running-process \
  "$DEVICE" "$BUNDLE_ID" "${LAUNCH_ARGS[@]}" >"$LOG" 2>&1 &
LAUNCH_PID=$!

# ScreenshotGenerator prints "Screenshot validation: ..." once it has written every file.
DONE_MARKER="Screenshot validation:"
elapsed=0
until grep -q "$DONE_MARKER" "$LOG"; do
  if ! kill -0 "$LAUNCH_PID" 2>/dev/null; then
    echo "The app exited before generation finished. Log:" >&2
    cat "$LOG" >&2
    exit 1
  fi
  if [[ "$elapsed" -ge "$TIMEOUT" ]]; then
    echo "Timed out after ${TIMEOUT}s. Log: $LOG" >&2
    echo "No completion line seen. Is it a Debug build whose root view uses ScreenshotApp.root?" >&2
    exit 1
  fi
  sleep 1
  elapsed=$((elapsed + 1))
done
sleep 1 # let the issue list after the marker reach the log

generated=$(grep -c 'Generated: ' "$LOG" || true)
skipped=$(grep -c 'Skipped (exists): ' "$LOG" || true)
echo "Generated $generated, skipped $skipped (${elapsed}s)."

status=0
if grep -q "$DONE_MARKER .*issue(s)" "$LOG"; then
  sed -n "/$DONE_MARKER/,\$p" "$LOG" >&2
  status=1
fi

if [[ "$VERIFY" -eq 1 ]]; then
  "$SCRIPT_DIR/verify-store-images.sh" "$OUT_DIR" || status=1
fi

exit "$status"

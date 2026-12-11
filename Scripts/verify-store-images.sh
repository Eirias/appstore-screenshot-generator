#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
STORE_DIR="${1:-$PROJECT_DIR/StoreImages}"

failures=0

check_folder() {
  local folder="$1"
  local expected="$2"
  local dir="$STORE_DIR/$folder"

  if [[ ! -d "$dir" ]]; then
    echo "WARN missing folder: $folder"
    return
  fi

  local count=0
  while IFS= read -r -d '' png; do
    local width height hasAlpha space actual
    width=$(sips -g pixelWidth "$png" 2>/dev/null | awk '/pixelWidth/ {print $2}')
    height=$(sips -g pixelHeight "$png" 2>/dev/null | awk '/pixelHeight/ {print $2}')
    hasAlpha=$(sips -g hasAlpha "$png" 2>/dev/null | awk '/hasAlpha/ {print $2}')
    space=$(sips -g space "$png" 2>/dev/null | awk '/space/ {print $2}')
    actual="${width}x${height}"

    if [[ "$actual" != "$expected" ]]; then
      echo "FAIL size  $png (got $actual, want $expected)"
      failures=$((failures + 1))
    fi
    if [[ "$hasAlpha" != "no" ]]; then
      echo "FAIL alpha  $png (hasAlpha=$hasAlpha)"
      failures=$((failures + 1))
    fi
    if [[ "$space" != "RGB" ]]; then
      echo "FAIL color  $png (space=$space)"
      failures=$((failures + 1))
    fi
    count=$((count + 1))
  done < <(find "$dir" -maxdepth 1 \( -name '*.jpg' -o -name '*.jpeg' -o -name '*.png' \) -print0)

  echo "OK  checked $count file(s) in $folder (expected $expected, RGB, no alpha)"
}

echo "Verifying App Store screenshots in $STORE_DIR"
echo

check_folder "iPhone/6.3" "1206x2622"
check_folder "iPhone/Duo-folded" "1398x2034"
check_folder "iPhone/Duo-unfolded" "2007x2853"
check_folder "iPad/13" "2752x2064"
[[ -d "$STORE_DIR/Watch" ]] && check_folder "Watch" "422x514"

legacy_count=$(find "$STORE_DIR/iPhone" -maxdepth 1 -name '*.png' 2>/dev/null | wc -l | tr -d ' ')
if [[ "$legacy_count" != "0" ]]; then
  echo "WARN $legacy_count legacy flat iPhone/*.png file(s) — delete and use iPhone/6.3/ instead."
  failures=$((failures + legacy_count))
fi

echo
if [[ "$failures" -gt 0 ]]; then
  echo "$failures validation error(s)."
  exit 1
fi

echo "All checked screenshots are App Store Connect ready."
echo "Upload StoreImages/iPhone/6.3/ to the 6.3\" Display slot."

#!/usr/bin/env bash
set -euo pipefail
export TMPDIR="$(mktemp -d)"
export LANG=C.UTF-8
export LANGUAGE=en
printf 'synthetic-keyring-password\n' | gnome-keyring-daemon --unlock
"$BINARY" &
probe_pid=$!
trap 'kill "$probe_pid" 2>/dev/null || true; find "$TMPDIR" -name results.log -exec cat {} \;' EXIT

wait_for_result() {
  for attempt in {1..45}; do
    result="$(find "$TMPDIR" -name results.log -print -quit)"
    if [[ -n "$result" ]] && grep -Eq "^(PASS|FAIL) $1 " "$result"; then return; fi
    sleep 1
  done
  echo "Timed out waiting for $1" >&2
  return 1
}

dialog() {
  timeout 30 xdotool search --sync --onlyvisible --name "$1" | tail -n 1
}

save_window="$(dialog 'Save')"
xdotool windowfocus --sync "$save_window" key Return
wait_for_result 'file_selector.save'
open_window="$(dialog 'Open')"
xdotool windowfocus --sync "$open_window" key ctrl+l
xdotool type -- "$(dirname "$result")/quetzia-t007.txt"
xdotool key Return
wait_for_result 'file_selector.open'
cancel_window="$(dialog 'Open')"
xdotool windowfocus --sync "$cancel_window" key Escape
wait_for_result 'url_launcher'
[[ "$(grep -c '^PASS ' "$result")" == 7 ]]

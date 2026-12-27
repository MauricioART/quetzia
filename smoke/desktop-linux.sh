#!/usr/bin/env bash
set -euo pipefail
export TMPDIR="$(mktemp -d)"
export LANG=C.UTF-8
export LANGUAGE=en
export XDG_DATA_HOME="$TMPDIR/data"
export XDG_CONFIG_HOME="$TMPDIR/config"
mkdir -p "$XDG_DATA_HOME/applications" "$XDG_CONFIG_HOME"
cat > "$TMPDIR/browser" <<EOF
#!/usr/bin/env bash
exec google-chrome --no-first-run --no-default-browser-check --user-data-dir="$TMPDIR/chrome" --remote-debugging-port=0 "\$@"
EOF
chmod +x "$TMPDIR/browser"
cat > "$XDG_DATA_HOME/applications/quetzia-test-browser.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Quetzia Test Browser
Exec=$TMPDIR/browser %u
MimeType=x-scheme-handler/http;x-scheme-handler/https;
EOF
xdg-mime default quetzia-test-browser.desktop x-scheme-handler/https
export BROWSER="$TMPDIR/browser"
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
for attempt in {1..40}; do
  if [[ -s "$TMPDIR/chrome/DevToolsActivePort" ]]; then
    port="$(head -n 1 "$TMPDIR/chrome/DevToolsActivePort")"
    if curl -fsS "http://127.0.0.1:$port/json/list" | python3 -c '
import json, sys
pages = json.load(sys.stdin)
assert any(p["type"] == "page" and p["url"] == "https://example.com/" and p["title"] == "Example Domain" for p in pages)
' 2>/dev/null; then
      echo 'PASS browser_loaded https://example.com/ title=Example Domain'
      exit 0
    fi
  fi
  sleep 1
done
echo 'FAIL browser_loaded: Chrome did not report Example Domain' >&2
exit 1

#!/usr/bin/env bash
set -euo pipefail

app="${BINARY%/Contents/MacOS/*}"
probe_dir="$(mktemp -d "${RUNNER_TEMP}/quetzia-t007.XXXXXX")"
log="$probe_dir/desktop.log"
touch "$log"
url=https://example.com/
chrome='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'

# Use an isolated file-based Keychain in this ephemeral runner.
old_default="$(security default-keychain -d user | sed -E 's/^[[:space:]]*"|"$//g')"
keychain_dir="$(dirname "$old_default")"
[[ "$keychain_dir" == */Library/Keychains ]]
keychain="$keychain_dir/quetzia-smoke-$(basename "$probe_dir").keychain-db"
old_list=()
while IFS= read -r entry; do
  [[ -z "$entry" ]] || old_list+=("$entry")
done < <(security list-keychains -d user | sed -E 's/^[[:space:]]*"|"$//g')

cleanup() {
  cat "$log"
  if [[ -n "${chrome_pid:-}" ]]; then kill "$chrome_pid" 2>/dev/null || true; fi
  if [[ -n "$old_default" ]]; then
    security default-keychain -d user -s "$old_default" || true
  fi
  security list-keychains -d user -s "${old_list[@]}" || true
  security delete-keychain "$keychain" || true
}
trap cleanup EXIT
keychain_password="$(openssl rand -hex 24)"
security create-keychain -p "$keychain_password" "$keychain"
security default-keychain -d user -s "$keychain"
security list-keychains -d user -s "$keychain" "${old_list[@]}"
security set-keychain-settings -lut 600 "$keychain"
security unlock-keychain -p "$keychain_password" "$keychain"
security show-keychain-info "$keychain"
unset keychain_password

browser_id="$(swift -e 'import AppKit; let url = URL(string: "https://example.com/")!; print(NSWorkspace.shared.urlForApplication(toOpen: url).flatMap { Bundle(url: $0)?.bundleIdentifier } ?? "unknown")')"
echo "HTTPS handler: $browser_id"

start_chrome() {
  "$chrome" --no-first-run --no-default-browser-check --user-data-dir="$probe_dir/chrome" \
    --remote-debugging-port=0 "$1" >"$probe_dir/chrome.log" 2>&1 &
  chrome_pid=$!
}

chrome_page_loaded() {
  local port_file="$probe_dir/chrome/DevToolsActivePort"
  [[ -s "$port_file" ]] || return 1
  local port
  port="$(head -n 1 "$port_file")"
  curl -fsS --max-time 3 "http://127.0.0.1:$port/json/list" | python3 -c '
import json, sys
assert any(p["type"] == "page" and p["url"] == "https://example.com/" and p["title"] == "Example Domain"
           for p in json.load(sys.stdin))
' 2>/dev/null
}

if [[ "$browser_id" == com.google.Chrome && -x "$chrome" ]]; then
  start_chrome about:blank
  for attempt in {1..20}; do
    [[ ! -s "$probe_dir/chrome/DevToolsActivePort" ]] || break
    sleep 1
  done
fi

if ! open -n --stdout "$log" --stderr "$log" "$app"; then
  log show --last 1m --style compact --predicate 'eventMessage CONTAINS[c] "quetzia_smoke" AND (process == "amfid" OR process == "launchd" OR process == "runningboardd")' | tail -n 35 || true
  exit 1
fi

wait_for_line() {
  for attempt in {1..35}; do
    if grep -Eq "$1" "$log"; then return; fi
    sleep 1
  done
  echo "Timed out waiting for $1" >&2
  return 1
}

panel_button() {
  local button_label="$1"
  local expected_button="$2"
  osascript - "$button_label" "$expected_button" <<'APPLESCRIPT'
on run argv
  set clickedName to item 1 of argv
  set expectedName to item 2 of argv
  tell application "System Events"
    tell process "quetzia_smoke"
      set frontmost to true
      repeat 40 times
        repeat with w in windows
          repeat with s in sheets of w
            if exists button expectedName of s then
              if exists button clickedName of s then
                if enabled of button clickedName of s then
                  click button clickedName of s
                  return clickedName
                end if
              end if
            end if
          end repeat
          if exists button expectedName of w then
            if exists button clickedName of w then
              if enabled of button clickedName of w then
                click button clickedName of w
                return clickedName
              end if
            end if
          end if
        end repeat
        delay 0.5
      end repeat
      error "Panel button unavailable: " & clickedName & " (expected " & expectedName & ")"
    end tell
  end tell
end run
APPLESCRIPT
}

go_to_path() {
  osascript - "$1" "$2" <<'APPLESCRIPT'
on run argv
  tell application "System Events"
    tell process "quetzia_smoke"
      set frontmost to true
      repeat 40 times
        repeat with w in windows
          set panelReady to (exists button (item 2 of argv) of w)
          if not panelReady then
            repeat with s in sheets of w
              if exists button (item 2 of argv) of s then set panelReady to true
            end repeat
          end if
          if panelReady then
            keystroke "g" using {command down, shift down}
            delay 1
            keystroke (item 1 of argv)
            delay 0.5
            key code 36
            return
          end if
        end repeat
        delay 0.5
      end repeat
      error "T007 panel not found: " & item 2 of argv
    end tell
  end tell
end run
APPLESCRIPT
}

wait_for_line '^BEGIN file_selector.save$'
browser_ok=false
for attempt in {1..8}; do
  if [[ -n "${chrome_pid:-}" ]] && chrome_page_loaded; then
    echo "PASS browser_loaded source=default_chrome url=$url title=Example Domain"
    browser_ok=true
    break
  fi
  if [[ "$browser_id" == com.apple.Safari ]] && perl -e 'alarm shift; exec @ARGV' 5 osascript +    -e 'if application "Safari" is running then' +    -e 'tell application "Safari" to repeat with w in windows' +    -e 'repeat with t in tabs of w' +    -e 'if URL of t is "https://example.com/" and name of t is "Example Domain" then return "loaded"' +    -e 'end repeat' -e 'end repeat' -e 'end if' | grep -Fxq loaded; then
    echo "PASS browser_loaded source=default_safari url=$url title=Example Domain"
    browser_ok=true
    break
  fi
  sleep 1
done

fixture="$(sed -n 's/^FIXTURE_DIR //p' "$log" | tail -n 1)"
[[ -n "$fixture" ]]
go_to_path "$fixture" 'T007 Save'
panel_button 'T007 Save' 'T007 Save'
wait_for_line '^(PASS|FAIL) file_selector.save '
sample="$(sed -n 's/^SAMPLE_PATH //p' "$log" | tail -n 1)"
wait_for_line '^BEGIN file_selector.open$'
if [[ -z "$sample" ]]; then
  panel_button Cancel 'T007 Open'
else
  go_to_path "$sample" 'T007 Open'
fi
if ! grep -Eq '^(PASS|FAIL) file_selector.open ' "$log"; then
  panel_button 'T007 Open' 'T007 Open' || grep -q '^PASS file_selector.open ' "$log"
fi
wait_for_line '^(PASS|FAIL) file_selector.open '
wait_for_line '^BEGIN file_selector.cancel$'
panel_button Cancel 'T007 Cancel Probe'
wait_for_line '^PASS file_selector.cancel '
if [[ "$browser_ok" == false && -x "$chrome" && -z "${chrome_pid:-}" ]]; then
  start_chrome "$url"
  for attempt in {1..25}; do
    if chrome_page_loaded; then
      echo "PASS browser_loaded source=independent_chrome url=$url title=Example Domain"
      browser_ok=true
      break
    fi
    sleep 1
  done
fi
if [[ "$browser_ok" == false ]]; then
  echo 'FAIL browser_loaded: Example Domain page not confirmed' >&2
fi
[[ "$browser_ok" == true && "$(grep -c '^PASS ' "$log")" == 7 ]]

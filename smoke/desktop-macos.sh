#!/usr/bin/env bash
set -euo pipefail

app="${BINARY%/Contents/MacOS/*}"
probe_dir="$(mktemp -d "${RUNNER_TEMP}/quetzia-t007.XXXXXX")"
log="$probe_dir/desktop.log"
touch "$log"

# Use an isolated file-based Keychain in this ephemeral runner.
keychain="$probe_dir/smoke.keychain-db"
old_default="$(security default-keychain -d user | sed -E 's/^[[:space:]]*"|"$//g')"
old_list=()
while IFS= read -r entry; do
  [[ -z "$entry" ]] || old_list+=("$entry")
done < <(security list-keychains -d user | sed -E 's/^[[:space:]]*"|"$//g')

cleanup() {
  cat "$log"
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
unset keychain_password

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

wait_for_line '^BEGIN file_selector.save$'
panel_button 'T007 Save' 'T007 Save'
wait_for_line '^PASS file_selector.save '
sample="$(sed -n 's/^SAMPLE_PATH //p' "$log" | tail -n 1)"
[[ -n "$sample" ]]
wait_for_line '^BEGIN file_selector.open$'
osascript - "$sample" <<'APPLESCRIPT'
on run argv
  tell application "System Events"
    tell process "quetzia_smoke"
      set frontmost to true
      repeat 40 times
        repeat with w in windows
          set panelReady to (exists button "T007 Open" of w)
          if not panelReady then
            repeat with s in sheets of w
              if exists button "T007 Open" of s then set panelReady to true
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
      error "T007 Open panel not found"
    end tell
  end tell
end run
APPLESCRIPT
if ! grep -Eq '^(PASS|FAIL) file_selector.open ' "$log"; then
  panel_button 'T007 Open' 'T007 Open' || grep -q '^PASS file_selector.open ' "$log"
fi
wait_for_line '^PASS file_selector.open '
wait_for_line '^BEGIN file_selector.cancel$'
panel_button Cancel 'T007 Cancel Probe'
wait_for_line '^PASS url_launcher '

for attempt in {1..25}; do
  if osascript -e 'tell application "System Events" to get name of windows of every application process whose visible is true' | grep -Fq 'Example Domain'; then
    echo 'PASS browser_loaded title=Example Domain'
    [[ "$(grep -c '^PASS ' "$log")" == 7 ]]
    exit
  fi
  sleep 1
done
echo 'FAIL browser_loaded: Example Domain window title not observed' >&2
exit 1

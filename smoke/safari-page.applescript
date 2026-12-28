on run argv
  set expectedURL to item 1 of argv
  if application "Safari" is not running then return "Safari is not running"
  with timeout of 5 seconds
    tell application "Safari"
      set windowCount to count of windows
      repeat with browserWindow in windows
        repeat with browserTab in tabs of browserWindow
          if URL of browserTab is expectedURL then
            set pageTitle to name of browserTab
            if pageTitle is "Example Domain" then return "loaded"
            return "Probe URL found, expected page title not observed"
          end if
        end repeat
      end repeat
      return (windowCount as text) & " Safari window(s), probe URL not observed"
    end tell
  end timeout
end run

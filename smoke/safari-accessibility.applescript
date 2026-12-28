on run argv
  set expectedURL to item 1 of argv
  with timeout of 7 seconds
    tell application "System Events"
      if not (exists process "Safari") then return "Safari is not running"
      tell process "Safari"
        set frontmost to true
        set windowTitles to name of every window
        repeat with browserWindow in windows
          if name of browserWindow contains "Example Domain" then
            repeat with elementRef in (entire contents of browserWindow)
              try
                if role of elementRef is "AXWebArea" then
                  if (value of attribute "AXURL" of elementRef as text) is expectedURL then return "loaded"
                end if
                if role of elementRef is "AXTextField" then
                  if (value of elementRef as text) is expectedURL then return "loaded"
                end if
              end try
            end repeat
            if browserWindow is front window then
              keystroke "l" using {command down}
              delay 0.4
              try
                set focusedField to value of attribute "AXFocusedUIElement"
                if role of focusedField is "AXTextField" and (value of focusedField as text) is expectedURL then return "loaded"
              end try
            end if
          end if
        end repeat
        return "Safari windows: " & (windowTitles as text) & "; expected URL not observed"
      end tell
    end tell
  end timeout
end run

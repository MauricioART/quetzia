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
          end if
        end repeat
        if (count of windows) is 0 then return "Safari has no window"
        if name of window 1 does not contain "Example Domain" then
          return "Safari windows: " & (windowTitles as text) & "; expected title not observed"
        end if
      end tell
    end tell

    -- Copy the already open tab's address. The only input is keyboard shortcuts
    -- in the disposable runner, and the clipboard is restored afterwards.
    set previousClipboard to the clipboard
    set the clipboard to ""
    tell application "System Events"
      tell process "Safari"
        set frontmost to true
        keystroke "l" using {command down}
        delay 0.5
        keystroke "c" using {command down}
        delay 0.4
      end tell
    end tell
    set copiedAddress to the clipboard as text
    set the clipboard to previousClipboard
    tell application "System Events" to tell process "Safari" to key code 53
    if copiedAddress is expectedURL then return "loaded"
    if copiedAddress starts with "https://example.com/" then return "Example Domain displayed; copied public URL does not match this execution: " & copiedAddress
    return "Example Domain displayed; clipboard did not provide the expected URL"
  end timeout
end run

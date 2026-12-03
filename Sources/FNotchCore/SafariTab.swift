import Foundation

/// Selects the YouTube tab in Safari that is playing a song, through Apple events.
public enum SafariTab {
    public static let bundleIdentifier = "com.apple.Safari"

    /// The title reaches the script as data in `argv`, never as source text.
    static let script = """
    on run argv
        set wanted to item 1 of argv
        set prefixes to {"https://www.youtube.com/", "https://youtube.com/", "https://m.youtube.com/", "https://music.youtube.com/"}
        if application "Safari" is not running then return
        tell application "Safari"
            repeat with w in windows
                try
                    repeat with t in tabs of w
                        try
                            set u to URL of t
                            set matched to false
                            repeat with p in prefixes
                                if u starts with (p as text) then set matched to true
                            end repeat
                            if matched and (name of t) contains wanted then
                                set current tab of w to t
                                try
                                    if miniaturized of w then set miniaturized of w to false
                                end try
                                set index of w to 1
                                return
                            end if
                        end try
                    end repeat
                end try
            end repeat
        end tell
    end run
    """

    /// Arguments for `/usr/bin/osascript`. `--` ends option parsing, so a title that starts
    /// with "-" is not read as an option.
    public static func arguments(title: String) -> [String] {
        ["-e", script, "--", title]
    }
}

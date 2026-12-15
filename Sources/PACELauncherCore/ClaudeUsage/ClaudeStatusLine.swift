import Foundation

/// Connects PACE to Claude Code through its status line: Claude Code gives
/// the status line command the plan limits, and this script saves them for
/// PACE. PACE never runs Claude Code and never sees the account.
public enum ClaudeStatusLine {
    public static let scriptName = "claude-status.sh"
    public static let usageName = "claude-usage.json"

    /// Saves the two limits next to the script (nothing else from the
    /// session) and prints them as the status line. jq is part of macOS.
    public static let script = #"""
    #!/bin/sh
    # Written by PACE Launcher (Settings › Claude Usage). Claude Code runs this
    # as its status line. It saves only your plan limits, for the notch.
    input=$(cat)
    file="$(dirname "$0")/claude-usage.json"
    jq=$(command -v jq || echo /usr/bin/jq)

    if limits=$(printf '%s' "$input" | "$jq" -ce 'select(.rate_limits.five_hour or .rate_limits.seven_day)
      | {rate_limits: (.rate_limits | {five_hour, seven_day}), saved_at: (now | floor)}'); then
      printf '%s\n' "$limits" > "$file.$$" && mv -f "$file.$$" "$file"
    fi

    printf '%s' "$input" | "$jq" -r '[
      (.model.display_name // empty),
      (.rate_limits.five_hour.used_percentage // empty | "5h \(floor)%"),
      (.rate_limits.seven_day.used_percentage // empty | "7d \(floor)%")
    ] | join(" · ")'

    """#

    /// The lines to add to Claude Code's settings.json.
    public static func setting(scriptPath: String) -> String {
        // The command is a shell line inside a JSON string.
        let command = "'" + scriptPath.replacingOccurrences(of: "'", with: #"'\''"#) + "'"
        let escaped = command.replacingOccurrences(of: #"\"#, with: #"\\"#).replacingOccurrences(of: "\"", with: #"\""#)
        return """
        "statusLine": {
          "type": "command",
          "command": "\(escaped)"
        }
        """
    }
}

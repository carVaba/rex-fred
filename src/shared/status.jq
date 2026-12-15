
  # Friendly names for the AI tools that report a status. Other programs keep the name they report.
  def who: {"claude-code": "Claude", "claude": "Claude", "antigravity": "Antigravity", "agy": "Antigravity",
            "copilot": "Copilot", "gemini": "Gemini", "codex": "Codex", "opencode": "OpenCode"}[.app]
           // (if .app == "" then "A program" else .app end);
  def phrase:
    if .state == "blocked" then "⚠️ " + who + ({"permission": " needs permission", "question": " has a question",
                                                "auth": " needs a login"}[.kind // ""] // " waits for you")
    elif .state == "error" then "🔴 " + who + " stopped with an error"
    elif .state == "working" then "🟠 " + who + " is working"
    else "🟢 " + who + " is done" end;
  def rank: {"blocked": 4, "error": 3, "working": 2, "done": 1}[.state] // 0;
  # The most urgent status of a group of records, as " · PHRASE", and how many of them wait for the user.
  def summary: [.[] | select(rank > 0)] | (map(select(.state == "blocked")) | length) as $w
    | {waiting: $w, text: (if length == 0 then "" elif $w > 1 then " · ⚠️ \($w) programs wait for you"
                           else " · " + (sort_by(-rank) | .[0] | phrase) end)};

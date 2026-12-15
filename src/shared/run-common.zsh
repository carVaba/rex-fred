
notify() {
  osascript -e 'on run argv' -e 'display notification (item 1 of argv) with title "Rex Fred"' -e 'end run' "$1"
}

show_session() {
  local me clients client_id out i
  # Open Rex first: when it was closed, its client needs a moment to connect to the host.
  open -a Rex
  me="$(scutil --get ComputerName)"
  for i in {1..10}; do
    clients="$(rex "${srv[@]}" client ls --json 2>/dev/null)"
    client_id="$(print -r -- "$clients" | jq -r --arg me "$me" \
      '[.clients[] | select(.info.kind == "app" and .info.label == $me)] | last | .client_id // empty')"
    # Fallback for a renamed Mac: use the Rex app when it is the only one connected.
    [[ -z "$client_id" ]] && client_id="$(print -r -- "$clients" | jq -r \
      '[.clients[] | select(.info.kind == "app")] | if length == 1 then .[0].client_id else empty end')"
    [[ -n "$client_id" ]] && break
    sleep 0.3
  done
  [[ -z "$client_id" ]] && { notify "Rex on \"$me\" is not connected to $host_name."; exit 1; }
  # The app keeps its own active tab, so a tab row passes window_id to session.select.
  local tab=()
  [[ -n "${window_id:-}" ]] && tab=(window_id="$window_id")
  out="$(rex "${srv[@]}" -C "$client_id" do session.select session_id="$1" "${tab[@]}" 2>&1)" || { notify "Cannot open the session: $out"; exit 1; }
}

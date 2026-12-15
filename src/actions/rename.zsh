
if [[ -n "${window_id:-}" ]]; then
  body="$(jq -nc --arg s "$session_id" --arg w "$window_id" --arg l "$1" '{session_id: $s, window_id: $w, label: $l}')"
  out="$(rex "${srv[@]}" api call session.set_window_label "$body" 2>&1)" || { notify "Cannot rename the tab: $out"; exit 1; }
  notify "Renamed the tab \"$tab_name\" to \"$1\" in \"$session_name\"."
  exit 0
fi
out="$(rex "${srv[@]}" session rename "$session_id" "$1" 2>&1)" || { notify "Cannot rename the session: $out"; exit 1; }
rm -f "$cache_file"
notify "Renamed \"$session_name\" to \"$1\" on $host_name."

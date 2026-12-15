
[[ "$1" == yes ]] || exit 0
if [[ -n "${window_id:-}" ]]; then
  out="$(rex "${srv[@]}" api call session.close_window "{\"session_id\":\"$session_id\",\"window_id\":\"$window_id\"}" 2>&1)" \
    || { notify "Cannot close the tab: $out"; exit 1; }
  rm -f "$cache_file"
  notify "Closed the tab \"$tab_name\" in \"$session_name\"."
  exit 0
fi
out="$(rex "${srv[@]}" kill "$session_id" 2>&1)" || { notify "Cannot close the session: $out"; exit 1; }
rm -f "$cache_file"
notify "Closed \"$session_name\" on $host_name."

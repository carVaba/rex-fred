
out="$(rex "${srv[@]}" session rename "$session_id" "$1" 2>&1)" || { notify "Cannot rename the session: $out"; exit 1; }
rm -f "$cache_file"
notify "Renamed \"$session_name\" to \"$1\" on $host_name."

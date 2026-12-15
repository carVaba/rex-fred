
[[ "$1" == yes ]] || exit 0
out="$(rex "${srv[@]}" kill "$session_id" 2>&1)" || { notify "Cannot close the session: $out"; exit 1; }
rm -f "$cache_file"
notify "Closed \"$session_name\" on $host_name."

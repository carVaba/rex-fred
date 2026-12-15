
cmd="${${1##[[:space:]]#}%%[[:space:]]#}"
[[ -z "$cmd" ]] && { notify "Type a command to run."; exit 1; }
out="$(rex "${srv[@]}" run -s "$session_id" --interactive --keep-open --label "${cmd%% *}" -- /bin/zsh -c "$cmd" 2>&1)" \
  || { notify "Cannot run the command: $out"; exit 1; }
rm -f "$cache_file"
show_session "$session_id"


cmd="${${1##[[:space:]]#}%%[[:space:]]#}"
[[ -z "$cmd" ]] && { notify "Type a command to run."; exit 1; }
# On a tab: a new pane beside the tab's current pane. On a session: a new tab.
place=()
[[ -n "${window_id:-}" ]] && place=(-w "$window_id" --split right)
out="$(rex "${srv[@]}" run -s "$session_id" "${place[@]}" --interactive --keep-open --label "${cmd%% *}" -- /bin/zsh -c "$cmd" 2>&1)" \
  || { notify "Cannot run the command: $out"; exit 1; }
rm -f "$cache_file"
show_session "$session_id"


command=()
[[ "${with_claude:-}" == 1 ]] && command=(--interactive --keep-open -- claude --name "$1")
out="$(rex "${srv[@]}" new "$1" --json "${command[@]}" 2>&1)" || { notify "Cannot create the session: $out"; exit 1; }
rm -f "$cache_file"
show_session "$(print -r -- "$out" | jq -r '.session_id')"

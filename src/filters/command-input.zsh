
cmd="${${1##[[:space:]]#}%%[[:space:]]#}"
default="claude --name \"$session_name\""
if [[ -n "${tab_name:-}" ]]; then where="in a new pane of \"$tab_name\""; else where="in a new tab of \"$session_name\""; fi
jq -n --arg c "$cmd" --arg w "$where" --arg d "$default" '
  ([if $c != "" then {title: $c, subtitle: "Run \($w)", arg: $c, icon: {path: "icons/run.png"}} else empty end]
   + [{title: $d, subtitle: "Start Claude \($w)", arg: $d, icon: {path: "icons/claude.png"}}])
  | {items: .}'


cmd="${${1##[[:space:]]#}%%[[:space:]]#}"
default="claude --name \"$session_name\""
jq -n --arg c "$cmd" --arg s "$session_name" --arg d "$default" '
  ([if $c != "" then {title: $c, subtitle: "Run in a new tab of \"\($s)\"", arg: $c, icon: {path: "icons/run.png"}} else empty end]
   + [{title: $d, subtitle: "Start Claude in a new tab of \"\($s)\"", arg: $d, icon: {path: "icons/claude.png"}}])
  | {items: .}'

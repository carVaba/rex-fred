
if [[ -n "${tab_name:-}" ]]; then what="tab"; target="$tab_name"; else what="session"; target="$session_name"; fi
jq -n --arg s "$target" --arg h "$host_name" --arg w "$what" '{items: [
  {title: "Keep \"\($s)\"", subtitle: "Do not close the \($w)", arg: "no", icon: {path: "icons/keep.png"}},
  {title: "Close \"\($s)\"", subtitle: "Stops every program in this \($w) on \($h)", arg: "yes", icon: {path: "icons/close.png"}}]}'

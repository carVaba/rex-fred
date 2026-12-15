
jq -n --arg s "$session_name" --arg h "$host_name" '{items: [
  {title: "Keep \"\($s)\"", subtitle: "Do not close the session", arg: "no", icon: {path: "icons/keep.png"}},
  {title: "Close \"\($s)\"", subtitle: "Stops every program in it on \($h)", arg: "yes", icon: {path: "icons/close.png"}}]}'

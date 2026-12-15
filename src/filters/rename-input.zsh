
name="${${1##[[:space:]]#}%%[[:space:]]#}"
if [[ -z "$name" ]]; then
  jq -n --arg o "$session_name" '{items: [{title: "Rename \"\($o)\"", subtitle: "Type the new name", valid: false, icon: {path: "icons/rename.png"}}]}'
else
  jq -n --arg o "$session_name" --arg n "$name" '{items: [{title: "Rename to \"\($n)\"", subtitle: "Now \"\($o)\"", arg: $n, icon: {path: "icons/rename.png"}}]}'
fi

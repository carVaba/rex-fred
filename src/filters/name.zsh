
name="${${1##[[:space:]]#}%%[[:space:]]#}"
if [[ -z "$name" ]]; then
  jq -n --arg h "$host_name" '{items: [{title: "Name the New Session", subtitle: "It opens on \($h)", valid: false, icon: {path: "icons/create.png"}}]}'
else
  jq -n --arg n "$name" --arg h "$host_name" --arg hk "$host" '{host: $hk, host_name: $h, step: "name"} as $v
    | {items: [{title: "Create \"\($n)\"", subtitle: "On \($h)", arg: $n, variables: $v,
    icon: {path: "icons/create.png"},
    mods: {cmd: {valid: true, arg: $n, variables: ($v + {with_claude: "1"}), subtitle: "Create \"\($n)\" and start Claude", icon: {path: "icons/claude.png"}}}}]}'
fi

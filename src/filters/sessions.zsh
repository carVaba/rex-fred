
# Cache per host, so the list opens at once when you come back to it. Remote hosts go over ssh.
ttl=5; [[ "$host" != local ]] && ttl=10
if [[ -f "$cache_file" ]] && (( $(date +%s) - $(stat -f %m "$cache_file") < ttl )); then
  cat "$cache_file"; exit 0
fi

warn() {
  jq -n --arg t "$1" --arg s "$2" '{items: [{title: $t, subtitle: $s, valid: false, icon: {path: "icons/warning.png"}}]}'
  exit 0
}

json="$(rex "${srv[@]}" ls --json 2>&1)" || warn "Cannot Reach $host_name" "Check that $host_name is on and Rex runs there"

# Count the tabs of each session in parallel: one inspect call per session.
work="$(mktemp -d)"
for sid in $(print -r -- "$json" | jq -r '.sessions[].session_id'); do
  ( rex "${srv[@]}" session inspect "$sid" --json 2>/dev/null | jq '.windows | length' > "$work/${sid#session:}" ) &
done
wait
tabs="$(for f in "$work"/*(N); do printf '{"%s":%s}\n' "session:${f:t}" "$(<"$f")"; done | jq -s 'add // {}')"
rm -rf "$work"

out="$(print -r -- "$json" | jq --arg h "$host_name" --arg hk "$host" --argjson tabs "$tabs" '
  [.sessions[] | (.label // "unnamed") as $name | ($tabs[.session_id] // 0) as $n
   | {session_id: .session_id, session_name: $name, host: $hk, host_name: $h, step: "session"} as $v | {
    title: $name, match: $name, arg: .session_id, variables: $v,
    subtitle: "\($h) · \($n) \(if $n == 1 then "tab" else "tabs" end)",
    icon: {path: "icons/session.png"},
    mods: {
      cmd:  {valid: true, arg: "", variables: $v, subtitle: "Rename \"\($name)\"", icon: {path: "icons/rename.png"}},
      alt:  {valid: true, arg: "", variables: $v, subtitle: "Run a command in \"\($name)\"", icon: {path: "icons/run.png"}},
      ctrl: {valid: true, arg: "", variables: $v, subtitle: "Close \"\($name)\"", icon: {path: "icons/close.png"}}
    }}]
  | sort_by(.title | ascii_downcase)
  | {items: (if length == 0
      then [{title: "No Sessions on \($h)", subtitle: "Use rxn to create one", valid: false, icon: {path: "icons/session.png"}}]
      else . end)}')"
mkdir -p "$cache_dir" && print -r -- "$out" > "$cache_file"
print -r -- "$out"

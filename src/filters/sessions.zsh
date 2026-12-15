
query="${1:-}"

warn() {
  jq -n --arg t "$1" --arg s "$2" '{items: [{title: $t, subtitle: $s, valid: false, icon: {path: "icons/warning.png"}}]}'
  exit 0
}

{{tabs.zsh}}
# Cache per host, so the list opens at once when you come back to it. Remote hosts go over ssh.
session_items() {
  local ttl=5; [[ "$host" != local ]] && ttl=10
  if [[ -f "$cache_file" ]] && (( $(date +%s) - $(stat -f %m "$cache_file") < ttl )); then
    cat "$cache_file"; return
  fi

  json="$(rex "${srv[@]}" ls --json 2>&1)" || warn "Cannot Reach $host_name" "Check that $host_name is on and Rex runs there"

  # In parallel: one inspect call per session for its tabs, then one status call per pane.
  # Programs such as Claude report their status (working, blocked, done) to Rex with OSC 7501.
  work="$(mktemp -d)"; mkdir -p "$work/tabs" "$work/status"
  for sid in $(print -r -- "$json" | jq -r '.sessions[].session_id'); do
    (
      inspect="$(rex "${srv[@]}" session inspect "$sid" --json 2>/dev/null)"
      print -r -- "$inspect" | jq '.windows | length' > "$work/tabs/${sid#session:}"
      for b in $(print -r -- "$inspect" | jq -r '[.. | objects | .block_id? // empty] | unique | .[]'); do
        ( rex "${srv[@]}" api call com.superlogical.terminal.program_status \
            "{\"session_id\":\"$sid\",\"block_id\":\"$b\",\"args\":{}}" 2>/dev/null \
          | jq -c --arg s "$sid" '.records[]? | {sid: $s, state, kind, app: (.effective_app // .app // "")}' \
          > "$work/status/${sid#session:}__${b#block:}" ) &
      done
      wait
    ) &
  done
  wait
  tabs="$(for f in "$work"/tabs/*(N); do printf '{"%s":%s}\n' "session:${f:t}" "$(<"$f")"; done | jq -s 'add // {}')"
  states="$(cat "$work"/status/*(N) | jq -s '.')"
  rm -rf "$work"

  out="$(print -r -- "$json" | jq --arg h "$host_name" --arg hk "$host" --argjson tabs "$tabs" --argjson states "$states" '
    {{status.jq}}
    [.sessions[] | (.label // "unnamed") as $name | ($tabs[.session_id] // 0) as $n
     | .session_id as $id | ($states | map(select(.sid == $id)) | summary) as $st
     | {session_id: .session_id, session_name: $name, host: $hk, host_name: $h, step: "session", window_id: "", tab_name: ""} as $v | {
      title: $name, match: $name, arg: .session_id, variables: $v, waiting: ($st.waiting > 0),
      # Tab types "NAME › ", which shows the tabs of the session.
      autocomplete: "\($name) › ",
      subtitle: "\($h) · \($n) \(if $n == 1 then "tab" else "tabs" end)\($st.text)",
      icon: {path: "icons/\(if $st.waiting > 0 then "session-waiting" else "session" end).png"},
      mods: {
        cmd:  {valid: true, arg: "", variables: $v, subtitle: "Rename \"\($name)\"", icon: {path: "icons/rename.png"}},
        alt:  {valid: true, arg: "", variables: $v, subtitle: "Run a command in \"\($name)\"", icon: {path: "icons/run.png"}},
        ctrl: {valid: true, arg: "", variables: $v, subtitle: "Close \"\($name)\"", icon: {path: "icons/close.png"}}
      }}]
    # Sessions that wait for the user come first. The rest stay in name order.
    | sort_by([(if .waiting then 0 else 1 end), (.title | ascii_downcase)]) | map(del(.waiting))
    | {items: (if length == 0
        then [{title: "No Sessions on \($h)", subtitle: "Use rxn to create one", valid: false, icon: {path: "icons/session.png"}}]
        else . end)}')"
  mkdir -p "$cache_dir" && print -r -- "$out" > "$cache_file"
  print -r -- "$out"
}

session_items | jq --arg q "$query" '{{filter.jq}}'

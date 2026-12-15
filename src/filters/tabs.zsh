# Tab on a session row types "NAME › ". Then this list shows the tabs of that session.
if [[ "$query" == *" › "* ]]; then
  session_name="${query%% › *}"
  json="$(rex "${srv[@]}" ls --json 2>&1)" || warn "Cannot Reach $host_name" "Check that $host_name is on and Rex runs there"
  sid="$(print -r -- "$json" | jq -r --arg n "$session_name" '[.sessions[] | select((.label // "unnamed") == $n)][0].session_id // empty')"
  [[ -z "$sid" ]] && warn "No Session Named \"$session_name\"" "Delete › to go back to the sessions"
  inspect="$(rex "${srv[@]}" session inspect "$sid" --json 2>/dev/null)"

  # In parallel, per tab: the title and program of its focused pane, and the status of every pane.
  work="$(mktemp -d)"
  call() { rex "${srv[@]}" api call "com.superlogical.terminal.$1" "{\"session_id\":\"$sid\",\"block_id\":\"$2\",\"args\":{}}" 2>/dev/null; }
  i=0
  for wid in $(print -r -- "$inspect" | jq -r '.windows[].window_id'); do
    focused="$(print -r -- "$inspect" | jq -r --arg w "$wid" '.windows[] | select(.window_id == $w) | .focused_block_id')"
    ( call title "$focused" | jq -c --argjson i $i '{i: $i, title: .title}' > "$work/title-$i" ) &
    ( call process "$focused" | jq -c --argjson i $i '{i: $i, program: (.foreground.argv0 // .foreground.name), cwd: .foreground.cwd}' > "$work/process-$i" ) &
    for b in $(print -r -- "$inspect" | jq -r --arg w "$wid" '.windows[] | select(.window_id == $w) | [.. | objects | .block_id? // empty] | unique | .[]'); do
      ( call program_status "$b" | jq -c --argjson i $i '.records[]? | {i: $i, state, kind, app: (.effective_app // .app // "")}' > "$work/status-$i-${b#block:}" ) &
    done
    (( i++ ))
  done
  wait
  details="$(cat "$work"/*(N) | jq -s '.')"
  rm -rf "$work"

  print -r -- "$inspect" | jq --arg h "$host_name" --arg hk "$host" --arg sid "$sid" --arg sn "$session_name" \
    --argjson details "$details" --arg q "${query#* › }" '
    {{status.jq}}
    [.windows | to_entries[] | .key as $i | .value as $w
     | ($details | map(select(.i == $i))) as $d
     | ($d | map(select(.title != null)) | .[0].title // "") as $title
     | ($d | map(select(has("program"))) | .[0] // {}) as $p
     | ($d | map(select(has("state"))) | summary) as $st
     | ([$w.layers[].blocks[]?] | length) as $panes
     | (if ($w.label // "" | test("^Window [0-9a-f]{8}$") | not) and ($w.label // "") != "" then $w.label
        # A shell sets "user@host:folder" as its title. The subtitle has the folder, so show the program instead.
        elif $title != "" and ($title | test("^[^ ]+@[^ ]+:") | not) then $title
        elif ($p.program // "") != "" then ($p.program | split("/") | last | ltrimstr("-"))
        else "Tab \($i + 1)" end) as $name
     | {session_id: $sid, session_name: $sn, host: $hk, host_name: $h, step: "session", window_id: $w.window_id, tab_name: $name} as $v
     | {title: $name, match: $name, arg: $sid, variables: $v,
        subtitle: "Tab \($i + 1)\(if ($p.cwd // "") != "" then " · " + ($p.cwd | sub("^/(Users|home)/[^/]+"; "~")) else "" end)\(if $panes > 1 then " · \($panes) panes" else "" end)\($st.text)",
        icon: {path: "icons/\(if $st.waiting > 0 then "session-waiting" else "session" end).png"},
        mods: {
          cmd:  {valid: true, arg: "", variables: $v, subtitle: "Rename the tab \"\($name)\"", icon: {path: "icons/rename.png"}},
          alt:  {valid: true, arg: "", variables: $v, subtitle: "Run a command beside \"\($name)\"", icon: {path: "icons/run.png"}},
          ctrl: {valid: true, arg: "", variables: $v, subtitle: "Close the tab \"\($name)\"", icon: {path: "icons/close.png"}}
        }}]
    | {items: .} | {{filter.jq}}'
  exit 0
fi


# With remote hosts, show the host rows. With only This Mac, skip the host step and continue below.
remotes=(${(f)"$(rex hosts --json 2>/dev/null | jq -r '.hosts[].host.label')"})
if (( ${#remotes} > 0 )); then
  # Rex has no OS field. The primary socket of a server shows its OS: a named pipe on Windows,
  # ~/Library/Application Support on macOS, another Unix path on Linux. Look it up once in the
  # background and cache it, so the list never waits for ssh. Alfred reruns the list to show the icon.
  cache_dir="${alfred_workflow_cache:-${TMPDIR:-/tmp}/rexfred}"; mkdir -p "$cache_dir"
  icons='{}'; rerun=0
  os_lookup='rex -S "$1" --timeout 10s api call server.status "{}" 2>/dev/null | jq -r "
      [(.listeners // [])[] | select(.primary)][0] // empty
      | if .transport == \"named_pipe\" then \"windows\"
        elif ((.addresses // [])[0] // .endpoint) | test(\"/Library/Application(%20| )Support/\") then \"macos\"
        elif .transport == \"unix\" then \"linux\" else empty end" > "$2.tmp"
    [[ -s "$2.tmp" ]] && mv "$2.tmp" "$2" || rm -f "$2.tmp"'
  for h in "${remotes[@]}"; do
    os_file="$cache_dir/os-${h//\//_}"; tried="$os_file.tried"
    if [[ -s "$os_file" ]]; then
      icons="$(jq -c --arg h "$h" --arg i "os-$(<"$os_file")" '. + {($h): $i}' <<< "$icons")"
      continue
    fi
    if [[ ! -f "$tried" ]] || (( $(date +%s) - $(stat -f %m "$tried") > 10 )); then
      touch "$tried"
      # setsid: the lookup gets its own process session, so it lives on when Alfred closes.
      # The first ssh connection can be slow, so allow 10 s.
      /usr/bin/perl -MPOSIX -e 'setsid; exec @ARGV' /bin/zsh --no-rcs -c "$os_lookup" zsh "$h" "$os_file" \
        </dev/null >/dev/null 2>&1 &!
    fi
    (( $(date +%s) - $(stat -f %m "$tried") < 12 )) && rerun=1
  done
  # Empty arg: the next step reads the host from variables, and its search field must start empty.
  print -l -- local "${remotes[@]}" | jq -R . | jq -s --arg sub "{{subtitle}}" \
    --argjson icons "$icons" --argjson rerun "$rerun" '
    def item($key; $name; $icon):
      {title: $name, arg: "", match: "\($name) \($key)", subtitle: "\($sub) \($name)",
       icon: {path: "icons/\($icon).png"},
       variables: {host: $key, host_name: $name, step: "host"},
       mods: {cmd: {valid: false}, alt: {valid: false}, ctrl: {valid: false}}};
    {items: [.[] | if . == "local" then item("local"; "This Mac"; "this-mac") else item(.; .; $icons[.] // "remote-host") end]}
    + (if $rerun == 1 then {rerun: 0.5} else {} end)' | jq --arg q "{{query}}" '{{filter.jq}}'
  exit 0
fi
host=local
host_name="This Mac"

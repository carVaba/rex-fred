import os, plistlib, sys, uuid

VERSION = '1.2.0'

# Usage: python3 build.py [path/to/info.plist]. Rewrites the objects, connections and scripts of the plist in place.
path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), 'workflow', 'info.plist')
d = plistlib.load(open(path, 'rb'))

PATH = 'export PATH="$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin"\nsetopt extended_glob\n'

# Shared by Script Filters and actions: the server flag for the host, and the per-host session cache.
COMMON = PATH + r'''
srv=()
[[ "${host:-local}" != local ]] && srv=(-S "$host")
cache_dir="${alfred_workflow_cache:-${TMPDIR:-/tmp}/rexfred}"
cache_file="$cache_dir/sessions-${host:-local}.json"
'''

def host_step(mode):
    subtitle = 'New session on' if mode == 'new' else 'Sessions on'
    return r'''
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
  print -l -- local "${remotes[@]}" | jq -R . | jq -s --arg sub "''' + subtitle + r'''" \
    --argjson icons "$icons" --argjson rerun "$rerun" '
    def item($key; $name; $icon):
      {title: $name, arg: "", match: "\($name) \($key)", subtitle: "\($sub) \($name)",
       icon: {path: "icons/\($icon).png"},
       variables: {host: $key, host_name: $name, step: "host"},
       mods: {cmd: {valid: false}, alt: {valid: false}, ctrl: {valid: false}}};
    {items: [.[] | if . == "local" then item("local"; "This Mac"; "this-mac") else item(.; .; $icons[.] // "remote-host") end]}
    + (if $rerun == 1 then {rerun: 0.5} else {} end)'
  exit 0
fi
host=local
host_name="This Mac"
'''


SESSIONS = COMMON + r'''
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
'''

NAME = PATH + r'''
name="${${1##[[:space:]]#}%%[[:space:]]#}"
if [[ -z "$name" ]]; then
  jq -n --arg h "$host_name" '{items: [{title: "Name the New Session", subtitle: "It opens on \($h)", valid: false, icon: {path: "icons/create.png"}}]}'
else
  jq -n --arg n "$name" --arg h "$host_name" --arg hk "$host" '{host: $hk, host_name: $h, step: "name"} as $v
    | {items: [{title: "Create \"\($n)\"", subtitle: "On \($h)", arg: $n, variables: $v,
    icon: {path: "icons/create.png"},
    mods: {cmd: {valid: true, arg: $n, variables: ($v + {with_claude: "1"}), subtitle: "Create \"\($n)\" and start Claude", icon: {path: "icons/claude.png"}}}}]}'
fi
'''

RENAME_INPUT = PATH + r'''
name="${${1##[[:space:]]#}%%[[:space:]]#}"
if [[ -z "$name" ]]; then
  jq -n --arg o "$session_name" '{items: [{title: "Rename \"\($o)\"", subtitle: "Type the new name", valid: false, icon: {path: "icons/rename.png"}}]}'
else
  jq -n --arg o "$session_name" --arg n "$name" '{items: [{title: "Rename to \"\($n)\"", subtitle: "Now \"\($o)\"", arg: $n, icon: {path: "icons/rename.png"}}]}'
fi
'''

COMMAND_INPUT = PATH + r'''
cmd="${${1##[[:space:]]#}%%[[:space:]]#}"
default="claude --name \"$session_name\""
jq -n --arg c "$cmd" --arg s "$session_name" --arg d "$default" '
  ([if $c != "" then {title: $c, subtitle: "Run in a new tab of \"\($s)\"", arg: $c, icon: {path: "icons/run.png"}} else empty end]
   + [{title: $d, subtitle: "Start Claude in a new tab of \"\($s)\"", arg: $d, icon: {path: "icons/claude.png"}}])
  | {items: .}'
'''

# "Keep" comes first, so a second Return after Control-Return never closes the session.
CONFIRM_KILL = PATH + r'''
jq -n --arg s "$session_name" --arg h "$host_name" '{items: [
  {title: "Keep \"\($s)\"", subtitle: "Do not close the session", arg: "no", icon: {path: "icons/keep.png"}},
  {title: "Close \"\($s)\"", subtitle: "Stops every program in it on \($h)", arg: "yes", icon: {path: "icons/close.png"}}]}'
'''

RUN_COMMON = COMMON + r'''
notify() {
  osascript -e 'on run argv' -e 'display notification (item 1 of argv) with title "Rex Fred"' -e 'end run' "$1"
}

show_session() {
  local me clients client_id out i
  # Open Rex first: when it was closed, its client needs a moment to connect to the host.
  open -a Rex
  me="$(scutil --get ComputerName)"
  for i in {1..10}; do
    clients="$(rex "${srv[@]}" client ls --json 2>/dev/null)"
    client_id="$(print -r -- "$clients" | jq -r --arg me "$me" \
      '[.clients[] | select(.info.kind == "app" and .info.label == $me)] | last | .client_id // empty')"
    # Fallback for a renamed Mac: use the Rex app when it is the only one connected.
    [[ -z "$client_id" ]] && client_id="$(print -r -- "$clients" | jq -r \
      '[.clients[] | select(.info.kind == "app")] | if length == 1 then .[0].client_id else empty end')"
    [[ -n "$client_id" ]] && break
    sleep 0.3
  done
  [[ -z "$client_id" ]] && { notify "Rex on \"$me\" is not connected to $host_name."; exit 1; }
  out="$(rex "${srv[@]}" -C "$client_id" do session.select session_id="$1" 2>&1)" || { notify "Cannot open the session: $out"; exit 1; }
}
'''

OPEN = RUN_COMMON + '\nshow_session "$1"\n'

CREATE = RUN_COMMON + r'''
command=()
[[ "${with_claude:-}" == 1 ]] && command=(--interactive --keep-open -- claude --name "$1")
out="$(rex "${srv[@]}" new "$1" --json "${command[@]}" 2>&1)" || { notify "Cannot create the session: $out"; exit 1; }
rm -f "$cache_file"
show_session "$(print -r -- "$out" | jq -r '.session_id')"
'''

RENAME = RUN_COMMON + r'''
out="$(rex "${srv[@]}" session rename "$session_id" "$1" 2>&1)" || { notify "Cannot rename the session: $out"; exit 1; }
rm -f "$cache_file"
notify "Renamed \"$session_name\" to \"$1\" on $host_name."
'''

RUN_COMMAND = RUN_COMMON + r'''
cmd="${${1##[[:space:]]#}%%[[:space:]]#}"
[[ -z "$cmd" ]] && { notify "Type a command to run."; exit 1; }
out="$(rex "${srv[@]}" run -s "$session_id" --interactive --keep-open --label "${cmd%% *}" -- /bin/zsh -c "$cmd" 2>&1)" \
  || { notify "Cannot run the command: $out"; exit 1; }
rm -f "$cache_file"
show_session "$session_id"
'''

KILL = RUN_COMMON + r'''
[[ "$1" == yes ]] || exit 0
out="$(rex "${srv[@]}" kill "$session_id" 2>&1)" || { notify "Cannot close the session: $out"; exit 1; }
rm -f "$cache_file"
notify "Closed \"$session_name\" on $host_name."
'''


_uid_count = 0


def uid():
    # Same IDs on every build, so a rebuild changes only what the code changed.
    global _uid_count
    _uid_count += 1
    return str(uuid.uuid5(uuid.NAMESPACE_URL, f'rex-fred/{_uid_count}')).upper()


objects, connections, uidata = [], {}, {}
CMD, ALT, CTRL = 1048576, 524288, 262144


def add(obj_type, config, x, y, version=1):
    u = uid()
    objects.append({'type': f'alfred.workflow.{obj_type}', 'uid': u, 'version': version, 'config': config})
    uidata[u] = {'xpos': float(x), 'ypos': float(y)}
    return u


def link(src, dst, output=None, modifiers=0):
    c = {'destinationuid': dst, 'modifiers': modifiers, 'modifiersubtext': '', 'vitoclose': False}
    if output:
        c['sourceoutputuid'] = output
    connections.setdefault(src, []).append(c)


def script_filter(title, subtext, running, script, filters, keyword=''):
    return {'keyword': keyword, 'withspace': True, 'argumenttype': 1, 'argumenttrimmode': 0,
            'argumenttreatemptyqueryasnil': True, 'type': 11, 'script': script, 'scriptfile': '',
            'scriptargtype': 1, 'escaping': 102, 'title': title, 'subtext': subtext,
            'runningsubtext': running, 'queuemode': 1, 'queuedelaymode': 0, 'queuedelaycustom': 3,
            'queuedelayimmediatelyinitially': True, 'alfredfiltersresults': filters,
            'alfredfiltersresultsmatchmode': 2, 'skipuniversalaction': True}


def run_script(script):
    return {'type': 11, 'script': script, 'scriptfile': '', 'scriptargtype': 1, 'escaping': 102, 'concurrently': False}


LIST_ENTRY = PATH + host_step('list') + SESSIONS
NEW_ENTRY = PATH + host_step('new') + NAME


def step_is(value, x, y):
    out = uid()
    u = add('utility.conditional', {'hideelse': False, 'elselabel': 'host chosen', 'conditions': [
        {'uid': out, 'inputstring': '{var:step}', 'matchstring': value, 'matchmode': 0,
         'matchcasesensitive': False, 'outputlabel': value}]}, x, y)
    return u, out


kw_list = add('input.scriptfilter', script_filter('Open Rex Session', 'Sessions on your hosts', 'Collecting sessions…',
                                                  LIST_ENTRY, True, '{var:list_keyword}'), 40, 150, 3)
list_step, list_step_session = step_is('session', 240, 180)
sessions = add('input.scriptfilter', script_filter('Choose a Session', 'Sessions on the host', 'Collecting sessions…', SESSIONS, True), 420, 300, 3)
open_run = add('action.script', run_script(OPEN), 640, 60, 2)
rename_in = add('input.scriptfilter', script_filter('Rename the Session', 'Type the new name', 'Loading…', RENAME_INPUT, False), 640, 180, 3)
rename_run = add('action.script', run_script(RENAME), 840, 180, 2)
command_in = add('input.scriptfilter', script_filter('Run a Command', 'Runs in a new tab', 'Loading…', COMMAND_INPUT, False), 640, 300, 3)
command_run = add('action.script', run_script(RUN_COMMAND), 840, 300, 2)
confirm = add('input.scriptfilter', script_filter('Close This Session?', 'Stops every program in it', 'Loading…', CONFIRM_KILL, False), 640, 420, 3)
kill_run = add('action.script', run_script(KILL), 840, 420, 2)

kw_new = add('input.scriptfilter', script_filter('New Rex Session', 'Create a session and open it', 'Loading…',
                                                 NEW_ENTRY, False, '{var:new_keyword}'), 40, 580, 3)
new_step, new_step_name = step_is('name', 240, 610)
name = add('input.scriptfilter', script_filter('Name the Session', 'Name of the new session', 'Loading…', NAME, False), 420, 700, 3)
create_run = add('action.script', run_script(CREATE), 640, 580, 2)

for src in (kw_list, sessions):
    link(src, rename_in, modifiers=CMD)
    link(src, command_in, modifiers=ALT)
    link(src, confirm, modifiers=CTRL)
link(kw_list, list_step)
link(list_step, open_run, list_step_session)
link(list_step, sessions)
link(sessions, open_run)
link(rename_in, rename_run)
link(command_in, command_run)
link(confirm, kill_run)

link(kw_new, new_step)
link(kw_new, create_run, modifiers=CMD)
link(new_step, create_run, new_step_name)
link(new_step, name)
link(name, create_run)
link(name, create_run, modifiers=CMD)

d['objects'] = objects
d['connections'] = connections
d['uidata'] = uidata
d['userconfigurationconfig'] = [
    {'type': 'textfield', 'variable': var, 'label': label, 'description': desc,
     'config': {'default': default, 'placeholder': '', 'required': False, 'trim': True}}
    for var, label, default, desc in [
        ('list_keyword', 'Open Session Keyword', 'rxl', 'Choose a host, then open a session'),
        ('new_keyword', 'New Session Keyword', 'rxn', 'Choose a host, then name a new session')]]
d['version'] = VERSION
d['webaddress'] = 'https://github.com/carVaba/rex-fred'
d['description'] = 'Open and manage Rex terminal sessions'
d['readme'] = '''## Setup

In the Rex app, turn on Remote Control. Rex Fred uses it to bring a session to the front.

## Usage

Search your Rex sessions via the `rxl` keyword.

![Searching Rex sessions](images/rxl.png)

* <kbd>↩</kbd> Open the session in Rex.
* <kbd>⌘</kbd><kbd>↩</kbd> Rename the session.
* <kbd>⌥</kbd><kbd>↩</kbd> Run a command in a new tab of the session, such as Claude.
* <kbd>⌃</kbd><kbd>↩</kbd> Close the session. Rex Fred asks first.

Create a session via the `rxn` keyword.

![Creating a Rex session](images/rxn.png)

* <kbd>↩</kbd> Create the session and open it.
* <kbd>⌘</kbd><kbd>↩</kbd> Create the session and start Claude in it.

With remote hosts in Rex, both keywords ask for the host first. Each host shows the logo of its system: macOS, Linux, or Windows.

![Choosing a Rex host](images/hosts.png)

Change the keywords in the Workflow’s Configuration.

---

Made by carVaba with the help of Claude Code, an AI tool by Anthropic. [Source code and help on GitHub](https://github.com/carVaba/rex-fred).'''
plistlib.dump(d, open(path, 'wb'))
print(f'{len(objects)} objects, {sum(len(v) for v in connections.values())} connections')

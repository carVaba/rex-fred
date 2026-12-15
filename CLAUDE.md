# Rex Fred

An Alfred 6 workflow that opens and manages Rex sessions on this Mac and on remote Rex hosts.

## Layout

| Path | What it is |
|---|---|
| `build.py` | Joins the files in `src/` into scripts, and holds the canvas layout. It rewrites `workflow/info.plist` |
| `src/filters/*.zsh` | One file per Script Filter. `sessions.zsh` includes `tabs.zsh`, the tab list |
| `src/actions/*.zsh` | One file per Run Script action |
| `src/shared/` | Parts the scripts share: `PATH`, the host flag and cache, `show_session`, the host step, and the jq parts |
| `src/readme.md` | The readme that Alfred shows |
| `workflow/info.plist` | Generated. Do not edit it by hand |
| `workflow/icon.png` | The workflow icon (512 px, transparent corners) |
| `workflow/icons/*.png` | Row icons at 128 px: SF Symbols, and `os-*.png` logos from `scripts/logos/` |
| `workflow/images/*.png` | Screenshots for the readme in Alfred. Take them with `screencapture -l WINDOW_ID` and cut the Google row |
| `scripts/logos/*.svg` | Linux and Windows logos from Simple Icons (CC0) |
| `scripts/render-icons.swift` | Renders `workflow/icons/` again |
| `scripts/package.sh` | Builds the release file. Set `VERSION` in `build.py` first |

## Commands

```sh
python3 build.py                                  # regenerate workflow/info.plist
plutil -lint workflow/info.plist                  # check the plist
swift scripts/render-icons.swift workflow/icons   # regenerate the row icons
scripts/package.sh                                # build dist/Rex-Fred.alfredworkflow for a release
```

The live copy that Alfred runs is in
`~/.config/nvim/Alfred.alfredpreferences/workflows/user.workflow.B470894F-44D4-4D3C-A0C2-2EDB6CEB2360/`.
To install a change, copy `workflow/info.plist`, `workflow/icon.png`, `workflow/icons/`, and `workflow/images/` there.
Alfred reloads the workflow by itself.

## How the workflow works

- `rxl` (Script Filter) shows the sessions. With remote hosts in `rex hosts`, it shows the hosts first.
  - ↩ opens the session in the Rex app (`rex -C CLIENT do session.select`).
  - ⌘↩ renames, ⌥↩ runs a command in a new tab, ⌃↩ closes (after a confirm step).
- `rxn` (Script Filter) takes the session name. With remote hosts, it shows the hosts first.
  - ↩ creates and opens the session. ⌘↩ also starts `claude --name NAME` in it.
- A Conditional on `{var:step}` (`host`, `session`, `name`) decides if a row goes to the next list or to the action.
- Remote host rows show the OS logo. The OS comes from the primary listener in `rex -S HOST api call server.status`,
  looked up once in the background and cached in `$alfred_workflow_cache/os-HOST`. Delete that file to look it up again.
  `rerun: 0.5` makes Alfred refresh the list while a lookup runs. This Mac keeps the laptop icon.
- Session rows show the most urgent program status of their panes (`com.superlogical.terminal.program_status`,
  one call per pane, in parallel). Programs report it with OSC 7501. Blocked sessions sort first, with the orange
  `session-waiting` icon. In zsh, never name a variable `status`: it is read-only.
- Tab on a session row autocompletes `NAME › `. The same Script Filter then lists the tabs of that session
  (title, process, and status of each window). Because of this, the session lists filter themselves
  (`FILTER_JQ`): `alfredfiltersresults` is off.
- ↩ on a tab sets `window_id`. `show_session` passes it to the app's `session.select`. The app keeps its own
  active tab, so `session.focus_window` on the server does not move the app.
- Tab rows also set `tab_name`. With `tab_name` and `window_id` set, rename uses `session.set_window_label`,
  run adds a pane (`rex run -w WINDOW --split right`), and close uses `session.close_window`.
  Session rows set both to "", so the same actions act on the whole session.
- The keywords are workflow settings (`list_keyword`, `new_keyword`), with the defaults `rxl` and `rxn`.

## Rules

- Change the files in `src/` (or the layout in `build.py`), run `python3 build.py`, and commit them
  with `workflow/info.plist`. A line `{{name.ext}}` in a file includes the file `name.ext` from `src/`.
  Keep every file name in `src/` unique.
- Keep the node IDs stable: `uid()` counts objects in order. Add a new object at the end of the layout,
  or accept that the IDs after it change.
- A row that leads into another Script Filter must send `arg: ""`. Alfred types the arg into the next search field.
- Put every variable that later steps need into each row's `variables`, and into each mod's `variables` too.
  A mod's `variables` replace the row's.
- In a confirm list for a destructive action, the safe row comes first.
- Clear the session cache (`rm -f "$cache_file"`) after an action that changes sessions.
- Look and feel follows macOS: Title Case titles that start with a verb, short subtitles without a final period,
  one SF Symbol per row type in neutral gray, red only for destructive actions.
  Key hints go in the mod subtitles, not in the main subtitle.
- The readme in `build.py` follows the Alfred Gallery Style Guide (https://alfred.app/submit/styleguide/):
  `## Setup`, then `## Usage` with "via the `KEYWORD` keyword", a screenshot, and `<kbd>` key lists.
- Scripts run with `/bin/zsh --no-rcs` and Alfred's minimal environment. Set `PATH` in the script. Rex is in
  `~/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS`.

## Test

Run an inline script the way Alfred does, with a clean environment and the variables of the step:

```sh
J=$(plutil -convert json -o - workflow/info.plist)
script() { print -r -- "$J" | jq -r --arg t "$1" '.objects[] | select(.config.title == $t) | .config.script'; }
env -i HOME=$HOME /bin/zsh --no-rcs -c "$(script 'Open Rex Session')" zsh "" | jq .
env -i HOME=$HOME host=local host_name="This Mac" session_name=demo \
  /bin/zsh --no-rcs -c "$(script 'Close This Session?')" zsh "" | jq .
```

- Test actions that change state (create, rename, run, close) on a temporary session, for example
  `rex new rexfred-test`, and close it after the test.
- To test the "several hosts" path without a real host, define a `rex` shell function in the test
  that returns a fake `rex hosts --json`.

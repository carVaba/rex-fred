<p align="center">
  <img src="workflow/icon.png" width="128" alt="Rex Fred icon">
</p>

<h1 align="center">Rex Fred</h1>

<p align="center">
  Open, create, rename and close Rex sessions from Alfred.<br>
  On this Mac and on your other Macs.
</p>

<p align="center">
  <a href="https://github.com/carVaba/rex-fred/releases/latest"><b>Download</b></a> ·
  <a href="#how-to-use">How to use</a> ·
  <a href="#troubleshooting">Troubleshooting</a>
</p>

<p align="center">
  <img src="docs/demo.gif" width="680" alt="Rex Fred demo">
</p>

> Using Raycast instead? The same features are in [Rex Sessions](https://github.com/carVaba/rex-raycast), the Raycast extension.

## Features

- Find any Rex session as you type, with its tab count.
- See which sessions need you: “Claude needs permission”, “Claude is working”, or “Claude is done”. Sessions that wait for you come first.
- Create a session and open it at once.
- Start Claude, or any command, in a new tab of a session.
- Rename and close sessions. Closing always asks first.
- Works with remote Macs. If you have only one Mac, the host step disappears.

## Install

1. [Download `Rex-Fred.alfredworkflow`](https://github.com/carVaba/rex-fred/releases/latest).
2. Double-click it, then click **Import** in Alfred.

**You need:** [Alfred](https://www.alfredapp.com) 6 with the Powerpack, and the Rex app.

**Setup:** in the Rex app, turn on **Remote Control**. Rex Fred uses it to bring a session to the front.

## How to use

### `rxl`: your sessions

<img src="workflow/images/rxl.png" width="560" alt="Rex sessions with their status">

| Press | To |
|---|---|
| <kbd>↩</kbd> | Open the session in Rex |
| <kbd>⌘</kbd><kbd>↩</kbd> | Rename it |
| <kbd>⌥</kbd><kbd>↩</kbd> | Run a command in a new tab. The first suggestion is `claude --name <session>` |
| <kbd>⌃</kbd><kbd>↩</kbd> | Close it. Rex Fred asks first |
| <kbd>⇥</kbd> | Show its tabs, with their names, folders, and status. <kbd>↩</kbd> on a tab opens Rex on that tab |
| On a tab: <kbd>⌘</kbd><kbd>↩</kbd> / <kbd>⌥</kbd><kbd>↩</kbd> / <kbd>⌃</kbd><kbd>↩</kbd> | Rename the tab / run a command in a new pane beside it / close the tab (asks first) |

<img src="workflow/images/tabs.png" width="560" alt="The tabs of a Rex session">

### `rxn`: a new session

| Press | To |
|---|---|
| <kbd>↩</kbd> | Create the session and open it |
| <kbd>⌘</kbd><kbd>↩</kbd> | Create it and start Claude in it |

### Other Macs

Rex Fred reads your Rex hosts (`rex hosts`). With one or more remote hosts, `rxl` and `rxn` ask for the host first.
Each remote host shows the logo of its system: macOS, Linux, or Windows.

### What the icons mean

| Icon | Meaning |
|---|---|
| <img src="workflow/icons/this-mac.png" width="20"> | This Mac |
| <img src="workflow/icons/os-macos.png" width="20"> <img src="workflow/icons/os-linux.png" width="20"> <img src="workflow/icons/os-windows.png" width="20"> | A remote host on macOS, Linux, or Windows |
| <img src="workflow/icons/remote-host.png" width="20"> | A remote host with an unknown system |
| <img src="workflow/icons/session.png" width="20"> | A session |
| <img src="workflow/icons/session-waiting.png" width="20"> | A session that waits for you |
| <img src="workflow/icons/claude.png" width="20"> | Start Claude |
| <img src="workflow/icons/close.png" width="20"> | Close |

## Settings

Alfred Preferences → Workflows → Rex Fred → **Configure Workflow…**

| Setting | Default | What it does |
|---|---|---|
| Open Session Keyword | `rxl` | Shows your sessions |
| New Session Keyword | `rxn` | Creates a session |

## Troubleshooting

| You see | Do this |
|---|---|
| "Rex on … is not connected" | Open Rex, then try again. |
| Nothing happens when you open a session | In Rex, turn on **Remote Control**. |
| "Cannot Reach *host*" | Make sure that Mac is on and Rex runs there. Check with `rex hosts check`. |

## Contributing

Bug reports, ideas, and pull requests are welcome.
Fork the repo, make your change on a branch, and open a pull request to `main`.

## How it was made

Rex Fred was made by carVaba with the help of [Claude Code](https://claude.com/claude-code), an AI tool by Anthropic.

## License

[MIT](LICENSE) © carVaba

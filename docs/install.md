# Install

## Requirements

- An agent: [Claude Code](https://claude.com/claude-code) or [OpenCode](https://opencode.ai).
- Git and the GitHub CLI, authenticated through `gh auth login`.
- [herdr](https://herdr.dev) (the default backend; tmux also works), `uv`, and `jq`.

The first mate detects missing or outdated tools and offers to install or upgrade them after you approve.

## Set up

```sh
gh auth login
git clone https://github.com/timo-reymann/my-firstmate
cd my-firstmate
```

Link the three binaries from `contrib/` into a directory on your `PATH`.
`~/.bin` is only an example; any `PATH` directory works.

```sh
FIRSTMATE_DIR=/path/to/your/firstmate/clone
mkdir -p ~/.bin
ln -sf "$FIRSTMATE_DIR/contrib/firstmate" ~/.bin/firstmate
ln -sf "$FIRSTMATE_DIR/contrib/firstmate-herdr" ~/.bin/firstmate-herdr
ln -sf "$FIRSTMATE_DIR/contrib/firstmate-tui" ~/.bin/firstmate-tui
case ":$PATH:" in *":$HOME/.bin:"*) echo "~/.bin is on your PATH" ;; *) echo "add ~/.bin to your PATH" ;; esac
```

- `firstmate` opens the herdr screen; `firstmate --plain` stays in one terminal.
- `firstmate-herdr` builds the herdr screen directly.
- `firstmate-tui` is the read-only view that the screen's panes run.

Check that it works with `firstmate-herdr --check`, which reports what is missing and stops.
If the clone is not at `~/workspace/firstmate`, export `FIRSTMATE_DIR` with its path so the launchers find it.
More detail is in [contrib/README.md](../contrib/README.md).

## Start

Run `firstmate`, or start your agent in the clone; `AGENTS.md` takes over from there.

```sh
claude     # or: opencode
```

`firstmate` starts Claude Code unless you select OpenCode:

```sh
FIRSTMATE_AGENT=opencode firstmate
```

## Supported agents

Claude Code and OpenCode are supported equally as the primary agent.
They differ in how supervision wakes them: Claude Code uses [Stop hooks](watcher-continuity.md#claude-stop-hook), and OpenCode uses a TUI plugin.

Claude Code also has the optional [`/calm`](calm.md) toggle to hide transcript noise.

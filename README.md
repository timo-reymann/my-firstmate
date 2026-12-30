# my-firstmate (aka Timo's software factory)

![my-firstmate, aka Timo's software factory: talk to one agent, ship with a crew](docs/assets/banner.svg)

![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Linux-blue?style=flat-square)
[![standard-readme compliant](https://img.shields.io/badge/readme%20style-standard-brightgreen?style=flat-square)](https://github.com/RichardLitt/standard-readme)
[![License: MIT](https://img.shields.io/badge/license-MIT-green?style=flat-square)](LICENSE)

> My local software factory: talk to one agent, ship with a crew of coding agents.

This is a fork of [firstmate](https://github.com/kunchenguid/firstmate) by [@kunchenguid](https://github.com/kunchenguid), which is the base for this project.
I cherry-pick changes from it, build new features on top, and have dropped parts I will never use to keep it lean.

## Table of Contents

- [Background](#background)
- [Features](#features)
- [Install](#install)
- [Usage](#usage)
- [Documentation](#documentation)
- [Maintainers](#maintainers)
- [Thanks](#thanks)
- [Contributing](#contributing)
- [License](#license)

## Background

This is my local software factory.
I talk to a single agent, the first mate, and it runs a crew for me on my own machine.
It spawns coding agents in visible terminals, gives each a clean git worktree, supervises them, and hands back pull requests, merged local branches, or investigation reports.

There is no app to install and no service to host.
The cloned repository is the factory: `AGENTS.md`, skills, and shell scripts that a terminal coding agent follows.

### How it works

```mermaid
flowchart TD
    you([You]) <-->|requests, decisions, merge it| mate[First mate<br/>reads projects, writes briefs and state]
    mate -->|brief and steer| ship[Ship worker]
    mate -->|brief and steer| scout[Scout worker]
    mate -->|brief and steer| review[Review worker]
    ship & scout & review -.->|status files| mate
    ship --> pr[Pull request or local merge]
    scout --> report[Investigation report]
    review -->|verdict on the shipped branch| fix{Changes requested?}
    fix -->|yes, bounded rounds| ship
    fix -->|no| pr
```

Each worker is one agent in its own visible terminal and its own git worktree.

You chat with the first mate.
It routes each request to a crewmate in its own session endpoint and git worktree, supervises the fleet with a zero-token event-driven watcher, and brings you finished PRs, approved local merges, or investigation reports.
Optional secondmates extend this to persistent local or whole-home remote second mates, dispatch profiles let you steer which harness handles which task, and opt-in Relay lets the same fleet answer public mentions.
`codex-app` is not a runtime backend yet; [docs/codex-app-backend.md](docs/codex-app-backend.md) owns the Codex App boundary.

Full architecture - the supervision engine, worktree isolation, secondmates, dispatch profiles, project modes, optional Relay, fleet sync, and self-update - is in [docs/architecture.md](docs/architecture.md).

## Features

- **One liaison** - you talk only to the first mate; it dispatches, supervises, escalates real decisions, and reports outcomes.
- **A visible crew** - every worker runs in its own Herdr tab, tmux window, or Orca terminal that you can watch or type into.
- **Disposable worktrees** - each task runs in a clean [treehouse](https://github.com/kunchenguid/treehouse) or Orca worktree, so parallel work never collides.
- **Three task shapes** - ship tasks deliver changes, scout tasks investigate and report, review tasks verify a shipped branch and drive bounded fix rounds.
- **Delivery modes per project** - `no-mistakes`, `direct-PR`, or `local-only`, with optional merge autonomy and branch prefix.
- **The firstmate screen** - one Herdr tab with fleet activity on top, the first mate on the left, and the workers that need you first on the right.
- **Zero-token supervision** - a shell watcher sleeps on the fleet and wakes the first mate only when something needs attention.
- **Restart-proof** - all state is on disk and in the terminal backend, so a new session picks up where the last one stopped.
- **Strict project boundary** - the first mate reads your projects but does not write to them, outside [a few guarded operations](AGENTS.md#1-identity-and-prime-directives).
- **Boards for decisions** - plans, comparisons, and reports open as annotatable pages through the `lavish` skill.
- **Secondmates** - optional persistent supervisors with their own home, locally or over SSH.

## Install

You need [herdr](https://herdr.dev), `uv`, `jq`, and `claude` or `opencode`.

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
More detail is in [contrib/README.md](contrib/README.md).


### Install and launch

```sh
gh auth login
git clone https://github.com/timo-reymann/my-firstmate
cd my-firstmate
```

Then launch the recommended harness; AGENTS.md takes over from there:

```sh
claude
```

The `/calm` toggle on Claude Code, behind its default-off early-access function-hooks flag, hides supported transcript chrome, including canonically classified Firstmate operational user rows, while preserving all model context and session data.
Calm changes only presentation, not the user-role delivery, ordering, authority, persistence, or exports of the operational inputs it hides.
The preference persists for the effective Firstmate home, and toggling it off restores ordinary rendering.
[Calm's current behavior and supported limits](docs/calm.md) are separate from its [version-scoped maintainer evidence](docs/calm-mode-feasibility.md).

### Requirements

- A verified primary agent harness: Claude Code, Codex, OpenCode, Cursor Agent CLI, or Antigravity CLI (`agy`).
- Git and the GitHub CLI, authenticated through `gh auth login`.
- The CLI and dependencies for your selected runtime backend; this fork defaults to Herdr, and tmux remains the reference backend.

The first mate detects supported missing or outdated tools and offers their install or upgrade after you approve.
Backend-specific setup is linked in [Documentation](#documentation).

### Recommended harnesses

**Claude Code is the recommended harness** for running the primary firstmate session.
Claude Code uses tracked Stop and StopFailure hooks for [tokenless watcher re-arm and rewake](docs/watcher-continuity.md#claude-stop-hook), including API-error turn ends, and has a verified turn-end guard path when launched with its documented setup.

Codex and OpenCode are also verified and supported as primary harnesses; Codex uses bounded foreground checkpoints unless a home opts in to its model-free native Stop park, and OpenCode uses a TUI plugin, so both carry more harness-specific supervision tradeoffs than Claude Code.
Cursor Agent CLI is verified as a primary too, using a tracked project-scope `.cursor/hooks.json` whose `stop` hook parks on the watcher between turns, closest in shape to Claude Code's.
Launch it with `--trust`, or none of its project hooks load; it also has no turn-end hook in headless `cursor-agent -p`, so run the primary session interactively.
Antigravity CLI (`agy`) is verified as a primary too, using a tracked project-local `.agents/hooks.json` whose Stop hook parks on the watcher between turns like Cursor's.

## Usage

### Talk to it

```sh
> ahoy! look at my github project xyz, then fix the flaky login test and add dark mode

# firstmate checks its toolchain (asking your consent before installing or upgrading anything),
# clones the project under projects/ and spawns two isolated workers in the active backend.
# Minutes later:

  PR ready for review, captain: https://github.com/you/xyz/pull/42
  (fix flaky login test - risk: low - CI green)

> alright merge it
```

### Built-in skills

Firstmate ships these user-invocable built-in skills.
Claude uses the slash form shown here; codex uses the same names with `$`, such as `$afk`.

| Skill              | What it does                                                                                                                                  |
| ------------------ | -------------------------------------------------------------------------------------------------------------------------------------------- |
| `/afk`             | Enter away-mode supervision: a [supervision host](docs/configuration.md#supervision-host-configsupervision-host) beside the primary (on by default for Claude) or the daemon handles wakes while you step away; see the [away procedure](.agents/skills/afk/SKILL.md) for the posture and return contract |
| `/quiet`           | Keep routine wakes off main while staying and chatting; requested actions proceed now rather than waiting for your return. Where an [attended supervision host](docs/supervision-host.md#quiet-mode) already does this, it only says so; otherwise it starts the quiet daemon, which stays active through ordinary chat until `/quiet off` |
| `/ahoy`            | Recap visible session events since the prior real captain message plus visibly unanswered captain decisions, then guide the captain through any open decisions one at a time in agent-judged impact order; fall back to Bearings when invoked as the session's first real captain message |
| `/bearings`        | Generate a concise four-section chat digest from bounded fleet state, including registered remote-home ledgers and measured follow-up for owned contributions; use `/bearings file` to also replace today's dated report in `data/`, and add `include PRs` for live GitHub enrichment |
| `/lavish-url <url> [--mobile]` | Capture an http or https page without URL credentials, public or local, into an annotatable Lavish review snapshot with `[Fix Layout]`, `[Update Text]`, and `[Mobile Bug]` chips and project-aware element labels; add `--mobile` for mobile emulation. Feedback returns as a notification and is filed to the backlog of the registered project that owns the site, or surfaced for a decision when the site's project is not certain |
| `/updatefirstmate` | Guardedly update the running firstmate and its secondmates - fast-forward, or reconcile a redundant post-squash-merge divergence - then persist and restart every live mate successfully left on the target commit - including already-current homes - with an honest re-read nudge only when restart cannot be proven |
| `/stow`            | Sweep the session for uncaptured durable knowledge, persist the open work records this session knows are unfiled or now wrong, curate tiered startup memory with decay and cold archival, enforce each home's budget or surface the required decision, cascade to registered second mates, and report what is safe to reset |
| `/invoke-cleaner`  | Clean up the home: tear down finished workers whose work has landed, archive Done backlog rows and ask you about the open rows in groups, remove Firstmate-owned temporary leftovers, then give a short overview and ask you to run `/compact` |

`/invoke-cleaner` carries a semantic `metadata.version` in its frontmatter, bumped in the same commit as any change to the skill or `bin/fm-clean.sh`; the skill's own Versioning section owns which part to bump.

Bearings invocation examples:

- `/bearings` returns the fresh four-section digest in chat only.
- Owned-contribution follow-up comes from the cached coverage projection; `include PRs` remains the opt-in for repository-wide live PR enrichment.
- `/bearings include PRs` keeps chat-only mode and opts into live PR enrichment.
- `/bearings file` replaces today's `data/status-report-<YYYY-MM-DD>.md` from scratch and links it from the four-section chat digest.
- `/bearings file include PRs` combines the dated report with live PR enrichment.

Agent-only reference skills live under `.agents/skills/` and are loaded by firstmate at the trigger points named in [`AGENTS.md`](AGENTS.md).

#### Two-tier skill layout

Firstmate's skills live in two separate places with different audiences:

- `.agents/skills/` - agent-loaded skills (this section's table, plus firstmate's agent-only reference skills). Every one of these assumes a live firstmate home and is meaningless, or actively misleading, installed anywhere else, so each carries `metadata.internal: true` in its frontmatter. That flag hides them from installer discovery (tools like the [skills.sh](https://skills.sh) `npx skills add` installer) without affecting how firstmate itself loads them - frontmatter metadata is inert to the agent's own skill loader.
- `skills/` - public, installer-facing skills meant to be installed standalone into any project, independent of firstmate.
  Each one is a self-contained skill with no dependency on firstmate's paths, tools, or vocabulary.
  Today that is `skills/stow`, a generic session-knowledge-sweep skill that routes findings by explicit instruction first, then existing local conventions, then a private `.stow-notes.md` fallback, and curates tiered entries through decay, local archival, and user-approved on-demand offload proposals.
  It intentionally shares no code with the firstmate-internal `.agents/skills/stow` it is named after, so the two can evolve independently.

## Documentation

- [docs/architecture.md](docs/architecture.md) - maintainer architecture for the crew, supervision, worktrees, secondmates, and project modes.
- [docs/configuration.md](docs/configuration.md) - environment variables, `FM_HOME`, runtime backend selection, optional Relay and its X and Discord setup steps, trusted external process-event adapter setup, the files you set, and harness support.
- [docs/extension-bindings.md](docs/extension-bindings.md) - maintainer architecture for the narrow trusted external `process-event-adapter/1` package, binding, handshake, and evidence boundary.
- [docs/remote-secondmates.md](docs/remote-secondmates.md) - current setup, routing, transfer, recovery, and safety behavior for whole-home remote second mates.
- [docs/calm.md](docs/calm.md) - current `/calm` behavior on Claude Code and its supported presentation limits.
- [docs/voice-relay.md](docs/voice-relay.md) - the optional spoken interface: setup on both machines, measured round-trip cost, what a spoken answer may read, and what this build does not do yet.
- [docs/fleet-ledger.md](docs/fleet-ledger.md) - the opt-in activity ledger outside tools can read to follow a home's tasks, and its record contract.
- [docs/wedge-alarm.md](docs/wedge-alarm.md) - configure the active alert for an away-mode escalation delivery that gets stuck.
- [docs/usage-warner.md](docs/usage-warner.md) - configure the opt-in local threshold warner for Claude usage windows.
- [docs/tmux-backend.md](docs/tmux-backend.md) - current setup and limits for the tmux reference backend.
- [docs/herdr-backend.md](docs/herdr-backend.md) - current setup, CI coverage, safety boundaries, and limits for the Herdr backend.
- [docs/orca-backend.md](docs/orca-backend.md) - current setup and limits for the experimental Orca backend.
- [docs/codex-app-backend.md](docs/codex-app-backend.md) - the current blocked Codex App backend boundary and rollout contract.
- [docs/verification/runtime-backends.md](docs/verification/runtime-backends.md) - active maintainer verification for runtime backend guarantees.
- [docs/gerrit-forge-integration.md](docs/gerrit-forge-integration.md) - maintainer architecture for the forge axis: why change-shaped review is not a forge variant, the mode/forge/shape composition test, and where responsibility for forge mechanics sits.
- [docs/external-review-forge.md](docs/external-review-forge.md) - maintainer architecture for `forge=external`, where a review tool uploads its own snapshot: the no-push invariant and its three layers, the personal backup remote, and the accepted residual.
- [docs/gitlab-merge-watch.md](docs/gitlab-merge-watch.md) - maintainer verification for watching and merging GitLab merge requests on arbitrary instances.
- [docs/gerrit-change-watch.md](docs/gerrit-change-watch.md) - maintainer verification for watching Gerrit changes read-only, and why the merge path refuses one.
- [docs/forgejo-tea-integration.md](docs/forgejo-tea-integration.md) - maintainer verification for watching and merging Forgejo/Gitea pull requests via `tea`.
- [docs/turnend-guard.md](docs/turnend-guard.md) - the primary session's current "no turn ends blind" backstop, scope, loop safety, and compatibility limits.
- [docs/verification/supervision.md](docs/verification/supervision.md) - active maintainer verification for session-start, guard, continuity, and wedge integrations.
- [docs/supervision-protocols/](docs/supervision-protocols/) - rendered primary-harness watcher protocols for Claude, Codex, OpenCode, Cursor, and unknown harness fallback.
- [docs/scripts.md](docs/scripts.md) - the `bin/` toolbelt reference.
- [docs/documentation-audiences.md](docs/documentation-audiences.md) - documentation audiences and the machine-checked placement boundary.
- [`AGENTS.md`](AGENTS.md) - the supervisor contract, role boundary, and routing index for conditional procedures.
- [CONTRIBUTING.md](CONTRIBUTING.md) - how to contribute, including the dev/test commands.

## Maintainers

[@timo-reymann](https://github.com/timo-reymann)

## Thanks

Thanks to [@kunchenguid](https://github.com/kunchenguid) for [firstmate](https://github.com/kunchenguid/firstmate).

## Contributing

Contributions are welcome - see [CONTRIBUTING.md](CONTRIBUTING.md) for the workflow, repo conventions, and how to run the tests.

## License

[MIT](LICENSE) © Kun Chen

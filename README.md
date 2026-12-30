# my-firstmate (aka Timo's software factory)

![my-firstmate, aka Timo's software factory: talk to one agent, ship with a crew](docs/assets/banner.svg)

![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Linux-blue?style=flat-square)
[![standard-readme compliant](https://img.shields.io/badge/readme%20style-standard-brightgreen?style=flat-square)](https://github.com/RichardLitt/standard-readme)
[![License: MIT](https://img.shields.io/badge/license-MIT-green?style=flat-square)](LICENSE)

> My local software factory: talk to one agent, ship with a crew of coding agents.

This is a fork of [firstmate](https://github.com/kunchenguid/firstmate) by [@kunchenguid](https://github.com/kunchenguid), which is the base for this project.
I cherry-pick changes from it, build new features on top, and have dropped parts I will never use to keep it lean.

## Background

I talk to a single agent, the first mate, and it runs a crew for me on my own machine.
It spawns coding agents in visible terminals, gives each a clean git worktree, supervises them, and hands back pull requests, merged local branches, or investigation reports.
There is no app to install and no service to host: the cloned repository is the factory.

![You talk to the first mate, which briefs scout, ship and review workers; reviews send changes back to the ship worker or approve the pull request.](docs/assets/how-it-works.svg)

## Features

![The firstmate screen with invented example data: fleet activity on top, the first mate chat on the left, the workers and a live view on the right.](docs/assets/screen.svg)

*The firstmate screen (illustration with invented data).*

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

You need [Claude Code](https://claude.com/claude-code) or [OpenCode](https://opencode.ai), Git, an authenticated GitHub CLI, [herdr](https://herdr.dev), `uv`, and `jq`.

```sh
gh auth login
git clone https://github.com/timo-reymann/my-firstmate
cd my-firstmate
claude     # or: opencode
```

The [install guide](https://timo-reymann.github.io/my-firstmate/install/) has the launchers and the firstmate screen.

## Usage

```sh
> work on ticket ABC-123, and address the review comments on PR 57

  PR ready for review, captain: https://github.com/you/xyz/pull/58
  (ABC-123 - risk: low - CI green, review verified)
  PR 57 updated: 3 comments fixed and answered, CI green.

> merge both
```

The [usage guide](https://timo-reymann.github.io/my-firstmate/usage/) lists the built-in skills.

## Documentation

The full documentation is at **[timo-reymann.github.io/my-firstmate](https://timo-reymann.github.io/my-firstmate/)**.

- [Configuration](https://timo-reymann.github.io/my-firstmate/configuration/) and [architecture](https://timo-reymann.github.io/my-firstmate/architecture/)
- Backends: [Herdr](https://timo-reymann.github.io/my-firstmate/herdr-backend/), [tmux](https://timo-reymann.github.io/my-firstmate/tmux-backend/), [Orca](https://timo-reymann.github.io/my-firstmate/orca-backend/)
- [Remote second mates](https://timo-reymann.github.io/my-firstmate/remote-secondmates/) and the [wedge alarm](https://timo-reymann.github.io/my-firstmate/wedge-alarm/)
- [Working on firstmate itself](https://timo-reymann.github.io/my-firstmate/development/)

## Maintainers

[@timo-reymann](https://github.com/timo-reymann)

## Thanks

Thanks to [@kunchenguid](https://github.com/kunchenguid) for [firstmate](https://github.com/kunchenguid/firstmate).

## Contributing

This is my private fork.
It is public for transparency, and you can steal what you want, but I do not accept contributions.

## License

[MIT](LICENSE) © Kun Chen

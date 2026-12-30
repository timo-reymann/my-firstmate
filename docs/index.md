# my-firstmate (aka Timo's software factory)

![my-firstmate, aka Timo's software factory: talk to one agent, ship with a crew](assets/banner.svg)

My local software factory: talk to one agent, ship with a crew of coding agents.

This is a fork of [firstmate](https://github.com/kunchenguid/firstmate), which is the base for this project.
I cherry-pick changes from it, build new features on top, and have dropped parts I will never use to keep it lean.

I talk to a single agent, the first mate, and it runs a crew for me on my own machine.
It spawns coding agents in visible terminals, gives each a clean git worktree, supervises them, and hands back pull requests, merged local branches, or investigation reports.
There is no app to install and no service to host: the cloned repository is the factory.

## How it works

![You talk to the first mate, which briefs scout, ship and review workers; reviews send changes back to the ship worker or approve the pull request.](assets/how-it-works.svg)

## Features

![The firstmate screen with invented example data.](assets/screen.svg)

*The firstmate screen (illustration with invented data).*

- **One liaison** - you talk only to the first mate; it dispatches, supervises, escalates real decisions, and reports outcomes.
- **A visible crew** - every worker runs in its own Herdr tab, tmux window, or Orca terminal that you can watch or type into.
- **Disposable worktrees** - each task runs in a clean [treehouse](https://github.com/kunchenguid/treehouse) or Orca worktree, so parallel work never collides.
- **Three task shapes** - ship tasks deliver changes, scout tasks investigate and report, review tasks verify a shipped branch and drive bounded fix rounds.
- **Delivery modes per project** - `no-mistakes`, `direct-PR`, or `local-only`, with optional merge autonomy and branch prefix.
- **The firstmate screen** - one Herdr tab with fleet activity on top, the first mate on the left, and the workers that need you first on the right.
- **Zero-token supervision** - a shell watcher sleeps on the fleet and wakes the first mate only when something needs attention.
- **Restart-proof** - all state is on disk and in the terminal backend, so a new session picks up where the last one stopped.
- **Strict project boundary** - the first mate reads your projects but does not write to them, outside [a few guarded operations](../AGENTS.md#1-identity-and-prime-directives).
- **Boards for decisions** - plans, comparisons, and reports open as annotatable pages through the `lavish` skill.
- **Secondmates** - optional persistent supervisors with their own home, locally or over SSH.

## Where to start

- [Install](install.md) - requirements, launchers, and supported agents.
- [Usage](usage.md) - talking to the first mate and the built-in skills.
- [Configuration](configuration.md) - the local operating choices and their schemas.
- [Architecture](architecture.md) - supervision, worktree isolation, secondmates, and delivery modes.
- [The bin/ toolbelt](scripts.md) - what each script does.
- [Herdr backend](herdr-backend.md) - the runtime behind the firstmate screen.

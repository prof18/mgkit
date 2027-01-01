# mgkit

An opinionated toolkit for building software with AI agents. Roast the idea, plan it so a cheap agent can build it, execute, review, ship. Works in Claude Code, Codex, OpenCode and Pi.

## Why

mgkit encodes one way of working, and it is opinionated on purpose:

- **Talk before building.** Ideas get roasted and every decision is settled before a plan exists.
- **Plans are written for cheaper agents.** A strong model plans; a cheaper one implements without having to make judgement calls.
- **Plans are HTML; progress is a `TODO.md`.** Easy to read for humans, easy to follow for agents, one source of truth for progress.
- **Test first.** Behaviour changes start with a failing test.
- **Review the whole change.** Every change gets a graded review-and-fix once it is complete, not before every commit.
- **Your repository stays yours.** Skills stage explicit paths only, never commit plans, and never push unless you ask.

## Pipeline

```
roast ──▶ plan / plan-max ──▶ plan-review ──▶ [you check the plan] ──▶ execute-plan ──▶ review-and-fix ──▶ [you review the code] ──▶ plan-to-docs
          └───────────────────────────────── build runs all of this end to end ─────────────────────────────────┘
```

With a Plannotator Inbox tool in the session, roast rounds, checkpoints and escalations go to the Inbox instead of the chat.

## Skills

| Skill | What it does | Use it when |
|---|---|---|
| `roast` | Critiques an idea, questions you in rounds until every decision is settled, hunts for a name, writes a roast file | You are about to start something new or want your requirements challenged |
| `plan` | Writes a small feature plan as one standalone HTML file | The change is small and contained |
| `plan-max` | Writes a plan folder: HTML index, one file per milestone, `TODO.md` | The work is big, multi-part, or spans sessions |
| `plan-review` | Reviews a plan and fixes it in place, repeating passes until one comes back clean (at most 4) | Before executing any plan |
| `execute-plan` | Implements a small plan in one run, or a big plan task by task from `TODO.md`, then runs a repeating review-and-fix on the whole change | A reviewed plan is ready |
| `review-and-fix` | Bounded review passes that grade findings and fix only confirmed ones, repeating until one comes back clean (at most 3) | Before a commit, a merge, or after a large change |
| `build` | Runs plan, plan-review, execute-plan and review-and-fix, stopping twice for you; moves a named ticket to in progress | You want a feature taken end to end |
| `quick` | Implements a small, clear change without a plan (test first, gate, commit), then runs a repeating review-and-fix and stops for you; switches to `build` on its own, without asking, if the change is or grows too big; moves a named ticket to in progress | The change is easy and a plan would cost more than the work |
| `squash` | Tidies a branch's commits into the shape that reads best: fixes fold into the commit they fix, separate concerns stay separate, the code stays identical | Review left fix commits on top of the work |
| `land` | Fast-forwards the primary checkout to a worktree branch (rebasing and rerunning the gate if needed), removes the worktree and branch, marks the ticket done | You approved the code and want it merged locally |
| `orchestrate` | Experimental. Runs mgkit workers as their delegate: spawns one background session per ticket (in an hc terminal when the orchestrator itself runs in one) with `build`, or with `quick` for a small ticket, answers their questions, passes their checkpoints, reviews their change blind, merges only when allowed. Workers run on the agent that runs it: Claude Code, or Pi inside an hc terminal. | You want agents to work through tickets without you at every checkpoint |
| `plan-to-docs` | Turns finished plans into present-tense docs written from the code, points `AGENTS.md` at them, and deletes the plans | A plan is done and should become documentation |
| `explain-commit` | Visual walkthrough of a commit, range, PR or diff | You need to understand a change |
| `worktree-task` | Does a task in an isolated Git worktree, merges it back, cleans up | You want work isolated from your checkout |
| `renovate-update-loop` | Processes Renovate update PRs locally, one by one, with full validation | Dependency updates piled up |
| `renovate-pr-pass` | Merges green Renovate PRs and triggers rebases for blocked ones | Quick pass over Renovate PRs on GitHub |

## Review panel

`plan-review` and `review-and-fix` review with a panel when more than one agent CLI is installed. The agent you are talking to is the driver. Every other CLI among [Claude Code](https://claude.com/claude-code), [Codex](https://github.com/openai/codex) and [Pi](https://pi.dev) reviews the same plan or diff read-only and in parallel. Then the driver moderates up to 3 rounds in which the seats agree with or object to its decisions. The driver makes every change and has the final word; objections still open come to you.

For code reviews, the discussion shows up in [Difftray](https://difftray.app/): every seat comments under its own name, the driver answers each finding, and comments you add there are picked up in the next round.

Seats use each CLI's default model; the Codex seat skips your `config.toml` so it gets no MCP servers, which means Codex's built-in default. To pin one, or to change the seats, create `~/.config/mgkit/panel.conf`:

```
MGKIT_PANEL_SEATS=claude codex pi
MGKIT_PANEL_CODE_ROUND1_ONLY=codex
MGKIT_PANEL_CODEX_MODEL=
MGKIT_PANEL_CODEX_EFFORT=low
MGKIT_PANEL_PI_MODEL=zai/glm-5.3
MGKIT_PANEL_PI_FALLBACK_MODEL=xai/grok-4.7
MGKIT_PANEL_PI_EXTENSIONS=
MGKIT_PANEL_TIMEOUT=
```

When the pi seat fails, for example on a rate limit or a stall that hits the timeout, it runs once more with `MGKIT_PANEL_PI_FALLBACK_MODEL`, and the report names the fallback and why it was needed. The pi seat runs with every extension off; list in `MGKIT_PANEL_PI_EXTENSIONS` the ones it needs, such as an extension that provides a model's provider. A seat is stopped after `MGKIT_PANEL_TIMEOUT` seconds, one hour by default; `0` turns the limit off. `MGKIT_PANEL_CODEX_EFFORT` sets the Codex seat's reasoning effort, since it does not read the one in your `config.toml`. A seat named in `MGKIT_PANEL_CODE_ROUND1_ONLY` reviews code in round 1 only and sits out the later rounds, which saves its quota; plan reviews keep every round. With no other CLI installed, both skills review on their own as before. The panel's round cap takes inspiration from [hamen/ship-feature](https://github.com/hamen/ship-feature).

## Delegated mode (experimental)

A worker session runs `build`, `quick`, `plan` or `plan-max` in delegated mode when the first line of its first message is a spawn line. An orchestrator session running the `orchestrate` skill then answers its questions and passes its checkpoints in your place, and escalates to you what its docs cannot settle and every checkpoint it cannot pass. Without the line, the worker skills behave as before.

```
mgkit delegated mode: delegate=<address>; via=<hc|session>; key=<key>; project=<project>; mode=<pr|local>; push=<yes|no>; squash=<yes|no>; wait=<hours>h; base=<branch>; ticket=<id, link or path>
```

Approvals travel only as direct session messages that name the request they answer; issue and PR comments are the record, never the signal. It currently needs Claude Code background sessions. The protocol is in `skills/build/references/delegated.md` and may change between 0.0.x releases.

In delegated mode the delegate's blind review at checkpoint B is the code review: a worker runs no review of its own for `quick` and for a single-file plan, and one single pass for a plan folder. Only a confirmed finding of medium severity or worse opens a new round, and later rounds review only what changed. Every checkpoint B request carries a `proof:` line. Over hc, the orchestrator starts a fresh session for the build once it approved the plan.

## Install

Full details, local-checkout installs and isolated checks: [docs/harnesses.md](docs/harnesses.md).

**Claude Code**

```
/plugin marketplace add prof18/mgkit
/plugin install mgkit@mgkit
```

Skills are invoked as `/mgkit:<skill>`.

**Codex**

```
codex plugin marketplace add prof18/mgkit
codex plugin add mgkit@mgkit
```

Mention skills with `$<skill>`.

**OpenCode** — add to `opencode.json` and restart:

```json
{ "plugin": ["mgkit@git+https://github.com/prof18/mgkit.git"] }
```

Ask for a skill by name ("use the execute-plan skill on …").

**Pi**

```
pi install git:github.com/prof18/mgkit
```

Skills are invoked as `/skill:<skill>`.

**Other tools** — `npx skills add prof18/mgkit`, or copy `skills/` into your tool's skills directory.

## Plans

- Small plans: `plan/<YYYY-MM-DD>-<slug>.html`. Big plans: `plan/<YYYY-MM-DD>-<slug>/`. Roast decisions: `plan/<YYYY-MM-DD>-<slug>.roast.md`. A repository can hold many plans.
- Plans are never committed, and mgkit never edits your ignore files.
- Want plans somewhere else? Say so in your own `AGENTS.md` or `CLAUDE.md`; the skills treat these locations as defaults.

## Credits

The question rounds in `roast` are adapted from the `grilling` skill in [mattpocock/skills](https://github.com/mattpocock/skills) (MIT). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Status

0.0.x: a personal toolkit, used daily, expect changes.

## License

MIT. Includes adapted third-party material, see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

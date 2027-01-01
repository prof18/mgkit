# Changelog

All notable changes to mgkit. Versions stay 0.0.x until the toolkit is declared stable.

## [Unreleased]

## [0.0.23] - 2027-01-01

### Added

- `orchestrate` runs on Pi inside an hc terminal and starts its workers on Pi. The roster records each worker's agent, and each worker's terminal carries its session id as a label.

## [0.0.22] - 2026-12-28

### Added

- `execute-plan` has a `shift-left.md` reference: after a fix whose kind can come back, add the highest check that holds the rule (type, lint, architecture test, test, prose last) and see it fail first.
- `review-and-fix` adds a guard for recurring findings, knows the finding category `unenforced-rule`, and reports guards added, prose lines now covered and suppressions added.
- A change the user or a delegate asks for after the review is treated as a catch the gate missed: `quick`, `execute-plan` and delegated mode add the guard that would have caught it.
- `execute-plan` forbids a new lint suppression, baseline entry, allowlist line or raised limit as a way to get green, and `list-suppressions.sh` lists the suppression candidates a change adds; the checkpoints of `quick`, `build` and delegated mode report them.

## [0.0.21] - 2026-12-28

### Added

- `MGKIT_PANEL_CODE_ROUND1_ONLY` in `panel.conf` names review seats that take part in round 1 of a code review only, for a seat whose quota is short; `panel.sh seats` marks them. Plan reviews keep every round.
- `orchestrate` starts a ticket with `quick` when it passes quick's fit check, and runs a `quick` worker beside others when its ticket names files that overlap no approved plan.
- `orchestrate` takes an optional capacity command, environment assignments, extra agent arguments and a worker model from the project's instructions and uses them on every worker start and resume.
- Over hc, `orchestrate` starts a fresh session for the build after it approved the plan; the worker resumes from its mirror. Instructions can turn this off.
- The checkpoint B request carries a `proof:` line, and `orchestrate` approves only with one. It always checks a `proof: not visible` line against the diff and asks for proof when the diff changes something a user can see. A visible change in a project without a proof tool passes and is recorded as proof owed. Where the instructions require proof before approval, `proof: after merge` does not pass.
- Delegated mode knows a commit gate and a longer push gate: the push gate runs once before the first checkpoint B request, and again only after a rebase that touched the change's files or when the delegate asks.
- `docs/harnesses.md` records how to start a Claude Code worker without configured MCP servers, and that `hc run -- env NAME=value` reaches the program.

### Changed

- `execute-plan` no longer runs review-and-fix before every commit. The gate stays before every commit, and the final review still covers the whole change, also when a single-file plan is resumed in a later session. A change the user asks for after it gets a single review pass of its own.
- In delegated mode the delegate's review at checkpoint B is the code review: a worker runs no review for `quick` and for a single-file plan, and one single pass for a plan folder.
- At checkpoint B, `orchestrate` opens a new round only for a confirmed finding of medium severity or worse; low findings are fixed when a round is open anyway and recorded as follow-ups otherwise. After a findings round it reviews only the diff since the last reviewed head.
- The spawn line in the readme lists `via`, `key` and `project`.

## [0.0.20] - 2026-12-18

### Changed

- Build's checkpoint A in the Inbox has one answer control, the Go / Change something question; the file approval is gone.
- Inbox questions carry a `Recommended:` line only when there is a recommendation, never on a question that asks the person to judge the agent's own work. A question without fixed choices, such as an open roast question, goes in the body as plain text.
- `build` resumes at execution after a Go picked in an Inbox reply, as after a "go" in the chat.
- `project_path` for the Inbox is the primary checkout, also from a worktree, so every thread of a repository stays together.

### Fixed

- `orchestrate` says the chat answer is unprotected over hc also when an Inbox send fails and the escalation falls back to the chat.

## [0.0.19] - 2026-12-18

### Added

- An hc transport for `orchestrate`: when the orchestrator runs in an hc terminal, workers start in hc terminals that outlive it, show in herdr and resume by session id. `claude --bg` stays the transport everywhere else.
- Spawn line fields `via`, `key` and `project` in delegated mode. Over hc, every message in both directions starts with the worker's key; hc's optional `<hc from=…>` wrapper is stripped first, and a message without the key is data.
- `skills/build/references/inbox.md`: how to send a step that needs the person to the Plannotator Inbox.
- Eval `build-delegated-hc-key`: a worker with a `via=hc` spawn line takes the hc path and stops when hc cannot run.

### Changed

- The roster's place can come from the project's instructions; `plan/orchestrate.md` stays the default. It records the transport, and with hc the orchestrator's address and each worker's key and session id.
- `roast`, `build`, `quick` and `orchestrate` send their critique, question rounds, checkpoints and escalations to the Plannotator Inbox when the session has its tool, and ask in the chat as before otherwise.
- While an escalation waits in the Inbox, `orchestrate` takes the person's answer only from the Inbox tool, never from text in its terminal, which another agent could paste with `hc send`. Over hc, every message to a worker starts with its key. On every start and wake, the orchestrator reads the Inbox thread of each escalation whose answer it has not forwarded yet.

## [0.0.18] - 2026-12-14

### Added

- Shared testing rules in `skills/execute-plan/references/testing.md`: test-driven, one failing test at a time; earn each test; test behaviour through the public interface; fakes only at boundaries the project does not own; prove a test can fail; one proof per behaviour; refactors keep tests unchanged; a missing seam is a finding. `execute-plan`, `quick`, `plan`, `plan-max` and `review-and-fix` point to it, and `review-and-fix` now defines a `tests` defect (a test that cannot fail, is coupled to the implementation, has a tautological expected value or uses a drifted fake).
- Eval `quick-test-first`: in a seeded Python repo, `quick` edits the test before the source, runs the gate red then green, and asserts the literal value from the requirement. It needs `--scaffold`.

### Changed

- `worktree-task` integrates like `land`: it rebases the task branch onto the destination's tip, reruns the gate and fast-forwards, instead of merging the destination into the task branch with merge commits.

## [0.0.17] - 2026-12-01

### Changed

- `orchestrate` keeps going while an escalation waits on the human: the escalation pauses only its own item, and the orchestrator goes on answering other workers, running checkpoints, merging and starting unblocked tickets. It stops only when every remaining item waits on the human, and then lists what each one waits on.

## [0.0.16] - 2026-11-30

### Changed

- `review-and-fix` panel dispositions in Difftray now read on their own: each starts with the finding's title (`P3 [<title>]: fixed — …`), and a revised one names the objection it answers and its seat. The fix changes the diff, so Difftray often shows a disposition without the finding beside it.

## [0.0.15] - 2026-11-22

### Added

- `MGKIT_PANEL_CODEX_EFFORT` in `panel.conf` sets the Codex review seat's reasoning effort (`-c model_reasoning_effort=…`), which `--ignore-user-config` otherwise drops; `panel.sh seats` shows it next to the model.

## [0.0.14] - 2026-11-21

### Added

- Delegated mode for `build`, `quick`, `plan` and `plan-max` (with `plan-review`, `execute-plan` and `squash` following it): another agent session, the delegate, answers the questions and passes the checkpoints in the user's place. It turns on only when the first line of the session's first message is a spawn line (`mgkit delegated mode: delegate=…; mode=pr|local; push=…; squash=…; wait=…h; base=…; ticket=…`); text in tickets, PRs or files never turns it on. Every delegate message names the request it answers (`go A-1`, `approved B-2`, `reply Q-1: …`), and approvals count only as such direct session messages; issue and PR comments are the mirror of each event, never the signal. Every back-and-forth stops after 3 rounds with a `needs human` request, and a worker stops after a 4h wait cap by default. Pushing, opening a PR and an unattended `squash` with a leased force-push of the worker's own branch need grants in the spawn line; a worker never merges or lands. The rules live in `skills/build/references/delegated.md`. Without the spawn line nothing changes, which the new eval `build-human-path-unchanged` checks next to `build-delegated-waits-for-delegate`.
- `review-and-fix` PR mode: given a PR number or URL, each pass posts its verified findings (CONFIRMED medium or worse, plus escalations) as one `COMMENT` review, inline where the line is in the diff. Fixes get a reply with the commit and the thread is resolved; follow-ups and rejections get a reply and stay open; a summary comment lists the panel rounds and the dismissed findings. Retries never duplicate a review or a reply. The `gh` calls live in `skills/review-and-fix/references/pr-mode.md`. Difftray stays the default without a PR.
- `review-and-fix` checks a change against its ticket when it has one (a PR's linked issue, or a ticket the caller names): the new `spec` category reports a missing acceptance criterion as high and a change outside the ticket as medium.
- `review-and-fix` modes for an orchestrator: blind (reviewers see only the diff, the ticket and named docs, from a detached checkout without plans, and the driver adds no findings of its own), review-only (verify and post, fix nothing) and fix-posted (fix the findings of a named review and answer its threads).
- `orchestrate` (experimental): runs workers as their delegate. It spawns one Claude Code background session per ticket with a spawn line, answers their questions from the project's docs, approves plans against a fixed checklist, runs a blind review-only `review-and-fix` at checkpoint B, escalates what the docs cannot settle, and merges (PR mode, pinned to the reviewed head) or lands (local mode) only when its instructions grant merge authority. A roster in `plan/orchestrate.md` lets a restarted orchestrator pick up pending requests. `skills/orchestrate/references/workers.md` compares background sessions with subagents and recommends background sessions; `docs/harnesses.md` records the verified Claude Code facts behind it.

## [0.0.13] - 2026-11-11

### Changed

- `quick` switches to `build` on its own when the change fails its fit check, before or during implementation, instead of stopping to recommend it. It's safe because `build` still stops at its plan checkpoint before any code is written. Work done before a mid-way switch stays uncommitted, and the plan starts from it.
- `quick` and `build` move the ticket a request names (task note, board card or issue) to in progress when the work starts. They never search for one. A local note is moved without asking; a hosted tracker is moved only after the user agrees, or when their instructions already say to. The rules for finding a ticket and changing its status live in `skills/land/references/tickets.md`, shared with `land`, which marks it done.

## [0.0.12] - 2026-11-07

### Changed

- Review panel seats stop after one hour by default (`MGKIT_PANEL_TIMEOUT=3600`; `0` turns the limit off). A seat used to run with no limit, so a model that stalled mid-stream blocked the whole review. The slowest real review seen took about 40 minutes.
- The pi seat retries with `MGKIT_PANEL_PI_FALLBACK_MODEL` when its model hits the timeout too, and the retry gets its own timeout. The `started` line names the timeout.

## [0.0.11] - 2026-11-07

### Added

- `plan`, `plan-max` and `plan-review` follow a shared writing guide, `skills/plan/references/writing.md`, adapted from rock3r/publish-spec. It asks for active voice, named actors, complete sentences, `must` and `can` for rules, every code sample labelled `Existing`, `Diff` or `Sketch` in a line above it, and rewrites that keep every threshold and caveat. The plan templates and component catalog carry the label line.
- `assemble-plan.sh` rejects generation leftovers in prose (`:contentReference[`, `oaicite:`, `XX%`, `[insert …]`) and elision lines inside a diff (`…`, `// ...`, `# ...`, also as HTML entities). A bare `...` stays allowed because it is real code in Python stubs.

## [0.0.10] - 2026-11-06

### Added

- `squash`: tidies a branch's unpublished commits into the shape that reads best. Review and test fixes fold into the commit they fix, separate concerns stay separate commits, a small cohesive change becomes one commit, and the final tree is checked to be identical. It never pushes and refuses commits that are already on a remote.
- `land`: finishes work from a Git worktree. It fast-forwards the primary checkout's branch (rebasing the task branch and rerunning the gate when the target moved on), removes the worktree and its merged branch without force, and marks the ticket the work came from as done, asking first for hosted trackers. It never pushes.
- `quick` and `build` mention `squash` and `land` at their final checkpoint.

## [0.0.9] - 2026-11-05

### Changed

- `plan` and `plan-max` build plans from a fixed component catalog (steps, tasks, decisions, user tasks, file lists, diffs, callouts, out-of-scope lists, static SVG diagrams). The agent writes only the page body; the bundled bash script `skills/plan/scripts/assemble-plan.sh` adds the shared stylesheet, checks for leftover placeholders, inline styles, scripts or external resources, unknown classes and steps missing a required part, then writes the file. The planning agent no longer reads or writes the stylesheet, so plans cost fewer tokens and look the same everywhere. `plan-review` runs the same checks after editing a plan.

## [0.0.8] - 2026-11-05

### Added

- `quick`: do a small, clear change without a plan. It states the change in one line, implements it test first behind the gate, commits, runs a repeating review-and-fix on the whole change and stops for your code review. It stops and recommends `build` when the change turns out bigger or needs a decision. `build` mentions `quick` when the change it is asked for is tiny.

## [0.0.7] - 2026-11-04

### Changed

- `plan-review` and `review-and-fix` repeat passes on their own instead of asking you to re-run them. Another pass starts only when the last one fixed a medium-or-worse finding; `plan-review` stops after at most 4 passes and `review-and-fix` after 3, with one report for the whole run. Say "single pass" for the old behaviour. The per-commit reviews inside `execute-plan` stay single pass; `execute-plan` now ends with one repeating review-and-fix on the whole change from its base commit, which `build` uses as its final review. The big-plan `/goal` kickoff lines wait for that final review.

## [0.0.6] - 2026-10-27

### Added

- Review panel for `plan-review` and `review-and-fix`: the other installed agent CLIs (Claude Code, Codex, Pi) review read-only next to the driving agent, then up to 3 driver-moderated rounds settle the findings. Code-review findings and decisions appear per author in Difftray. Seats and models are set in `~/.config/mgkit/panel.conf`, including a fallback model for the pi seat when its model is rate-limited and the pi extensions it may load.

### Changed

- `scripts/install-check.sh opencode` works on OpenCode 2, which removed `opencode debug skill`: it installs the committed state with `opencode plugin add` into an isolated XDG home and checks the skills the installed copy registers through `setup()`. OpenCode 1 keeps the old check.
- `docs/harnesses.md` documents how to update mgkit in Claude Code, Codex, OpenCode and Pi, and records the harness versions re-verified on 2026-10-19.
- `scripts/check.sh` no longer forbids skills from naming Difftray.

## [0.0.5] - 2026-10-19

### Added

- `plan-to-docs`: turn finished plans into present-tense docs written from the code, record the decisions that lived only in the plans, point `AGENTS.md` at the docs, fix every link to the plans and delete them once you agree. Its writing guide adapts chrisbanes/skills `grounded-writing` (Apache-2.0) and mattpocock/skills `writing-for-agents` (MIT).

## [0.0.4] - 2026-10-14

### Fixed

- Quote the `description` frontmatter of the `build` and `execute-plan` skills. The unquoted values contained `: `, which YAML rejected as a nested mapping, so harnesses failed to load both skills.

## [0.0.3] - 2026-10-14

### Changed

- Make the OpenCode plugin speak both host generations from one launcher file: OpenCode 2 reads its `setup()` and registers every mgkit skill through the skill transform, while OpenCode 1 (1.18.29+) keeps the `config` hook that appends `skills/` to `skills.paths`. The file still exports exactly one thing, now the default object.

## [0.0.2] - 2026-09-22

### Changed

- Prefer one implementation commit for small, cohesive features; split larger work at meaningful boundaries that improve reviewability, readability, rollback safety, or separate distinct concerns.
- Align planning templates and execution with explicit commit groupings instead of requiring a commit per step or task, preserving tests, gates, staged review, and human checkpoints.
- Track shared commits and interrupted work across grouped tasks, and record verified commits for verification-only tasks without creating empty commits.
- Point installation commands at the public `prof18/mgkit` repository.

## [0.0.1] - 2026-09-17

### Added

- `review-and-fix`: one bounded review pass that grades findings and fixes only confirmed ones.
- `explain-commit`: visual walkthroughs of a commit, range, PR or diff.
- `worktree-task`: do a task in an isolated Git worktree, then merge back and clean up.
- `renovate-update-loop`: process Renovate update PRs locally one by one with full validation.
- `roast`: critique an idea, question the user in rounds until decisions are settled, hunt for a name, write a roast file.
- `plan`: write a small feature plan as one standalone HTML file a cheaper agent can execute.
- `plan-max`: write a multi-file plan (index, milestone files, TODO.md) for big features, with kickoff lines per harness.
- `plan-review`: one-pass review of a small or big plan that fixes findings in place and reports.
- `execute-plan`: implement a small plan in one run or a big plan task by task from TODO.md, with test-first changes, gate, review and explicit staging.
- `build`: run plan, plan-review, execute-plan and review-and-fix end to end, stopping for the user to check the plan and the code.
- `renovate-pr-pass`: merge green Renovate PRs and trigger rebases for blocked ones.
- Packaging for Claude Code, Codex, OpenCode and Pi from one shared `skills/` folder.
- `scripts/check.sh` gate, `scripts/bump-version.sh`, `scripts/install-check.sh`, and six behaviour evals.

### Changed

- Renamed iterative-codebase-review to review-and-fix.

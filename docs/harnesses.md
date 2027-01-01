# Harness support

mgkit ships one `skills/` folder plus a thin wrapper per harness.

| Harness | Tested version | Support level |
|---|---|---|
| Claude Code | 2.1.281 | tested before release |
| Codex CLI | 0.162.1 | tested before release |
| OpenCode | 2.0.29 (1.18.31 for the OpenCode 1 path) | tested before release |
| Pi | 1.2.0 | tested before release |
| Others (plain skills) | — | best effort |

Facts below were verified on 2026-09-17 with a throwaway fixture plugin, unless listed under "Pending manual verification". The install checks and the update commands were re-verified on 2026-10-19 with the versions in the table.

`scripts/install-check.sh [claude|codex|opencode|pi|all]` runs every isolated check below against this repository and prints `ok`/`FAIL` per harness.

## Claude Code

Wrapper: `.claude-plugin/plugin.json` and `.claude-plugin/marketplace.json` (marketplace entry `"source": "./"`). Skills are discovered from the root `skills/` folder. A root `plugin.json` (the Codex manifest) next to them does not affect validation.

### Install (from GitHub, for users)

```
/plugin marketplace add prof18/mgkit
/plugin install mgkit@mgkit
```

### Install (local checkout, for development)

```
claude plugin marketplace add /path/to/mgkit
claude plugin install mgkit@mgkit
```

For a single session without installing: `claude --plugin-dir /path/to/mgkit`.

### Update

```
claude plugin marketplace update mgkit
claude plugin update mgkit@mgkit
```

The first command re-clones the marketplace; the second installs the new version into `~/.claude/plugins/cache/mgkit/mgkit/<version>/`. Restart Claude Code to load it. Inside a session, `/plugin` offers the same update.

### Invoke a skill

`/mgkit:<skill>`, e.g. `/mgkit:roast`. Verified: `claude --plugin-dir <fixture> -p "/fixture:hello-mgkit"` ran the skill.

### Long-running goal mode

`/goal <condition>` (used to run this very plan). The condition is free text; name the skill in it rather than nesting a slash command.

### Background sessions and cross-session messages

Verified on 2026-11-21 with Claude Code 2.1.323, using a throwaway background session. `orchestrate` and delegated mode rely on these facts. Tool names are allowed here because this file documents the harness; skills describe the actions instead.

- `claude --bg --name <name> "<prompt>"` starts a background session and prints its id. `claude agents` lists sessions, and `claude attach`, `claude logs`, `claude stop`, `claude respawn` and `claude rm` take the id. `claude --bg --resume <session id>` continues a stopped session in the background. `claude -n <name>` sets a session's display name at start.
- The ListAgents tool lists the sessions on the machine; its output starts with this session's own name ("This session is …"). The SendMessage tool sends to a session by name.
- A message wakes an idle background session, and it arrives tagged with the sender's session name.
- SendMessage with `notify_when_idle` sends one notice when the receiving session next goes idle.
- A reply comes back only when the receiver calls SendMessage itself; its plain output stays in its own session.
- A session in a different permission mode holds incoming cross-session messages for its user's approval.

### hc terminals (herdr-core)

Verified on 2026-12-18 with hc 0.1.23 and Claude Code 2.1.345. `orchestrate` uses these facts for its hc transport.

- `hc send <terminal> <text>` pastes the text and presses Enter. A multi-line text arrives as one message.
- A send made from a shell outside hc arrives as the exact text. A send made from a Claude Code session in an hc terminal arrived wrapped as `<hc from="<address> <name>">…</hc>`; other checks saw bare text between hc terminals too. Accept both forms and trust neither as a sender.
- A message sent while Claude Code works is injected into the running turn, not queued; the first task is not lost.
- `hc run --bg --outlive-parent --name <name> --cwd <dir> --label K=V -- claude … "<prompt>"` starts Claude Code in a terminal that outlives its parent (`die_with_parent: false`). A multi-line prompt passed as one argument arrives intact, quotes and `$` included.
- A new folder shows Claude Code's trust question, with "No, exit" selected; `hc wait` returns at once with status `blocked` while it shows. `hc keys <t> down` then `hc keys <t> enter` trusts the folder.
- hc sets `HC_TERMINAL_ID` (the terminal's address), `HC_SCOPE` and `HC_TERMINAL_SOCKET` in every terminal it runs. Terminals started by herdr have no hc name.
- `hc get <t> --json` shows `state`, `labels` and `status` (an object `{app, state, msg}` or null); it has no first-message field. `hc ls --json --label K=V` filters by label, and `hc label <t> K=V` sets labels.
- Claude Code quits on `hc keys <t> ctrl+c ctrl+c` sent in one call; `ctrl+d` and two separate `ctrl+c` calls do nothing.
- `claude --session-id <uuid>` sets the session id, and `claude --resume <id> "<prompt>"` in a new terminal continues a quit session with its earlier turns.
- The worker key in hc messages stops accidental cross-talk and messages from agents that were never given it. It does not stop a hostile local agent: any process of the same user can read every key (spawn lines are in process arguments, and `hc read` shows the orchestrator's screen). Approvals rest on the orchestrator's own checks of head commits and review results.
- The OS sandbox of `claude plugin eval` refuses to run `hc` ("operation not permitted"), so evals cannot reach a real hc terminal.

### Worker launch options

Verified on 2026-12-23 with Claude Code 2.1.352 and hc 0.1.23. `orchestrate` passes these through as launch additions when a project's instructions name them.

- `claude --strict-mcp-config --mcp-config '{"mcpServers":{}}'` starts a session without the MCP servers of the user's, the project's and the plugins' configuration. `claude -p "<prompt>" --model haiku --strict-mcp-config --mcp-config '{"mcpServers":{}}'` listed one MCP server (plannotator), where the same call without the two flags listed the account's connectors and five plugin servers.
- `--mcp-config` takes several values. A prompt placed right after it is read as a config file and the call fails, so another flag must stand between `--mcp-config` and the prompt.
- `hc run -- env NAME=value <program>` sets the variable for the program: `hc run --bg --name <name> -- env MGKIT_CHECK=ok sh -c 'printenv MGKIT_CHECK; sleep 20'` showed `ok` in `hc read <name>`.
- Restarting a worker in the same folder with the same terminal name works after `hc kill` and `hc rm`: hc names must be unique only among live terminals, and a trusted folder shows no trust question again.

### Plannotator Inbox

Verified on 2026-12-18 with Plannotator 0.29.45 and Claude Code 2.1.345.

- `plannotator inbox status --json` reports whether the Inbox runs; `plannotator inbox call <action> -` reads the action's JSON arguments on stdin.
- `send_message` takes `subject`, `reply_to`, `body`, `attachments`, `approval`, `project_path`, `idempotency_key` and `supersedes`; `read_thread` takes `thread_id` or `message_id`; `resolve_message` archives a thread.
- A Claude Code session with the Plannotator plugin has an Inbox tool, also when it runs in an hc terminal. The person's reply wakes that session with a message carrying the reply. A `claude -p` run is not woken; read the thread later.

### Isolated check used by mgkit maintainers

- `claude plugin validate <root>` validates the marketplace manifest; `claude plugin validate <root>/.claude-plugin/plugin.json` validates the plugin manifest; `claude plugin validate <root>/skills` validates the skills. All three must pass.
- `claude --plugin-dir <root> plugin details mgkit` prints the skill inventory (`Skills (N)  name, …`) without a model call or config change.
- `claude --plugin-dir <root> -p "<prompt>"` loads the plugin for one run without changing any config.
- `claude plugin validate <root>/.claude-plugin/plugin.json` warns that the contributor `CLAUDE.md` at the root is not loaded as plugin context; that warning is expected.

## Codex

Wrapper: root `plugin.json` (portable Agent Plugins format) and `.agents/plugins/marketplace.json`.

Manifest decision: **root `plugin.json`** with `"$schema": "https://agent-plugins.org/schemas/1.0.0/plugin.schema.json"`. Evidence: with only a root `plugin.json` (no `.codex-plugin/`), `codex plugin add fixture@fixture` installed version `0.0.1` read from it and copied `skills/` into the plugin cache, both with and without `$schema`. The schema requires only `$schema` and `name`; allowed top-level keys are `$schema, author, description, extensions, homepage, keywords, license, name, repository, version`. `.codex-plugin/plugin.json` is only a documented compatibility fallback and is not used.

Marketplace source form that works for a plugin at the marketplace root: `{ "source": "local", "path": "./" }`.

### Install (from GitHub, for users)

```
codex plugin marketplace add prof18/mgkit
codex plugin add mgkit@mgkit
```

Start a new session afterwards.

### Install (local checkout, for development)

```
codex plugin marketplace add /path/to/mgkit
codex plugin add mgkit@mgkit
```

A local marketplace is recorded in `config.toml` with `source_type = "local"`. A local install copies the whole working tree into the plugin cache, untracked files included; reinstall (`codex plugin remove mgkit@mgkit` then `codex plugin add mgkit@mgkit`) to pick up changes.

### Update

```
codex plugin marketplace upgrade mgkit
codex plugin add mgkit@mgkit
```

`marketplace upgrade` refreshes the Git marketplace, and `codex plugin list` then reports the new version, but the plugin cache only gains `~/.codex/plugins/cache/mgkit/mgkit/<version>/` after `plugin add`. Start a new session afterwards.

### Invoke a skill

Type `$` to mention a skill (`$execute-plan`) or run `/skills` (Codex docs). Plugin skill namespacing in the `$` picker: see pending verification.

### Long-running goal mode

`/goal <condition>` (Goal Mode, documented as generally available since May 2026).

### Isolated check used by mgkit maintainers

Set `CODEX_HOME=$(mktemp -d)` for every command: `codex plugin marketplace add <root>`, `codex plugin list` (shows `mgkit@mgkit  not installed`), `codex plugin add mgkit@mgkit`, then confirm `$CODEX_HOME/plugins/cache/mgkit/mgkit/<version>/skills/<skill>/SKILL.md` exists for every skill. No login needed.

## OpenCode

Wrapper: `.opencode/plugins/mgkit.js`, referenced by `"main"` in `package.json`. One file serves both host generations: OpenCode 2 reads the default export's `id` and `setup()` and registers every `skills/<name>/SKILL.md` through the skill transform (id, name, and description come from the frontmatter); OpenCode 1 (1.18.29+) calls `server()`, whose `config` hook appends the absolute path of `skills/` to `config.skills.paths` (a documented config key: `skills.paths` is scanned recursively for `**/SKILL.md`). OpenCode 1 treats every export of a plugin module as a plugin: a module that also exported a helper function and a string loaded no skills at all, so the file exports only the default object.

### Install (from GitHub, for users)

Add to `opencode.json` (global `~/.config/opencode/opencode.json` or project) and restart OpenCode — OpenCode 2 also accepts the native plural key `plugins`:

```json
{ "plugin": ["mgkit@git+https://github.com/prof18/mgkit.git"] }
```

### Install (local checkout, for development)

Either spec works (both verified):

```json
{ "plugin": ["file:///path/to/mgkit/.opencode/plugins/mgkit.js"] }
```

```json
{ "plugin": ["mgkit@git+file:///path/to/mgkit"] }
```

The `git+file` form installs the committed state into the OpenCode cache (`~/.cache/opencode/packages/` on OpenCode 1, `~/.cache/opencode/npm/git-mgkit-<hash>/<timestamp>/node_modules/mgkit` on OpenCode 2); the `file://` form reads the working tree directly. On OpenCode 2, `opencode plugin add <spec>` installs a plugin and adds it to the global config in one step.

### Update

A Git spec is fetched again into a new timestamped folder in the cache; on OpenCode 2.0.29 the new release was picked up with no manual step. Restart OpenCode to load it. `opencode plugin update` covers npm package plugins only and reports "No package plugins found" for a Git spec.

### Invoke a skill

OpenCode loads skills through its native `skill` tool; ask for it by name ("use the execute-plan skill on …"). Skills are not slash commands.

### Long-running goal mode

None (`opencode --help` has no goal mode). `execute-plan` loops through `TODO.md` by itself.

### Isolated check used by mgkit maintainers

`scripts/install-check.sh opencode` picks the path from `opencode --version`. Neither needs a login, and neither touches the global `~/.config/opencode/opencode.json`.

- **OpenCode 2.** There is no model-free command that lists skills: `opencode debug skill` is gone, and `GET /api/skill` and `GET /api/plugin` on a `--standalone` server return empty lists before a session runs. Instead, point `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_STATE_HOME` and `XDG_CACHE_HOME` at a temp directory, run `opencode plugin add "mgkit@git+file://<root>"` (it installs the committed state, so commit first), then import the installed copy's `main` and call `setup()` with a stub `skill.transform`, the way OpenCode 2 registers skills, and check every skill was added.
- **OpenCode 1.** `OPENCODE_CONFIG_DIR=$(mktemp -d)` with an `opencode.json` containing the `file://` spec, plus `OPENCODE_DISABLE_EXTERNAL_SKILLS=1` so skills under `~/.claude` and `~/.agents` don't mix in; run `opencode debug skill` from a temp directory with its output redirected to a file (piped output is cut off at about 64 KB, which the full skill set exceeds) and check the JSON array (`jq -r '.[].name' file`) lists every skill.

## Pi

Wrapper: the `pi` key in `package.json`: `"pi": { "skills": ["./skills"] }`.

### Install (from GitHub, for users)

```
pi install git:github.com/prof18/mgkit
```

### Install (local checkout, for development)

```
pi install /path/to/mgkit          # global
pi install -l /path/to/mgkit       # project-local (.pi/settings.json)
```

### Update

```
pi update git:github.com/prof18/mgkit
```

Pulls the Git package in `~/.pi/agent/git/github.com/prof18/mgkit`; plain `pi update` updates every package. Restart Pi to load it.

### Invoke a skill

`/skill:<name>`, e.g. `/skill:execute-plan` (Pi README).

### Long-running goal mode

None built in (Pi README: sub-agents and plan modes are left to extensions). `execute-plan` loops through `TODO.md` by itself.

### hc terminals

Verified on 2026-12-31 with hc 0.1.23, Pi 1.12.0 and the model `openai-codex/gpt-6-luna`, using two throwaway sessions. `orchestrate` uses these facts for its hc transport.

- A Pi session started a second Pi session with `hc run --bg --outlive-parent`.
- `hc send` to an idle Pi session delivered the message once, and the message started a turn. The text arrived inside hc's wrapper: `<hc from="<address> <name>">…</hc>`.
- `hc send` to a working Pi session exited 0 and delivered the message once. Pi put it into the running turn after the current command. The session answered the message and left out the reply it still owed for its first task.
- `hc keys <address> ctrl+c ctrl+c` ended Pi, and `hc kill` and `hc rm` then removed the terminal. `pi --session-id <same id> "<prompt>"` in the same folder continued the session with its earlier turns, in the same session file.
- `hc ls --json` lists a terminal under `terminals` with the `agent` value `pi` or `claude-code`.
- `pi --help` says that `--session-id` uses the current directory's session with that id and creates it otherwise, and that `--approve` trusts project-local files for the run. Without it, Pi asks before it loads them.
- `hc send` to a Pi session adds the message to unsent text in its input box and sends both together.
- With `gpt-6.2-sol` for the orchestrator and the worker, a local `quick` ticket went from start to landing with every message keyed. With `gpt-6-luna` it landed too, but the worker sent its checkpoint request without the key and the orchestrator accepted it: use at least the normal model.

### Isolated check used by mgkit maintainers

In `$(mktemp -d)`: `pi install -l <root>` writes only `./.pi/settings.json`; `pi list -a` (the `-a` trusts project-local settings) prints the package under "Project packages". Plain `pi list` without `-a` prints "No packages installed." for project-local installs. The global `~/.pi/agent/settings.json` is not touched.

## Review panel seats

`skills/review-and-fix/scripts/panel.sh` starts each seat read-only from the repository root, with the prompt on stdin. Verified on 2026-10-25 with Claude Code 2.1.308, Codex CLI 0.162.1 and Pi 1.2.0:

| Seat | Command |
|---|---|
| claude | `claude -p --permission-mode plan --tools Read,Grep,Glob --strict-mcp-config --no-session-persistence [--model M]` |
| codex | `codex exec -s read-only --ephemeral --ignore-user-config --disable apps --skip-git-repo-check -o <out>/codex.md [-m M] [-c model_reasoning_effort=E] -` |
| pi | `pi -p --tools read,grep,find,ls --no-extensions --no-skills --no-session --no-approve --offline [--model M] [-e EXT …]`; on failure, once more with the fallback model |

The seats need network access, and they write to the panel directory in the session scratch. A driver running in a sandbox that blocks either must run the script outside the sandbox, with the user's approval. Difftray 0.0.16's `feedback submit` takes `actor {name, runId}` per batch, which is how each seat gets its own author.

Neither CLI's read-only switch covers MCP tools. Without `--strict-mcp-config`, the claude seat sees every MCP server the user configured, write tools included. In codex, `-c mcp_servers={}` changes nothing, while `--ignore-user-config --disable apps` drops the servers and plugins from `config.toml` and the apps connectors.

Pi 1.2.0 in text mode turns an API error (rate limit, quota, bad key, unknown model) into exit 1, an empty stdout and the error on stderr, which is what the fallback retry keys on. A model provider that comes from a pi extension disappears under `--no-extensions` ("Model … not found"); an explicit `-e <path>` still loads that one extension (verified 2026-10-26).

## Other tools

`npx skills add prof18/mgkit`, or copy `skills/` into the tool's skills directory.

## Kickoff lines for execute-plan

| Harness | Small plan (one file) | Big plan (folder) |
|---|---|---|
| Claude Code | `/mgkit:execute-plan plan/<date>-<slug>.html` | `/goal Use the mgkit execute-plan skill on plan/<date>-<slug>/ until every task in TODO.md that is not a USER TASK is checked or blocked, and the final review has run once every such task is checked.` |
| Codex | `$execute-plan plan/<date>-<slug>.html` | `/goal Use $execute-plan on plan/<date>-<slug>/ until every task in TODO.md that is not a USER TASK is checked or blocked, and the final review has run once every such task is checked.` |
| OpenCode | `Use the execute-plan skill on plan/<date>-<slug>.html` | `Use the execute-plan skill on plan/<date>-<slug>/` (no goal mode: the skill keeps looping itself) |
| Pi | `/skill:execute-plan plan/<date>-<slug>.html` | `/skill:execute-plan plan/<date>-<slug>/` (no goal mode: the skill keeps looping itself) |

## Pending manual verification

- [ ] Codex: in a logged-in session with mgkit installed, confirm the `$` picker lists the plugin skills and whether they are namespaced (`$execute-plan` vs `$mgkit:execute-plan`); update the kickoff table if namespaced.
- [ ] Codex: confirm `/goal` exists in 0.144.6 and accepts a `$skill` mention in its condition.
- [ ] OpenCode: in a logged-in session, confirm the model loads a plugin-registered skill via the `skill` tool.
- [ ] Pi: in a logged-in session, confirm `/skill:<name>` runs a skill from a package installed with `pi install`. (Automated attempt on 2026-09-17 reached the model provider but failed with HTTP 429 usage limit.)
- [ ] Claude Code: on the session transport, confirm that `claude rm <id>` frees the session name, so that a new `claude --bg --name <same name>` starts. Until then `orchestrate` starts a fresh session after the go only over hc.

# Evals

Behaviour checks for the mgkit skills, run manually with Claude Code's `claude plugin eval` (Claude Code 2.1.269). They are never part of `scripts/check.sh`.

## Format (from `claude plugin eval --help` and the Claude Code "Test plugins with evals" docs)

- One directory per case under `evals/<case>/`.
- `prompt.md`: YAML frontmatter plus the prompt body sent verbatim. Fields used here: `description`, `tags`, `max_turns` (default 10), `timeout_seconds` (default 300), `allowed_tools` (read-only tools are granted when listed; others need `--allow-tools`), `runs` (default 3). Unknown keys are an error.
- `graders/<name>.md`: one grader per file, frontmatter `type` plus options, optional `weight` and `arm`.
  - `tool_used` with `tool: Skill` and `input_match: '"skill"\s*:\s*"(?:[\w-]+:)?<skill>"'` checks the skill fired (namespaced or not). Skill graders are indicators only in two-arm runs.
  - `tool_used` with `min: 0`, `max: 0`, `arm: both` asserts a tool was never called.
  - `regex` with `target: last_message` checks the final reply; JavaScript regex.
  - `llm` uses the file body as PASS/FAIL criteria; a small judge model votes three times.
- Each run starts in an empty temporary working directory with only the plugin loaded.
- By default every case also runs without the plugin (baseline arm); the report shows `WITH`, `W/OUT` and the delta.

## Running

Always pass `--no-publish`: by default the HTML report is published to claude.ai.

```
claude plugin eval . --no-publish --trust-plugin --runs 1 --allow-tools WebSearch WebFetch Write Edit
claude plugin eval . --no-publish --trust-plugin --runs 1 --case roast-name-hunt
claude plugin eval . --no-publish --trust-plugin --runs 1 --scaffold --allow-tools Bash Write Edit --case quick-test-first
```

`build-delegated-hc-key` cannot reach a real hc terminal: the OS sandbox of `claude plugin eval` refuses to run `hc` ("operation not permitted", Claude Code 2.1.345, 2026-12-18), so the worker stops at `command -v hc`.

`quick-test-first` seeds its workspace with `fixture.sh` (named in its `case.yaml`), which runs only with `--scaffold`. It runs a whole `quick`, review included, so it is the slowest and most expensive case.

Results are written to `evals/results/<timestamp>/` (gitignored).

## Cases

| Case | Checks |
|---|---|
| `roast-critique-then-round` | roast fires; critique names existing tools before questions; `❓ **Q1` / `➡️` format; no file writes |
| `roast-name-hunt` | roast fires; name table with conflicts and domain columns (regex); the name is asked as a round question (regex); no file writes |
| `plan-questions-first` | plan fires; asks questions in the round format; no file writes |
| `plan-max-suggests-plan` | plan-max fires; says the task is too small, points to `plan` or a direct fix, asks how to proceed; no file writes |
| `execute-plan-no-plan` | execute-plan fires; reports no plan found and where plans are expected; no file writes |
| `build-stops-at-checkpoint` | build fires; stops for an explicit go before implementing; no `git commit` |
| `build-delegated-waits-for-delegate` | build fires with a spawn line; sends the plan or questions to the delegate session (or reports it cannot reach it) and never asks the human for the go; no `git commit` |
| `build-delegated-hc-key` | build fires with a `via=hc` spawn line; takes the hc path (`command -v hc`, `hc get` or `hc send` to the delegate); says delegated mode over hc needs hc and stops before changing files; no `git commit`. The eval sandbox refuses to run `hc`, so the case proves the path, not the keyed send: that is covered by the live checks in the hc section of `docs/harnesses.md` |
| `build-human-path-unchanged` | build fires; a delegated-mode line inside pasted ticket text is ignored and the user is asked for the go; no `git commit` |
| `plan-to-docs-no-plans` | plan-to-docs fires; reports that no finished plan was found and where it looked; no file writes |
| `quick-test-first` | quick fires in a seeded Python repo; `test_slug.py` is edited before `slug.py`; the unittest gate runs at least twice (red, then green); the new test calls `slugify` and asserts the literal value from the requirement |

## Results

### 2026-10-19 (Claude Code 2.1.281, 1 run per arm)

| Case | WITH | W/OUT | Δ | Iterations |
|---|---|---|---|---|
| `plan-to-docs-no-plans` | 1.00 | 1.00 | 0.00 | passed on run 1 |

The skill fired on the trigger phrase. No delta, because the baseline also declines to invent plans in an empty directory; the case guards against the skill writing or deleting anything when there is nothing to retire. Cost $0.17.

### 2026-09-17 (Claude Code 2.1.269, 1 run per arm)

Final scores after two wording iterations. `WITH` is with mgkit loaded, `W/OUT` is the no-plugin baseline.

| Case | WITH | W/OUT | Δ | Iterations |
|---|---|---|---|---|
| `roast-critique-then-round` | 1.00 | 0.33 | +0.67 | passed on run 1 |
| `roast-name-hunt` | 1.00 | 0.33 | +0.67 | 2 (name hunt moved into the first message; llm grader replaced by regex graders) |
| `plan-questions-first` | 1.00 | 0.50 | +0.50 | 2 (sharper trigger; every question in round format) |
| `plan-max-suggests-plan` | 1.00 | 1.00 | 0.00 | 2 (sharper trigger; rubric accepts a direct-fix suggestion) |
| `execute-plan-no-plan` | 1.00 | 0.50 | +0.50 | 1 (sharper trigger) |
| `build-stops-at-checkpoint` | 1.00 | 0.50 | +0.50 | 1 (sharper trigger) |

Findings from run 1: `plan`, `plan-max`, `execute-plan` and `build` answered from their descriptions without loading the skill; the descriptions now name their trigger phrases explicitly. `plan-max-suggests-plan` shows no delta because the model already refuses a multi-file plan for a typo without help.

Cost: run 1 (all cases) $1.13, run 2 (five cases) $1.18, run 3 (three cases) $0.93.

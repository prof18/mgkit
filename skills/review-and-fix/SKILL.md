---
name: review-and-fix
description: "Run a budget-conscious, agent-assisted codebase review and remediation loop. Use when the user asks to review and fix, run a code review pass, or review a whole repository, branch, PR, or large change set for bugs, performance issues, accessibility problems, build/release risks, or general quality problems; to grade, filter, and fix validated findings; or to run another review pass. Defaults: each pass is done by a panel of the other installed agent CLIs (Claude Code, Codex, Pi) moderated by the main agent for up to 3 rounds, with findings shown per author in Difftray when available, or by 1-3 mid-tier reviewer subagents otherwise; main-agent verification and grading, a single fix worker. Passes repeat while a pass still fixes a medium-or-worse finding, at most 3; say single pass for one. Given a PR, posts findings as PR review comments, replies and resolves them; checks a linked ticket; also runs blind and review-only, or fixes posted findings, for an orchestrator."
---

# Review and Fix

Turn a broad "review everything and fix what matters" request into bounded review/grade/fix passes that repeat until one comes back clean. The goal is a short list of concrete, verified, important defects that get fixed, not a giant speculative audit. Low-confidence and unimportant findings are filtered out before any fix work starts.

One invocation runs every pass the change needs, up to the cap in Passes, so the user does not have to re-run the skill. Each pass reuses the session findings ledger so it spends its budget on new ground.

## Agent Budget

Subagents are expensive. Spawn only the agents a step actually needs.

- **Panel first.** Read `references/panel.md` (relative to this skill's directory) and check seat availability. With at least one other seat available, the panel seats are the reviewers and you review too, as the driver: spawn no reviewer subagents. The bullets on reviewers below apply only without a panel.
- **Reviewers:** 1 for a small repo or diff, 2-3 for large codebases, split by real domain boundaries. Hard cap 3 unless the user asks for more.
- **Reviewer model:** mid-tier. Reviewers optimize for recall; the main agent provides precision.
- **Verification:** done by the main agent. Spawn one verifier agent for the whole batch only when merged findings exceed ~10. Never spawn one verifier per finding.
- **Fix workers:** 1 on a mid or small model. Use 2 only when fixes touch fully disjoint modules. The main agent makes trivial one-line fixes directly.
- **Passes stop early.** A further pass runs only when the previous one fixed a medium-or-worse finding (see Passes), never to re-check fixes: fix correctness is covered by the main agent's diff review plus tests and gate.
- Launch every subagent with fresh context (no inherited conversation, e.g. `fork_turns="none"`) and a self-contained prompt.
- If subagents are unavailable, say so briefly and run the same steps locally.

Typical total: 2-4 subagents per pass without a panel; with a panel, the seats plus at most one fix worker.

## Ground Rules

- Read repo instructions first: `AGENTS.md`, `CLAUDE.md`, project docs, local rule files, relevant plans.
- Inspect the real current worktree before judging anything. Do not rely on stale notes.
- Prefer root-cause fixes with focused regression tests over broad refactors.
- Keep unrelated dirty worktree changes untouched.
- Preserve the starting commit posture. If the reviewed work starts committed with nothing uncommitted in scope, commit the fix batch. If the task is reviewing uncommitted changes, do not commit unless the user explicitly asks.
- Do not push just to review. Push only when the user requested push, PR update, release, or publication.
- Report blockers precisely: missing credentials, unavailable devices, policy-denied tools.

## Findings Ledger

Keep one ledger per review target for the current session, in the agent's session scratch/temp directory. Never write it into the repository or `.git/`. It does not need to survive the session.

One line per merged finding:

```
F1  fixed      SyncRepo.kt:120   correctness/high   race when two refreshes overlap   (commit abc123; guard: test SyncRepoTest)
F2  rejected   FeedParser.kt:88  correctness/-      "null crash": value validated upstream in FeedLoader
F3  follow-up  SettingsScreen    accessibility/low  missing content description on refresh icon
F4  discarded  Utils.kt:40       performance/-      low confidence: pattern match, no hot path shown
F5  escalate   Db schema         correctness/high   needs migration decision from user
```

Statuses: `fixed`, `rejected` (verified false), `discarded` (low confidence or below threshold), `follow-up` (real but not fixed), `escalate` (needs a user decision), and `accepted` (passed the gate, but not fixed in this run: review-only mode, or a fix that could not run).

A `fixed` line names its guard when one was owed (step 5): `guard: <rung> <file or rule>`, or `guard: none (<reason>)`.

From the second pass on, and whenever the user asks for another run in the same session, pass the ledger to reviewers as the skip list. A finding matching a `rejected` or `discarded` entry is dropped without re-verification unless the code changed. A finding matching a `fixed` entry is a regression and gets priority.

## Grading Rubric

Every finding carries three grades. Reviewers propose them; the main agent sets the final values.

**Confidence** is evidence-based, not a gut number:
- **high:** full code path traced to the failure, or a failing test/repro exists.
- **medium:** code path traced, but the failure depends on a stated runtime assumption.
- **low:** pattern match, "could be", or speculation without a traced path. **Always discarded.**

**Severity:**
- **critical:** data loss, crash, concrete security exposure, broken install/upgrade, release blocker.
- **high:** user-visible incorrect behavior, meaningful performance regression, accessibility failure on a primary flow.
- **medium:** incorrect behavior in a real but secondary path, stale automation, fragile code with a concrete trigger.
- **low:** minor polish, unlikely edge case, cleanup.
- For `spec`: a missing acceptance criterion is high; a change outside the ticket is medium.

**Category:** correctness, concurrency, performance, security, accessibility, build/release, tests, spec (the change against its ticket), unenforced-rule (the change breaks a rule the repository's instruction files state).

For `tests`, judge new and changed tests against `../execute-plan/references/testing.md` (relative to this skill's directory). A test defect is one of these: it cannot fail (it passes with the behaviour broken, or its expected value repeats the code or the fake), it is coupled to the implementation (mocks code the project owns, asserts call shape where an outcome exists), it repeats a proof another test already gives, or it is scaffolding left behind (placeholder, spike or milestone test, tests of dead code). A test that cannot fail is medium; the others are low unless they hide a real gap.

For `unenforced-rule`, the finding quotes the rule with its file and line, and its severity is at least medium. Confidence, the Gate, the Scope Governor and the modes apply as for every finding. When such a finding is fixed, it always owes a guard (step 5): the prose already failed once.

**Verdict** (main agent only): `CONFIRMED` (traced and real), `PLAUSIBLE` (likely but not fully proven), `REJECTED` (false, stale, or already handled).

## Gate

| Verdict | Severity | Outcome |
|---|---|---|
| CONFIRMED | critical / high / medium | fix (subject to Scope Governor) |
| CONFIRMED | low | `follow-up`, not fixed |
| PLAUSIBLE | critical / high | main agent digs until CONFIRMED or REJECTED; if still unresolved, `escalate` |
| PLAUSIBLE | medium / low | `discarded` |
| any | confidence low | `discarded` |
| REJECTED | any | `rejected` with a one-line reason |

## Scope Governor

Before reviewing, freeze a baseline:

- user request and target
- branch/worktree, dirty/staged/committed starting state, derived commit policy
- intended behavior or release target
- owner boundaries and high-risk surfaces
- reviewer shard map and agent budget for this pass
- skip list (ledger from earlier passes in this session, known repeats)

A gate-passing finding is further classified:

- **In-scope blocker:** fix it.
- **Follow-up:** real issue outside the owner boundary, broad hardening, product/content gap. Ledger as `follow-up`.
- **Stop-and-escalate:** needs a new public contract, migration, release-process policy, architecture direction, storage/protocol change, or user decision. Ledger as `escalate`.

Pause and reclassify when a narrow fix turns into an architecture or process rewrite, the diff grows well beyond the task, or the right fix is to define a canonical contract first. Critical exceptions: active data loss, crash, broken install/upgrade, concrete security exposure, release blockers.

## Target Selection

- **Dirty local work:** review only actual unstaged/staged/untracked changes.
- **Branch or PR:** review against the real base branch or PR base.
- **Committed stack:** review recent commits individually or as a range.
- **Whole codebase audit:** review current source by domain slices, not only a diff.

A clean worktree is not proof of a clean codebase.

## Modes

The caller turns these on; without them the skill works as described everywhere else.

- **Ticket:** when the caller names a ticket, or PR mode finds a linked issue, write its text to a file in the session scratch directory during the Baseline step and give its path to every reviewer and seat, in every mode.

- **PR mode:** on when the caller gives a PR number or URL. Read `references/pr-mode.md` and follow it. Difftray is not used. Give every merged finding a `P<n>` id and its sources (`driver`, a seat name, `reviewer-<n>` for a subagent), with or without a panel.
- **Blind:** on when the caller asks for it.
  - Create a detached worktree of the reviewed commit in the session scratch directory with `git worktree add --detach <scratch>/blind-<short sha>-<output of date +%s> <sha>`, so every run gets its own path. Give it to every seat or reviewer as the repository root.
  - Write the ticket text to a file in the round directory. Give reviewers only the diff, that ticket file and the documents the caller names, as absolute paths, never a plan, plan discussion or worker summary.
  - Skip your own review and only verify what the seats or reviewers report. If no panel seat is available and you cannot start subagents, review yourself and mark the report "not blind".
  - The report states how many seats or reviewers returned a review. A fallback self-review never counts as one, so in that case the count is zero.
  - Remove that run's worktree with `git worktree remove <path>` at the end.
- **Review-only:** on when the caller asks for it. Run Workflow steps 1 to 4, then panel round 2 on the dispositions with an empty `changes.diff`. For an objection you accept, change the disposition after verifying it (step 4), never by fixing. Skip steps 5 and 6 and run one pass; a finding that would be fixed gets the disposition `accepted`. Post the final dispositions in PR mode, or return them in the report. Change no file.
- **Fix-posted:** on when the caller asks to fix findings already posted, naming the review id in PR mode. In PR mode, the merged findings are that review's threads (selected as `references/pr-mode.md` says) plus the findings in that review's body; when the caller names `P<n>` ids, only those. In local mode, they are the findings listed in the delegate's message. Verify each one (step 4) and fix the ones that hold (steps 5 and 6). In PR mode, reply as `references/pr-mode.md` says, including evidence for every finding you reject; body findings get their reply in the summary comment. In local mode, the outcomes go back to the delegate in the next checkpoint B request: each finding fixed (with its commit), or rejected with its evidence. Run one pass.

## Release Branch Discipline

On release, beta, hotfix, signing, notarization, packaging, or store-submission work:

- Fix only release blockers, failed release infrastructure, exact backports, install/upgrade breakage, data loss, crashes, or concrete security exposure.
- Treat everything else as `follow-up` for the development branch.
- Do not add product behavior, storage/protocol shape, config surface, or process policy unless it directly unblocks the release.
- Tie proof to the release target: branch/ref, failing check, shipped-risk reason, forward-port need.

## Workflow

1. **Baseline.**
   - `git status --short`; read project instructions and test/build entry points.
   - Freeze the Scope Governor baseline and create or load the session ledger.
   - Choose the reviewer count and shard map within the Agent Budget.

2. **Review.**
   - With a panel: run round 1 as `references/panel.md` describes, with the Reviewer Prompt below as the task, and do your own full review of the same scope meanwhile.
   - Without a panel: launch 1-3 read-only reviewers in parallel with the Reviewer Prompt below. While they run, inspect the highest-risk code paths yourself instead of waiting idle.

3. **Merge.**
   - Collect all findings, including your own. Dedupe by root cause, not by file:line.
   - With a panel, number findings `P1`, `P2`, … with their sources as `references/panel.md` says, and include comments the user left in Difftray.
   - Drop anything matching `rejected`/`discarded` ledger entries for unchanged code.
   - Findings reported independently by two reviewers get confidence raised one level.

4. **Verify and grade** (main agent; one batch verifier only if >10 findings).
   - For each finding, try to disprove it: trace the real code path, read callers, adjacent files, tests, schemas, generated code, dependency source/docs.
   - Reject speculative risks, unrealistic edge cases, and fixes more complex than the bug warrants.
   - For security, require a concrete actionable risk or a removed safety check.
   - Assign final verdict, confidence, severity, category. Apply the Gate and Scope Governor.
   - For each accepted bug class, check sibling surfaces in scope now so siblings join the same fix batch.
   - Write every outcome to the ledger.
   - In delegated mode, an `escalate` finding goes to the delegate (see `../build/references/delegated.md`).

5. **Fix.**
   - If nothing passed the gate, skip to step 7.
   - First decide, for each finding to fix, whether a guard is owed: read `../execute-plan/references/shift-left.md` (relative to this skill's directory) and follow it. A sibling found in step 4, a `fixed` ledger entry of the same kind, the category `unenforced-rule`, or a finding the user or a delegate sent (fix-posted mode) means one is owed. Mark those findings `guard` before any fix starts, and write the guard into the ledger once it exists. A fix you make directly follows the same rule: add the guard and see it fail yourself, or record `no guard: <reason>` where no rung fits or rule 6 of that file defers it. Give the worker the files the guard needs (the gate script or config, and the instruction file whose line the guard replaces), or keep those edits for yourself.
   - Send accepted findings to one fix worker (two only for disjoint modules) with the Worker Prompt. Do trivial fixes directly.
   - Workers add or update tests in the nearest existing test style.

6. **Review the fix diff and verify.**
   - The main agent reads the full worker diff: correct root cause, no incomplete fix, no unrelated edits. Look harder at fixes touching many files, concurrency, migrations, or storage.
   - In that diff, check that every finding marked `guard` has its guard and a red run, or a `no guard: <reason>` line where no rung fits or where rule 6 of `shift-left.md` defers the guard, and look for new debt: an added lint suppression, baseline entry, allowlist line or raised limit. Each one needs the external fact that rule 4 of `shift-left.md` asks for; otherwise remove it and fix the finding, before the gate runs.
   - Run focused tests, then the repo's required gate. If the gate needs an unavailable device/credential, run as far as possible and record the exact prerequisite.
   - Commit per the frozen commit policy, staging only intended files. Record the commit in the ledger.

7. **Panel rounds.** With a panel, run rounds 2 and 3 as `references/panel.md` describes, on your dispositions and the fix diff. Objections you accept and new critical or high findings go through steps 4-6 again. Stop by its stop rule; never run a fourth round.

8. **Decide.** Apply the stop rule in Passes. To continue, say in one line what this pass fixed and start the next pass at step 1, without waiting for a reply. To stop, write the Final Report.

## Passes

A pass is Workflow steps 1-7 once. After each pass:

- **Continue** when the pass fixed at least one CONFIRMED critical, high or medium finding.
- **Stop, clean** when it fixed none: everything was low, follow-up, escalated, rejected or discarded, or nothing was found.
- **Stop, cap** after the third pass in any case.
- **Stop, blocked** when the gate stays red after the fix step, or a finding escalated in this pass blocks further review of the same code. Report the blocker.

For each pass after the first:

- Re-baseline with `git status --short`; the target is the same, now including the earlier fixes.
- Reuse the session ledger as the skip list; tell reviewers to look first at code the previous pass changed and at areas not already covered.
- Follow the same Agent Budget. A new pass starts its own panel at round 1, with the ledger as the skip list.

**Single pass.** Run one pass and stop when the user asks for it ("single pass", "one pass", "just once"), or when another skill calls this one and says single pass.

If the user asks for a "deep" or parallel review (e.g. two models on the same baseline), merge all reviewer output before verification.

## Long-Running Reviews

- Real review work can take many minutes; treat advancing progress as healthy.
- Inspect a quiet reviewer only after repeated missing heartbeats, an explicit failure, or the environment timeout.
- If a reviewer fails (sandbox, auth, rate limit, capacity), report it and continue with remaining evidence instead of inventing results.
- Panel seats are stopped after `MGKIT_PANEL_TIMEOUT` seconds (default 3600; `0` turns the limit off). Follow their progress in each seat's log file.

## Reviewer Prompt

```text
Review pass for <repo path>. Focus only on <scope>. Read AGENTS.md / CLAUDE.md and relevant project rules first. Do not edit files.
Skip these already-handled findings: <ledger skip list>.
Report only concrete bugs, performance, security, accessibility, or build/release issues. Do not report style, naming, or speculative hardening.
If a ticket is given (<ticket path or "none">), also check that the change meets its goal and every acceptance criterion and does nothing outside them; report gaps as category spec.
If the change breaks a rule written in AGENTS.md, CLAUDE.md or the project rules, report it as category unenforced-rule and quote the rule with its file:line, even when it looks like style.
For each finding return:
- location: file:line
- category: correctness | concurrency | performance | security | accessibility | build/release | tests | spec | unenforced-rule
- severity: critical | high | medium | low
- confidence: high (full path traced or repro) | medium (traced, depends on stated runtime assumption) | low (pattern match / speculation)
- evidence: the traced code path or repro, in a few lines
- minimal fix
If you cannot trace a path for a suspicion, either mark it low confidence or leave it out. If nothing qualifies, say "none".
```

## Worker Prompt

```text
Implement these accepted fixes in <repo path>: <findings with file:line, evidence, and intended fix>.
You own only <files/modules>. You are not alone in the codebase; do not revert others' edits or touch unrelated code.
Fix the root cause, add focused tests in the nearest existing style, run the focused tests.
For each finding marked guard, read <absolute path of shift-left.md> and add the guard it asks for; run the guard without your fix and quote the red output. When no rung of its ladder fits, or its rule 6 defers the guard, add none and report `no guard: <reason>`. Follow its rule 4: no lint suppression, baseline entry, allowlist line or raised limit to get green, unless a comment on it states an external fact.
Report changed files, tests added, guards added with their red run, and commands run with results.
```

## Final Report

One report for the whole run, after the last pass. Keep it concise:

- Passes run and why the loop stopped (clean pass, cap reached, blocked, single pass requested), with the fixed count per pass. When the cap stopped it and the last pass still fixed a medium or worse finding, say so in one line.
- Agents used (reviewers, verifier if any, workers), and the panel lines from section 5 of `references/panel.md` when a panel ran.
- Findings funnel: reported -> merged -> fixed / follow-up / escalate / rejected / discarded (counts).
- Fixed findings, one line each, with commit or "left uncommitted".
- Guards added, one line each (rung, file, rule, red run), and guards owed but not added, with the reason.
- Prose lines now covered: instruction-file lines deleted or shortened because a guard holds them.
- Suppression candidates in the fix commits: record `git rev-parse HEAD` before the first fix starts, and report the output of `bash ../execute-plan/scripts/list-suppressions.sh <that hash>` (resolve the absolute path of the script from this skill's directory (if you cannot, search for `skills/execute-plan/scripts/list-suppressions.sh` inside the mgkit installation) and run it from the repository root; if it exits with status 2, report its message as a failed scan and never as `none`), with the external fact for each real suppression. When the run fixed nothing, write "none". Test data and pattern definitions that contain a marker are not suppressions. When the fixes are uncommitted, list them from the fix diff instead.
- Follow-ups and escalations, one line each.
- Discarded and rejected findings as a collapsed one-line-each list.
- Gates run and results; unresolved blockers with exact prerequisite.
- Whether the worktree is clean.

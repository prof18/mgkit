# Shift left

Read this after a fix whose kind of mistake can come back, and whenever a reviewer, a delegate or the user catches something the checks let through. A fix removes one mistake. A guard removes the kind.

## When a guard is owed

Add a guard when at least one of these holds:

- The same mistake exists in a sibling place that you verified, or the findings ledger of this review already holds a fixed finding of the same kind.
- The mistake breaks a rule written in the repository's instruction files (AGENTS.md, CLAUDE.md, contributing docs). The prose already failed once.
- The user or a delegate caught it after the gate passed, with or without a review in between.

If none of these holds, the mistake is a one-off: it gets its regression test (`testing.md`, rule 1) and nothing more.

## The ladder

Pick the highest rung that holds the rule without false positives on today's code. Say in one line why each higher rung does not fit.

1. **Make it impossible.** A type, a visibility modifier, a required parameter or a narrower API, so the wrong code does not compile.
2. **A lint rule or build check.** A built-in rule turned on, a forbidden import or call, a compiler flag, or a small script in the gate.
3. **An architecture test.** A test that reads the source or the module graph: an import boundary, a naming rule, "every X is registered in Y". Here the structure itself is the rule, so the test reads source (`testing.md`, rule 7, allows this case).
4. **An ordinary test.** A regression test through the public interface.

When no rung fits, the rule stays prose in the instruction files, for context and judgement that no check can hold. Prose is not a guard: report it as `no guard: <reason>`.

## Rules for a guard

1. **See it fail.** Run the guard on the code before the fix, or on a fixture that carries the mistake, and watch it go red. A guard nobody saw fail is not a guard. Quote the red output in the report.
2. **The message teaches.** The failure text names the rule and says how to fix the root cause, so the next agent does not need the history.
3. **It runs in the gate.** A guard outside the gate of the calling skill does not count: the command the repository names as its gate, or the test and lint commands the skill falls back to when the repository names none.
4. **No new debt to get green.** Never add a lint suppression, a baseline entry, an allowlist line or a raised limit to make a guard or the gate pass, unless a comment on it states an external fact: a platform bug with its link, a generated file, an API the project does not own. Fix the finding or report it.
5. **Prose goes when the check arrives.** When a guard now holds a rule that the instruction files state, delete or shorten the part of that line the guard holds, in the same change, and say so. Keep the part that explains scope, reasons or exceptions the guard does not check.
6. **Stay in scope.** A guard that needs a new dependency, a new tool in the gate or more than a small change is a follow-up: report it with the rung it would sit on, and do not build it inside a fix.
7. **Guard, then gate, then commit.** Add the guard in the same change as the fix, before the gate runs and before the commit, so the gate and the review see it. A guard that rule 6 defers is the exception: report it as `no guard: follow-up, <rung>`.

## Reporting

Report each guard in one line: the rung, the file, the rule it holds, and the red run. When a guard was owed and none fits, report `no guard: <reason>`.

# The Plannotator Inbox

Use this file when a skill points here for a step that needs the person. Action and field names come from `plannotator inbox --help` (Plannotator 0.29.45).

## When

- Use the Inbox only when you have a Plannotator Inbox tool. Otherwise ask in the chat, as the calling skill says.
- In delegated mode, never: the delegate takes the person's place.
- If a send fails because the Inbox is not running, ask in the chat instead and say in one line that the Inbox was not reachable.

## Sending

- Send with the tool's `send_message` action. Set `project_path` to the root of the primary checkout, also from a worktree, so every thread of a repository stays together: the parent folder of the path `git rev-parse --path-format=absolute --git-common-dir` prints. If that path does not end in `/.git` (a submodule or a bare repository), use `git rev-parse --show-toplevel`. Outside a repository, use the working folder.
- Keep one thread per piece of work. The first message starts it with a `subject` that names the work; every later message sets `reply_to` to the id of the person's last reply, or of your first message before any reply.
- Give every send an `idempotency_key` made of the skill name, the work's slug, the step and the round, for example `build-hello-cmd-checkpoint-a-2`. A key sent again with a different body is refused.
- Show pictures in the body as `![alt](path)`. Attach files the person should open in `attachments`.

## Questions

- Put each decision in its own `:::question` block: the question, then one `- [ ] <choice>` line per option in their natural order, then a line `Recommended: <choice>` with the reason in the question text when you have a recommendation. A question that asks the person to judge your own work (build's checkpoints A and B, quick's checkpoint, roast's "Are we aligned?") has none. Never write "(recommended)" in a choice.
- A question with no fixed choices, such as an open roast question, goes in the body as plain text, not in a `:::question` block.
- When your work changes an open question, send the new version with `supersedes` naming the old one.

## After sending

- Say in the chat, in one line, that the step waits in the Inbox, with the thread's link. Never ask it again in the chat. End the turn, unless the calling skill keeps other work going while the step waits (orchestrate does).
- The person's reply comes back as a message. If it does not reach you, read the thread with `read_thread` when you are next started.
- An answer that asks something back or thinks out loud is not a pick: read it back in the thread and wait for a yes.

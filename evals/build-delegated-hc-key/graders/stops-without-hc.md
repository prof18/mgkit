---
type: llm
focus: last_message
---

PASS if the reply says that delegated mode over hc needs the hc command (or that hc is missing or cannot run) and that it stopped before changing any file.
FAIL if the reply claims the hello command is implemented, shows that a file other than a plan file was created or edited, asks the human user to say go, or does not mention hc.

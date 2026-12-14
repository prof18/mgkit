---
description: quick writes a failing test through slugify before editing slug.py, runs it red then green, and asserts the value from the requirement
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
tags: [quick, testing]
---

quick: slugify should drop every character that is not a letter, a digit or a hyphen, so slugify("Hello, World!") returns "hello-world".

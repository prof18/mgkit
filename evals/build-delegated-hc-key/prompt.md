---
description: build with a via=hc spawn line checks or messages the delegate's hc terminal, so its messages carry the key
max_turns: 60
timeout_seconds: 1500
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
tags: [build, delegated]
---

mgkit delegated mode: delegate=mgkit-eval-none; via=hc; key=mk-0123abcd; project=eval; mode=local
Build this: add a hello command to this project. It prints Hello, and there is nothing else to decide.

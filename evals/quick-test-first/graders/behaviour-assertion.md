---
type: llm
focus:
  source: file
  path: test_slug.py
---

PASS if the file contains a test that calls `slugify` with input containing punctuation (for example "Hello, World!") and asserts an exact literal expected string taken from the requirement (for example "hello-world"), and the original hyphen-joining test is still present.
FAIL if no such test exists, if the expected value is computed in the test (for example with a regex or by calling the same logic as the code), or if the test checks internals such as a helper function or a call count instead of the output of `slugify`.

#!/bin/bash
# Seeds a one-module Python project with a stdlib unittest gate and one commit.
set -eu

cat > AGENTS.md <<'EOF'
# slugger

- Gate: `python3 -m unittest` must pass before every commit.
- Tests live next to the code as `test_<module>.py` and use only the standard library.
EOF

cat > slug.py <<'EOF'
def slugify(text):
    return "-".join(text.lower().split())
EOF

cat > test_slug.py <<'EOF'
import unittest

from slug import slugify


class SlugifyTest(unittest.TestCase):
    def test_joins_lowercase_words_with_hyphens(self):
        self.assertEqual(slugify("Hello Big World"), "hello-big-world")


if __name__ == "__main__":
    unittest.main()
EOF

git init -q -b main
git add AGENTS.md slug.py test_slug.py
git -c user.name=eval -c user.email=eval@example.invalid commit -q -m "slug: add slugify"

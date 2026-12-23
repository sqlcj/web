#!/usr/bin/env bash
#
# Fail unless the sqlcj/sqlcj checkout's docs/ holds exactly the pages the
# navigation in zensical.toml names. Needs Python 3.11 or later, for tomllib.

set -euo pipefail

repository_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
docs_dir="${repository_root}/sqlcj/docs"

if [[ ! -d "${docs_dir}" ]]; then
  echo "check-pages: no docs directory at ${docs_dir}" >&2
  exit 1
fi

python3 - "${repository_root}/zensical.toml" "${docs_dir}" <<'PYTHON'
import sys
import tomllib
from pathlib import Path


def pages(entry):
    """Yield every page of a navigation entry, however deep its section is."""
    if isinstance(entry, str):
        yield entry
    else:
        for child in entry.values() if isinstance(entry, dict) else entry:
            yield from pages(child)


configuration, docs = Path(sys.argv[1]), Path(sys.argv[2])
expected = set(pages(tomllib.loads(configuration.read_text("utf-8"))["project"]["nav"]))
found = {
    path.relative_to(docs).as_posix()
    for path in docs.rglob("*")
    if path.is_symlink() or not path.is_dir()
}

for page in sorted(found - expected):
    print(f"check-pages: unexpected file in docs/: {page}", file=sys.stderr)
for page in sorted(expected - found):
    print(f"check-pages: missing page in docs/: {page}", file=sys.stderr)

if found != expected:
    sys.exit("check-pages: docs/ must hold exactly the pages zensical.toml's navigation names")

print("check-pages: docs/ holds exactly the pages of the navigation")
PYTHON

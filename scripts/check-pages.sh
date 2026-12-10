#!/usr/bin/env bash
#
# Fail unless the sqlcj/sqlcj checkout's docs/ holds exactly the four pages the
# site's navigation names.

set -euo pipefail

repository_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
docs_dir="${repository_root}/sqlcj/docs"

expected=(
  "index.md"
  "postgresql.md"
  "spring-boot.md"
  "writing-queries.md"
)

if [[ ! -d "${docs_dir}" ]]; then
  echo "check-pages: no docs directory at ${docs_dir}" >&2
  exit 1
fi

mapfile -t found < <(cd "${docs_dir}" && find . -mindepth 1 -printf '%P\n' | sort)

status=0

for page in "${found[@]}"; do
  is_expected=0
  for expected_page in "${expected[@]}"; do
    if [[ "${page}" == "${expected_page}" ]]; then
      is_expected=1
      break
    fi
  done
  if (( is_expected == 0 )); then
    echo "check-pages: unexpected entry in docs/: ${page}" >&2
    status=1
  fi
done

for expected_page in "${expected[@]}"; do
  if [[ ! -f "${docs_dir}/${expected_page}" ]]; then
    echo "check-pages: missing page in docs/: ${expected_page}" >&2
    status=1
  fi
done

if (( status != 0 )); then
  echo "check-pages: docs/ must hold exactly: ${expected[*]}" >&2
  exit 1
fi

echo "check-pages: docs/ holds exactly the four pages"

#!/usr/bin/env bash
#
# Deploy the documentation of one sqlcj/sqlcj release tag to gh-pages, rewrite the
# files of landing/ and the blog at the root of that branch, and correct the
# addresses that the pages of older versions give to search engines.
#
# Usage: scripts/deploy.sh [TAG]
#
#   TAG   a release tag such as v0.1.0. Its site version is <major>.<minor>,
#         and every deployment moves the `latest` alias to it.
#
# Dispatched with no TAG, the deployment redeploys the version `latest` names,
# from the tag recorded for it, and the files of landing/; older versions stay as
# published, except for those addresses.
#
# SQLCJ_REPOSITORY overrides the repository the pages are cloned from.

set -euo pipefail

repository_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${repository_root}"

branch="gh-pages"
deploy_prefix="docs"
sqlcj_repository="${SQLCJ_REPOSITORY:-https://github.com/sqlcj/sqlcj.git}"

tag="${1:-}"

# Make the published branch available locally, so that mike reads the deployed
# versions instead of starting a new history.
if git ls-remote --exit-code --heads origin "${branch}" >/dev/null 2>&1; then
  git fetch --quiet origin "+refs/heads/${branch}:refs/remotes/origin/${branch}"
  branch_published=1
else
  branch_published=0
fi

if [[ -z "${tag}" ]]; then
  if (( branch_published == 0 )); then
    echo "deploy: no tag given and no origin/${branch} to read ${deploy_prefix}/versions.json from" >&2
    exit 1
  fi

  versions_json="$(git show "origin/${branch}:${deploy_prefix}/versions.json" 2>/dev/null)" || {
    echo "deploy: no tag given and origin/${branch} holds no ${deploy_prefix}/versions.json" >&2
    exit 1
  }

  latest_entry="$(
    printf '%s' "${versions_json}" | python3 -c '
import json
import sys

versions = json.load(sys.stdin)
latest = [v for v in versions if "latest" in v.get("aliases", [])]
if not latest:
    sys.exit("deploy: no version is aliased latest in versions.json")
if len(latest) > 1:
    sys.exit("deploy: more than one version is aliased latest in versions.json")

entry = latest[0]
recorded = (entry.get("properties") or {}).get("tag")
if not recorded:
    sys.exit(
        "deploy: the version aliased latest ({}) records no tag property"
        .format(entry["version"])
    )
print(entry["version"], recorded)
'
  )"

  read -r latest_version tag <<<"${latest_entry}"
  echo "deploy: no tag given; rebuilding ${latest_version} from ${tag}"
fi

if [[ ! "${tag}" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "deploy: '${tag}' is not a release tag of the form v<major>.<minor>.<patch>" >&2
  exit 1
fi

# The address has no patch number, so a patch release keeps every link. The version
# menu shows the tag.
version="${tag#v}"
version="${version%.*}"

# Take the pages from the tag, never from master.
rm -rf sqlcj
git -c advice.detachedHead=false clone \
  --quiet --depth 1 --branch "${tag}" "${sqlcj_repository}" sqlcj
scripts/check-pages.sh

# The landing pages tell the reader to install the pg-parser version the tag was
# built with. Stop before anything is published if that is not a release, because
# nobody could install it.
pg_parser_version="$(
  python3 - sqlcj/pom.xml <<'PYTHON'
import re
import sys
import xml.etree.ElementTree as ElementTree

pom = ElementTree.parse(sys.argv[1]).getroot()
version = (pom.findtext("{*}properties/{*}pg-parser.version") or "").strip()
if not version:
    sys.exit("deploy: the tag's pom.xml has no pg-parser.version property")
if not re.fullmatch(r"[0-9]+(\.[0-9]+){2,3}", version):
    sys.exit(f"deploy: the tag's pg-parser.version '{version}' is not a release version")
print(version)
PYTHON
)"

# Build the files of the root before anything is published, because a mistake in an
# article stops the deployment.
work_dir="$(mktemp -d)"
trap 'rm -rf "${work_dir}"' EXIT
index_file="${work_dir}/index"
root_dir="${work_dir}/root"

cp -RL landing "${root_dir}"
scripts/build-blog.py --changelog sqlcj/CHANGELOG.md "${root_dir}"

mike deploy \
  --deploy-prefix "${deploy_prefix}" \
  --update-aliases \
  --push \
  --prop-set-string "tag=${tag}" \
  --title "${tag}" \
  "${version}" latest

mike set-default \
  --deploy-prefix "${deploy_prefix}" \
  --push \
  latest

# Write the files of landing/ to the root of the published branch, and the older
# versions' pages whose addresses change. No other path there is touched, so that a
# CNAME and the deployed versions survive. The landing pages name the deployed release
# and its pg-parser, and the links to the theme's files become files of their own.
branch_tree="$(git rev-parse "${branch}^{tree}")"

find "${root_dir}" -type f -name '*.html' -exec sed -i \
  -e "s/@VERSION@/${tag#v}/g" \
  -e "s/@PG_PARSER_VERSION@/${pg_parser_version}/g" {} +

# A page of an older version names the same page of `latest` as its canonical address,
# or itself where `latest` has no such page. An older version's sitemap, which only
# the version menu reads, names that version's own pages: the menu needs one common
# address in it to stay on the same page.
python3 - "${branch}" "${deploy_prefix}" "${version}" "${root_dir}" <<'PYTHON'
import json
import re
import subprocess
import sys
from pathlib import Path

branch, prefix, latest, root_dir = sys.argv[1:]
ADDRESS = re.compile(
    rb'(<link rel="canonical" href="|<meta property="og:url" content="|<loc>)'
    rb'(https://[^/"<]+/' + re.escape(prefix).encode() + rb'/)[^/"<]+/'
)


def git(*arguments):
    return subprocess.run(["git", *arguments], check=True, stdout=subprocess.PIPE).stdout


files = set(git("ls-tree", "-r", "-z", "--name-only", f"{branch}:{prefix}").decode().split("\0"))
entries = json.loads(git("show", f"{branch}:{prefix}/versions.json"))
versions = [entry["version"] for entry in entries]

# The menu shows the release tag of every version. The first release was deployed with
# the title 0.1.
for entry in entries:
    entry["title"] = (entry.get("properties") or {}).get("tag", entry["title"])
target = Path(root_dir, prefix, "versions.json")
target.parent.mkdir(parents=True, exist_ok=True)
target.write_text(json.dumps(entries, indent=2), "utf-8")

for file in sorted(files):
    version, _, page = file.partition("/")
    if version == latest or version not in versions:
        continue
    if page != "sitemap.xml" and not page.endswith(".html"):
        continue
    in_latest = page.endswith(".html") and f"{latest}/{page}" in files
    named = "latest" if in_latest else version
    before = git("show", f"{branch}:{prefix}/{file}")
    after = ADDRESS.sub(rb"\g<1>\g<2>" + named.encode() + b"/", before)
    if after != before:
        target = Path(root_dir, prefix, file)
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(after)
PYTHON

GIT_INDEX_FILE="${index_file}" git read-tree "${branch}"
while IFS= read -r -d '' file; do
  blob="$(git hash-object -w "${file}")"
  GIT_INDEX_FILE="${index_file}" git update-index \
    --add --cacheinfo "100644,${blob},${file#"${root_dir}/"}"
done < <(find "${root_dir}" -type f -print0)
root_tree="$(GIT_INDEX_FILE="${index_file}" git write-tree)"

if [[ "${root_tree}" == "${branch_tree}" ]]; then
  echo "deploy: the landing pages and the older versions are unchanged"
else
  root_commit="$(
    git commit-tree "${root_tree}" \
      -p "$(git rev-parse "${branch}")" \
      -m "Deployed the landing pages and the addresses of older versions"
  )"
  git update-ref "refs/heads/${branch}" "${root_commit}"
  git push origin "${branch}"
  echo "deploy: wrote the landing pages and the addresses of older versions to ${branch}"
fi

echo "deploy: ${version} (${tag}) is deployed under ${deploy_prefix}/ and aliased latest"

#!/usr/bin/env bash
#
# Deploy the documentation of one sqlcj/sqlcj release tag to gh-pages, and
# rewrite the landing page at the root of that branch.
#
# Usage: scripts/deploy.sh [TAG]
#
#   TAG   a release tag such as v0.1.0. Its site version is <major>.<minor>,
#         and every deployment moves the `latest` alias to it.
#
# Dispatched with no TAG, the deployment redeploys the version `latest` names,
# from the tag recorded for it, and the landing page; older versions stay as
# published.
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

version="${tag#v}"
version="${version%.*}"

# Take the pages from the tag, never from master.
rm -rf sqlcj
git -c advice.detachedHead=false clone \
  --quiet --depth 1 --branch "${tag}" "${sqlcj_repository}" sqlcj
scripts/check-pages.sh

mike deploy \
  --deploy-prefix "${deploy_prefix}" \
  --update-aliases \
  --push \
  --prop-set-string "tag=${tag}" \
  "${version}" latest

mike set-default \
  --deploy-prefix "${deploy_prefix}" \
  --push \
  latest

# Write the landing page and its files to the root of the published branch,
# touching no other path there, so that a CNAME and the deployed versions survive.
# The page names the deployed release in its install snippets, and its fonts and
# icon are links to the theme's.
branch_tree="$(git rev-parse "${branch}^{tree}")"

work_dir="$(mktemp -d)"
trap 'rm -rf "${work_dir}"' EXIT
index_file="${work_dir}/index"
landing_dir="${work_dir}/landing"

cp -RL landing "${landing_dir}"
sed -i "s/@VERSION@/${tag#v}/g" "${landing_dir}/index.html"

GIT_INDEX_FILE="${index_file}" git read-tree "${branch}"
while IFS= read -r -d '' file; do
  blob="$(git hash-object -w "${file}")"
  GIT_INDEX_FILE="${index_file}" git update-index \
    --add --cacheinfo "100644,${blob},${file#"${landing_dir}/"}"
done < <(find "${landing_dir}" -type f -print0)
landing_tree="$(GIT_INDEX_FILE="${index_file}" git write-tree)"

if [[ "${landing_tree}" == "${branch_tree}" ]]; then
  echo "deploy: the landing page is unchanged"
else
  landing_commit="$(
    git commit-tree "${landing_tree}" \
      -p "$(git rev-parse "${branch}")" \
      -m "Deployed the landing page"
  )"
  git update-ref "refs/heads/${branch}" "${landing_commit}"
  git push origin "${branch}"
  echo "deploy: wrote the landing page to the root of ${branch}"
fi

echo "deploy: ${version} (${tag}) is deployed under ${deploy_prefix}/ and aliased latest"

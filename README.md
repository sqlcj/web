# sqlcj website

This repository builds and publishes [sqlcj.org](https://sqlcj.org): the
versioned documentation under `/docs/` and the landing page at the root.

It holds no documentation text of its own. The pages come from
[sqlcj/sqlcj](https://github.com/sqlcj/sqlcj)'s `docs/` directory, checked out
into `sqlcj/` and built by [Zensical](https://zensical.org). A deployment
always reads them from a release tag, such as `v0.1.0`, so the published
documentation describes a release and never the development branch.

What is here:

- `zensical.toml` — the site configuration, including the version selector and
  the navigation, which has three groups:
  - *Get started*: *Overview* and *Quickstart*.
  - *Guides*: *Writing queries*, *Filters, sorting, and pagination*, *Inserts,
    updates, and batches*, *Transactions*, *Type overrides*, *Spring Boot*,
    *Testing*, *Checking in CI*, and *Application architecture*.
  - *Reference*: *Configuration*, *Queries*, *Generated code*, *Supported SQL*,
    *PostgreSQL types*, *Schema input*, *Commands and build plugins*, and
    *Runtime*.
- `overrides/main.html` — the banner shown on an older version.
- `landing/index.html` — the landing page, written to the root of `gh-pages`.
- `scripts/` — the page check and the deployment.
- `requirements.txt` — the pinned Zensical and `mike` versions.

## Building locally

```bash
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
git clone --depth 1 https://github.com/sqlcj/sqlcj.git sqlcj
.venv/bin/zensical build --clean
```

`sqlcj/` and the built `site/` are ignored by Git. Use `zensical serve` instead
of `build` to preview the site, and clone a tag with `--branch v0.1.0` to build
exactly what a deployment would.

`scripts/check-pages.sh` reads the navigation from `zensical.toml` and fails
unless `sqlcj/docs` holds exactly the pages it names. It needs Python 3.11 or
later. The build itself fails on a link or an anchor that does not resolve,
because the configuration sets `strict`.

## Continuous integration

`.github/workflows/ci.yml` runs on every push and pull request against
`master`: it checks out `sqlcj/sqlcj`, checks the pages, and builds the site. It
publishes nothing. Run it from the Actions tab with a `ref` input to build the
pages of another branch, tag, or commit of `sqlcj/sqlcj`.

## Deploying

`.github/workflows/deploy.yml` is dispatched by hand from the Actions tab, after
a release is tagged:

- With a `tag` input such as `v0.1.0`, it deploys that tag's pages to
  `/docs/0.1/`, moves the `latest` alias to it, points `/docs/` at `latest`, and
  rewrites the landing page. A patch release redeploys its minor version's path.
- With the input left empty, it rebuilds the version `latest` names, from the
  tag recorded for that version, and the landing page. Older versions stay as
  published.

The deployment commits to the `gh-pages` branch with the workflow's own token
and keeps nothing else in that branch, so a `CNAME` file there survives. The
version selector and the banner on an older version are driven by
`docs/versions.json`, which the deployment maintains.

Serving `gh-pages` is a repository setting: GitHub Pages and the custom domain
are enabled for this repository in its settings, not by anything in this
repository. Until that is done, a deployment writes `gh-pages` and publishes
nothing.

## License

This repository is licensed under the Apache License, Version 2.0. See
[LICENSE](LICENSE).

# sqlcj website

This repository builds and publishes [sqlcj.org](https://sqlcj.org): the
versioned documentation under `/docs/` and the landing page at the root.

It holds no documentation text of its own. The pages come from
[sqlcj/sqlcj](https://github.com/sqlcj/sqlcj)'s `docs/` directory, checked out
into `sqlcj/` and built by [Zensical](https://zensical.org). A deployment
always reads them from a release tag, such as `v0.1.0`, so the published
documentation describes a release and never the development branch.

What is here:

- `zensical.toml` — the site configuration, including the version selector, the
  light and dark palettes, and the navigation, which has three groups:
  - *Get started*: *Overview* and *Quickstart*.
  - *Guides*: *Writing queries*, *Filters, sorting, and pagination*, *Inserts,
    updates, and batches*, *Transactions*, *Type overrides*, *Spring Boot*,
    *Testing*, *Checking in CI*, and *Application architecture*.
  - *Reference*: *Configuration*, *Queries*, *Generated code*, *Supported SQL*,
    *PostgreSQL types*, *Schema input*, *Commands and build plugins*, and
    *Runtime*.
- `overrides/` — the theme, described [below](#theme):
  - `main.html` — the banner shown on an older version.
  - `partials/logo.html` — the wordmark.
  - `partials/source.html` — the repository link, without the theme's request to
    `api.github.com`.
  - `assets/stylesheets/sqlcj.css` — the colors and type.
  - `assets/javascripts/search.js` — the colors, focus ring, and code font of the
    search dialog.
  - `assets/images/icon.svg` — the icon.
  - `assets/fonts/` — the two fonts and their licenses.
- `landing/` — the landing page, described [below](#landing-page) and written to
  the root of `gh-pages`.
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

## Theme

SQL is always blue and Java always red, in light and dark, and neither color
means anything else.

The site serves its own fonts, so a page asks no other host for anything. Hanken
Grotesk and JetBrains Mono are the variable fonts in `ofl/hankengrotesk` and
`ofl/jetbrainsmono` of [google/fonts](https://github.com/google/fonts), under the
SIL Open Font License 1.1. Each license is published beside its font, as
`*-OFL.txt`. The files were cut with [fonttools](https://github.com/fonttools/fonttools)
to weights 400 to 800 and 400 to 700, and to Latin, arrows, and common symbols:

```bash
fonttools varLib.instancer HankenGrotesk.ttf wght=400:800 -o hanken.ttf
fonttools varLib.instancer JetBrainsMono.ttf wght=400:700 -o jetbrains.ttf
characters='U+0020-007E,U+00A0-017F,U+2010-2015,U+2018-201E,U+2020-2022,U+2026,U+2030,U+2032,U+2033,U+2039,U+203A,U+20AC,U+2122,U+2190-2193,U+2212,U+2260,U+2264,U+2265'
pyftsubset hanken.ttf --unicodes="$characters" --layout-features='*' \
  --flavor=woff2 --output-file=HankenGrotesk.woff2
pyftsubset jetbrains.ttf --unicodes="$characters" --layout-features='*' \
  --flavor=woff2 --output-file=JetBrainsMono.woff2
```

The overrides use only template blocks, class names, icons, and `--md-*`
properties that [Material for MkDocs](https://squidfunk.github.io/mkdocs-material/)
has too, so the site can move to it by configuration. The exception is
`search.js`, which reaches into Zensical's own search dialog: look at the dialog
again, in light and dark, whenever Zensical is upgraded.

## Landing page

`landing/` holds the page at the root of the site: `index.html`, `style.css`, the
fonts, and the icon. It has no script and follows the system's light or dark
setting. Its colors have the names and values of the theme's, so change both
together.

- `landing/fonts` and `landing/icon.svg` are symbolic links to the theme's files
  under `overrides/assets/`, so the repository holds one copy of each. The
  deployment publishes the files themselves.
- `@VERSION@` in `index.html` stands for the version in the install snippets. The
  deployment replaces it with the deployed tag's version, such as `0.1.0`.

Preview the page at <http://localhost:8000>, where the marker stays as it is and
*Get started* leads nowhere:

```bash
python3 -m http.server --directory landing
```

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

The deployment commits to the `gh-pages` branch with the workflow's own token.
At the root it writes the files of `landing/` and removes nothing, so a `CNAME`
file there survives. A file that leaves `landing/` stays published until it is
deleted from the root of `gh-pages` by hand. The version selector and the banner
on an older version are driven by `docs/versions.json`, which the deployment
maintains.

Serving `gh-pages` is a repository setting: GitHub Pages and the custom domain
are enabled for this repository in its settings, not by anything in this
repository. Until that is done, a deployment writes `gh-pages` and publishes
nothing.

## License

This repository is licensed under the Apache License, Version 2.0. See
[LICENSE](LICENSE). The fonts under `overrides/assets/fonts/` are licensed under
the SIL Open Font License 1.1.

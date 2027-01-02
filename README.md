# sqlcj website

This repository is the source of [sqlcj.org](https://sqlcj.org): the versioned
documentation of sqlcj under `/docs/`, the landing page at the root, a page about
`pg-parser`, a blog, and the changelog.

The text of the documentation is not here. It comes from the `docs/` directory of
[sqlcj/sqlcj](https://github.com/sqlcj/sqlcj).

## Build and preview

You need Python 3.11 or later. Build the documentation in a clone of this
repository:

```bash
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
git clone --depth 1 https://github.com/sqlcj/sqlcj.git sqlcj
scripts/check-pages.sh
.venv/bin/zensical build --clean
```

The site is now in `site/`. Git ignores `sqlcj/` and `site/`.

`scripts/check-pages.sh` reads the navigation from `zensical.toml` and fails
unless `sqlcj/docs` holds exactly the pages it names. The build itself fails on a
link or an anchor that does not resolve, because the configuration sets `strict`.

Preview the documentation:

```bash
.venv/bin/zensical serve
```

Preview the landing page and `/pg-parser/`, where the versions stay markers and the
links to the documentation lead nowhere:

```bash
python3 -m http.server --directory landing
```

Both commands serve at `http://localhost:8000`, so run one at a time.

A local build has no version menu, because only a deployment writes the list of
versions. To preview the menu and the banner of an older version, build the pages
twice and write the list by hand:

```bash
preview="$(mktemp -d)"
mkdir "$preview/docs"
for version in 0.1 0.2; do
  MIKE_DOCS_VERSION="$version" .venv/bin/zensical build
  cp -R site "$preview/docs/$version"
done
ln -s 0.2 "$preview/docs/latest"
echo '[{"version": "0.2", "title": "v0.2.0", "aliases": ["latest"]},
  {"version": "0.1", "title": "v0.1.0", "aliases": []}]' > "$preview/docs/versions.json"
python3 -m http.server --directory "$preview"
```

Open `http://localhost:8000/docs/latest/`. The links to the landing page and to
`pg-parser` lead nowhere in this preview.

## What is here

[Zensical](https://zensical.org) builds the documentation from the pages checked out
into `sqlcj/`. A deployment always reads them from a release tag, such as `v0.1.0`,
so the published documentation describes a release and never the development
branch. To build exactly what a deployment would, clone that tag with
`--branch v0.1.0`.

- `zensical.toml` — the site configuration, including the version selector and
  the light and dark palettes. It holds the navigation, which lists every page.
- `overrides/` — the theme, described [below](#theme):
  - `main.html` — the title, the tags for search engines and shared links, and the
    banner shown on an older version.
  - `partials/logo.html` — the wordmark.
  - `partials/source.html` — the header's links and its menu of the editor plugins, which
    a narrow window shows in the drawer. The landing pages repeat them.
  - `partials/copyright.html` — the footer's links and copyright line.
  - `assets/stylesheets/tokens.css` — the design's values.
  - `assets/stylesheets/sqlcj.css` — the rules that use them.
  - `assets/javascripts/search.js` — the look of the search dialog, without its
    button for filters.
  - `assets/javascripts/copy.js` — the check mark and "Copied" beside a copy button.
  - `assets/javascripts/site.js` — new tabs for links to other hosts, the feed, and
    the documentation from an article, the two menus of the header, and the number of
    GitHub stars. The landing pages use it too.
  - `assets/images/icon.svg` and `icon.png` — the icon, and a picture of it for
    search engines, which do not all read an SVG.
  - `assets/fonts/` — the fonts and their licenses.
- `landing/` — the landing page and `/pg-parser/`, described
  [below](#landing-page) and written to the root of `gh-pages`:
  - `index.html` and `pg-parser/index.html` — the two pages.
  - `privacy/index.html` — what the website stores and sends. Change it whenever the
    website stores something else in the browser, or asks another host for something.
  - `404.html` — what GitHub Pages shows for an address that does not exist. It is in
    no sitemap.
  - `css/landing.css` — their style sheet.
  - `landing.js` — the switch of the mode, the copy buttons, and the lines between
    connected code.
  - `site.js` — a link to the documentation's file of that name.
  - `robots.txt`, `sitemap.xml`, and `sitemap-pages.xml` — for
    [search engines](#search-engines-and-shared-links).
  - `preview.png` — the picture shown with a shared link.
  - `css/tokens.css`, `fonts`, `icon.svg`, and `icon.png` — links to the theme's files.
- `blog/` — the articles, described [below](#blog).
- `preview/index.html` — the source of `preview.png`. It is not published.
- `scripts/` — the page check, the blog and the changelog, and the deployment.
- `requirements.txt` — the pinned Zensical and `mike` versions.

## Theme

The documentation is dark for every new visitor, whatever the system is set to, and
also without a script. The switch in the header changes the mode. The browser stores
the choice under the key `/.__palette`, which `scope = "/"` in `zensical.toml` makes
one for the whole host, so it holds across pages and versions. A published version
keeps the theme it was built with.

`tokens.css` is the one file with the design's values, for the documentation and the
landing pages: the colors of both modes, the fonts, the type sizes, the main spaces,
and the corners. No other file names a color, except the icon. Change a value there
to change the look, and check that text keeps a contrast of 4.5:1 with its ground,
and large text and the edges of controls 3:1, in both modes.

`main.html`, `partials/`, and `search.js` depend on Zensical's templates and markup.
Look at the search dialog again, in light and dark, whenever Zensical is upgraded,
because `search.js` reaches into it. Compare `partials/copyright.html` with
Zensical's own then, too, and check that no built page has a
`<meta name="generator">` tag. `main.html` removes it by its exact text:

```bash
grep -rl 'name="generator"' site
```

### Fonts

The site serves its own fonts. A page asks one other host for one thing: `site.js`
gets the number of stars from `api.github.com`, at most once an hour in a browser.

Schibsted Grotesk and JetBrains Mono are the variable fonts in `ofl/schibstedgrotesk`
and `ofl/jetbrainsmono` of [google/fonts](https://github.com/google/fonts), under the
SIL Open Font License 1.1. Each license is published beside its font, as `*-OFL.txt`.

Until Schibsted Grotesk is loaded, a common font stands in for it. `tokens.css` gives
that font the width and the height of Schibsted Grotesk, so that the page does not
move. Measure them again if the text font changes.

The files were cut with [fonttools](https://github.com/fonttools/fonttools)
to weights 400 to 700, and to Latin, arrows, and common symbols:

```bash
fonttools varLib.instancer SchibstedGrotesk.ttf wght=400:700 -o schibsted.ttf
fonttools varLib.instancer JetBrainsMono.ttf wght=400:700 -o jetbrains.ttf
pyftsubset schibsted.ttf --layout-features=kern,liga,locl,tnum \
  --unicodes='U+0020-007E,U+00A0-00FF,U+0131,U+0152,U+0153,U+2013,U+2014,U+2018-201A,U+201C-201E,U+2022,U+2026,U+20AC,U+2190-2193,U+2212' \
  --flavor=woff2 --output-file=SchibstedGrotesk.woff2
pyftsubset jetbrains.ttf --layout-features='*' \
  --unicodes='U+0020-007E,U+00A0-017F,U+2010-2015,U+2018-201E,U+2020-2022,U+2026,U+2030,U+2032,U+2033,U+2039,U+203A,U+20AC,U+2122,U+2190-2193,U+2212,U+2260,U+2264,U+2265' \
  --flavor=woff2 --output-file=JetBrainsMono.woff2
```

## Landing page

`landing/` holds the page at the root of the site and the page at `/pg-parser/`. They
are plain HTML, edited by hand, and share one style sheet and one script. Their
header and footer are the same as on `/privacy/` and in `404.html`, so change the four
pages together. The blog takes them from `index.html`.

- **Links to the theme.** `css/tokens.css`, `fonts`, `icon.svg`, and `icon.png` are
  symbolic links to the files under `overrides/assets/`, so the repository holds one
  copy of each.
  The deployment publishes the files themselves. The pages address their files from
  the root, as in `/css/landing.css`.
- **Versions.** `@VERSION@` stands for the deployed version of sqlcj, such as `0.1.0`,
  and `@PG_PARSER_VERSION@` for the `pg-parser` version in that release's `pom.xml`.
  The deployment replaces both in every HTML file.
- **Light and dark.** The pages are dark for every new visitor. They read and write the
  documentation's own setting, `/.__palette`, in Zensical's format, so a choice made
  on one side holds on the other. Compare the format in `landing.js` with Zensical's
  whenever Zensical is upgraded.
- **Without a script** everything can be read, and the choices under *Install* work.
  Only the switch and the lines between connected code are missing.
- **Print** has light colors and shows all four ways to install.
- **The text** comes from the READMEs of sqlcj and `pg-parser`, and the code from
  sqlcj's example projects and those READMEs. Change it here when it changes there.

## Blog

Each article is one Markdown file, `blog/<name>.md`, and its address is
`/blog/<name>/`. It starts with these fields:

```yaml
---
title: What Is sqlcj?
description: One sentence for the list, search engines, and shared links.
tags: [java, sql, postgres]
date: 2027-01-31
---
```

- **Publish an article** by giving it a `date` and running the deployment with an empty
  `tag`. Without a date, or with one in the future, an article is a draft and is left
  out. It still stands in this repository for everyone to read.
- **Remove a published article** by removing its file or its `date`, and running the
  deployment. It leaves the list, the feed, and the sitemap, but its page stays
  published until it is deleted from `gh-pages` by hand.
- `author` is optional and shows a name above the text.
- The title is a field, so the text begins without a heading. Its headings start with
  `##`.
- A link to another article is written `[text](other-name.md)`. The build fails if that
  article is not published.
- An address stays the same if the file keeps its name. Do not rename a published one.

`scripts/build-blog.py` writes the pages, the list, and the feed `/blog/feed.xml` into a
copy of `landing/`, and adds the pages to its sitemap. It takes the header and the
footer from `landing/index.html`. The style is `landing/css/blog.css`. A mistake in an
article stops the deployment before it publishes anything.

Preview the blog with its drafts, together with the landing pages:

```bash
root="$(mktemp -d)/root"
cp -RL landing "$root"
.venv/bin/python scripts/build-blog.py --drafts "$root"
python3 -m http.server --directory "$root"
```

Open `http://localhost:8000/blog/`.

## Changelog

`/changelog/` is the `CHANGELOG.md` of the deployed release tag, so its text is changed
in [sqlcj/sqlcj](https://github.com/sqlcj/sqlcj). `scripts/build-blog.py` writes it with
the look of an article. It leaves out the section `Unreleased`, and its links to `docs/`
lead to `/docs/latest/`. A link to any other file stops the deployment.

To preview it, add `--changelog sqlcj/CHANGELOG.md` to the command above.

## Search engines and shared links

Every page has its own title and description, one canonical address, and the tags
that a shared link is shown with. In the documentation, `overrides/main.html` writes
them, and the description comes from the page's front matter in sqlcj/sqlcj. The
landing pages hold their own. The landing page also names the site for search engines,
as JSON-LD.

- **Canonical addresses.** `canonical_version` in `zensical.toml` makes every version
  name the page under `/docs/latest/`, so that an old version does not compete with the
  newest. Where `latest` no longer has a page, the deployment makes the old page name
  its own address, such as `/docs/0.1/<page>/`. If a later version has the page
  again, the old one names `latest` again. A local build ignores `canonical_version`.
- **Sitemaps.** `landing/sitemap.xml` names two others: `sitemap-pages.xml`, and the
  one that Zensical writes for `latest`. Add a new page under `landing/` to
  `sitemap-pages.xml` by hand. The sitemap of an older version is for the version menu
  alone. The deployment makes it name that version's own pages.
- **`/docs/` alone** is a redirect, so no link, canonical address, or sitemap names it.

Make both pictures again when their source, the colors, or the fonts change. Both
commands run at the root of this repository and need Chrome:

```bash
google-chrome --headless --hide-scrollbars --window-size=192,192 \
  --default-background-color=00000000 \
  --screenshot=overrides/assets/images/icon.png \
  "file://$PWD/overrides/assets/images/icon.svg"
google-chrome --headless --hide-scrollbars --window-size=1200,630 \
  --virtual-time-budget=5000 --screenshot=landing/preview.png \
  "file://$PWD/preview/index.html"
```

`preview/index.html` uses the theme's `tokens.css` and the landing pages' style sheet
and script, so it follows the design.

## Continuous integration

`.github/workflows/ci.yml` runs on every push and pull request against
`master`: it checks out `sqlcj/sqlcj`, checks the pages, and builds the site. It
publishes nothing. Run it from the Actions tab with a `ref` input to build the
pages of another branch, tag, or commit of `sqlcj/sqlcj`. It also builds the changelog, and
the blog with its drafts.

## Deploying

`.github/workflows/deploy.yml` is dispatched by hand from the Actions tab, after
a release is tagged:

- With a `tag` input such as `v0.1.0`, it deploys that tag's pages to
  `/docs/0.1/`, moves the `latest` alias to it, points `/docs/` at `latest`, and
  rewrites the landing pages, the blog, and the changelog. A patch release redeploys its minor
  version's path.
- With the input left empty, it rebuilds the version `latest` names, from the
  tag recorded for that version, the landing pages, the blog, and the changelog.

Older versions stay as published, except for the
[addresses](#search-engines-and-shared-links) that they give to search engines. Every
deployment checks those.

The deployment stops before it publishes anything if `pg-parser.version` in the tag's
`pom.xml` is missing or is not a release, such as `18.1.0` or `18.1.0.1`, because
`/pg-parser/` tells the reader to install that version.

The deployment commits to the `gh-pages` branch with the workflow's own token.
At the root it writes the files of `landing/`, such as `index.html`,
`404.html`, `pg-parser/index.html`, `privacy/index.html`, `css/`, `fonts/`, `landing.js`,
`icon.svg`, `icon.png`, `preview.png`, `robots.txt`, `sitemap.xml`, and `sitemap-pages.xml`. It removes
nothing, so a `CNAME` file there survives. A file that leaves `landing/` stays
published until it is deleted from the root of `gh-pages` by hand. The version
selector and the banner on an older version are driven by `docs/versions.json`,
which the deployment maintains. The selector shows the release tag, such as `v0.1.0`,
and the address keeps only `0.1`, so a patch release replaces the pages of the one before.

Serving `gh-pages` is a repository setting: GitHub Pages and the custom domain
are enabled for this repository in its settings, not by anything in this
repository.

## License

This repository is licensed under the Apache License, Version 2.0. See
[LICENSE](LICENSE). The fonts under `overrides/assets/fonts/` are licensed under
the SIL Open Font License 1.1.

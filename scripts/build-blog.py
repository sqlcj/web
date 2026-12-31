#!/usr/bin/env python3
"""Write the blog and the changelog into a copy of landing/.

Usage: scripts/build-blog.py [--drafts] [--changelog FILE] ROOT

ROOT is a copy of landing/. The blog is written to ROOT/blog/, with one page for
each article, the list of articles, and a feed, and its pages are added to
ROOT/sitemap-pages.xml.

An article is a file blog/<name>.md, and its address is /blog/<name>/. It starts with
the fields title, description, tags, and date, and optionally author. An article
without a date, or with a date in the future, is a draft: it is left out unless
--drafts is given.

FILE is the CHANGELOG.md of a sqlcj/sqlcj checkout. It becomes /changelog/, with its
links to docs/ leading to the latest documentation, and without unreleased changes.

Needs the packages that Zensical brings: Markdown, pymdown-extensions, and PyYAML.
"""

import argparse
import datetime
import html
import json
import re
import sys
from email.utils import format_datetime
from pathlib import Path

import markdown
import yaml

SITE = "https://sqlcj.org"
BLOG_TITLE = "Blog"
BLOG_DESCRIPTION = "Articles about sqlcj and type-safe SQL in Java."
WORDS_PER_MINUTE = 220
CHANGELOG_TITLE = "Changelog"
CHANGELOG_DESCRIPTION = "What changed in each release of sqlcj."
REQUIRED = {"title", "description", "tags"}
KNOWN = REQUIRED | {"date", "author"}

repository = Path(__file__).resolve().parent.parent
escape = html.escape


def fail(path, message):
    sys.exit(f"build-blog: {path.name}: {message}")


class Post:
    def __init__(self, path, today):
        self.slug = path.stem
        if not re.fullmatch(r"[a-z0-9]+(-[a-z0-9]+)*", self.slug):
            fail(path, "the name must be lower-case words joined by hyphens")
        parts = re.fullmatch(r"---\n(.*?)\n---\n(.*)", path.read_text("utf-8"), re.S)
        if not parts:
            fail(path, "no fields between two lines of ---")
        fields = yaml.safe_load(parts[1])
        if not isinstance(fields, dict):
            fail(path, "the fields are not names with values")
        if missing := REQUIRED - fields.keys():
            fail(path, f"missing {', '.join(sorted(missing))}")
        if unknown := fields.keys() - KNOWN:
            fail(path, f"unknown {', '.join(sorted(unknown))}")

        self.path = path
        self.title = fields["title"]
        self.description = fields["description"]
        self.tags = fields["tags"]
        self.author = fields.get("author")
        self.date = fields.get("date")
        if self.date is not None and type(self.date) is not datetime.date:
            fail(path, "the date must look like 2027-01-31")
        self.published = self.date is not None and self.date <= today
        self.source = parts[2]
        if re.search(r"^# ", re.sub(r"```.*?```", "", self.source, flags=re.S), re.M):
            fail(path, "the title is a field, so the text needs no heading with one #")
        self.minutes = max(1, round(len(self.source.split()) / WORDS_PER_MINUTE))

    @property
    def address(self):
        return f"/blog/{self.slug}/"

    def day(self):
        if self.date is None:
            return '<span class="draft">Draft</span>'
        shown = f"{self.date.day} {self.date:%B %Y}"
        return f'<time datetime="{self.date.isoformat()}">{shown}</time>'

    def body(self, posts):
        """The text as HTML. A link to <name>.md leads to that article."""

        def link(match):
            target = posts.get(match[1])
            if target is None:
                fail(self.path, f"links to {match[1]}.md, which is not published")
            return f"]({target.address}{match[2] or ''})"

        text = re.sub(r"\]\(([a-z0-9-]+)\.md(#[^)]*)?\)", link, self.source)
        return to_html(text)


def to_html(text):
    result = markdown.markdown(
        text,
        extensions=["pymdownx.superfences", "pymdownx.highlight", "tables", "toc"],
        extension_configs={"pymdownx.highlight": {"pygments_lang_class": True}},
    )
    # A long line scrolls, also with the keyboard.
    return result.replace("<pre>", '<pre tabindex="0" role="region" aria-label="Code">')


def frame(current):
    """The parts that the blog shares with the landing page, so that they stay the same."""
    page = (repository / "landing/index.html").read_text("utf-8")
    parts = re.search(r"(<body.*?</header>).*?(<footer.*</html>\n?)", page, re.S)
    header = parts[1]
    link = f'href="{current}">'
    if header.count(link) != 1:
        sys.exit(f"build-blog: the header of landing/index.html needs one link to {current}")
    return header.replace(link, f'href="{current}" aria-current="page">'), parts[2]


def page(title, description, address, kind, main, extra=""):
    header, footer = frame("/changelog/" if address == "/changelog/" else "/blog/")
    title, description, url = escape(title), escape(description), SITE + address
    return f"""<!DOCTYPE html>
<html lang="en">
  <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>{title} - sqlcj</title>
    <meta name="description" content="{description}">
    <link rel="canonical" href="{url}">
    <link rel="icon" href="/icon.svg">
    <link rel="icon" type="image/png" sizes="192x192" href="/icon.png">
    <link rel="alternate" type="application/rss+xml" title="sqlcj blog" href="/blog/feed.xml">
    <meta property="og:type" content="{kind}">
    <meta property="og:site_name" content="sqlcj">
    <meta property="og:title" content="{title}">
    <meta property="og:description" content="{description}">
    <meta property="og:url" content="{url}">
    <meta property="og:image" content="{SITE}/preview.png">
    <meta property="og:image:width" content="1200">
    <meta property="og:image:height" content="630">
    <meta property="og:image:alt" content="A PostgreSQL query beside the Java code that calls it, with lines between the parts that belong together">
    <meta name="twitter:card" content="summary_large_image">
{extra}    <link rel="stylesheet" href="/css/tokens.css">
    <link rel="stylesheet" href="/css/landing.css">
    <link rel="stylesheet" href="/css/blog.css">
    <script src="/landing.js" defer></script>
    <script src="/site.js" defer></script>
  </head>
  {header}
    <main class="wrap" id="main">
{main}
    </main>
    {footer}"""


def post_page(post, posts, newer, older):
    data = {
        "@context": "https://schema.org",
        "@type": "BlogPosting",
        "headline": post.title,
        "description": post.description,
        "url": SITE + post.address,
    }
    extra = ""
    if post.date:
        data["datePublished"] = post.date.isoformat()
        extra += f'    <meta property="article:published_time" content="{post.date.isoformat()}">\n'
    if post.author:
        data["author"] = {"@type": "Person", "name": post.author}
        extra += f'    <meta name="author" content="{escape(post.author)}">\n'
    # "<" cannot end the script element early when it is written as an escape.
    encoded = json.dumps(data, ensure_ascii=False).replace("<", "\\u003c")
    extra += f'    <script type="application/ld+json">{encoded}</script>\n'

    by = f"{escape(post.author)} · " if post.author else ""
    others = "".join(
        f'\n          <a href="{other.address}"><span>{label}</span>{escape(other.title)}</a>'
        for label, other in (("Newer", newer), ("Older", older))
        if other
    )
    if others:
        others = f"""
        <nav class="others" aria-label="More articles">{others}
        </nav>"""
    main = f"""      <article class="article">
        <header>
          <p class="meta"><a href="/blog/">{BLOG_TITLE}</a></p>
          <h1>{escape(post.title)}</h1>
          <p class="meta">{by}{post.day()} · {post.minutes} min read</p>
        </header>
        <div class="text">
{post.body(posts)}
        </div>{others}
      </article>"""
    return page(post.title, post.description, post.address, "article", main, extra)


def list_page(posts):
    items = "".join(
        f"""
          <li>
            <p class="meta">{post.day()} · {post.minutes} min read</p>
            <h2><a href="{post.address}">{escape(post.title)}</a></h2>
            <p>{escape(post.description)}</p>
          </li>"""
        for post in posts
    )
    content = (
        f'<ul class="posts">{items}\n        </ul>' if posts else "<p>The first article is coming soon.</p>"
    )
    main = f"""      <div class="article">
        <header>
          <h1>{BLOG_TITLE}</h1>
          <p class="intro">{escape(BLOG_DESCRIPTION)} <a href="/blog/feed.xml">RSS</a></p>
        </header>
        {content}
      </div>"""
    return page(BLOG_TITLE, BLOG_DESCRIPTION, "/blog/", "website", main)


def changelog_page(path):
    """The changelog as a page. Its links to files lead to the latest documentation."""
    text = path.read_text("utf-8")
    text = re.sub(r"^# .*\n", "", text, count=1)
    text = re.sub(r"^## Unreleased\n.*?(?=^## )", "", text, flags=re.S | re.M)
    if not re.search(r"^## [0-9]", text, re.M):
        fail(path, "no released version")

    def link(match):
        name = "" if match[1] == "index" else f"{match[1]}/"
        return f"](/docs/latest/{name}{match[2] or ''})"

    text = re.sub(r"\]\(docs/([a-z0-9/-]+)\.md(#[^)]*)?\)", link, text)
    if left := re.search(r"\]\((?!https://|/docs/latest/|#)[^)]*\)", text):
        fail(path, f"a link that the website does not have: {left[0]}")
    main = f"""      <article class="article">
        <header>
          <h1>{CHANGELOG_TITLE}</h1>
        </header>
        <div class="text">
{to_html(text)}
        </div>
      </article>"""
    return page(CHANGELOG_TITLE, CHANGELOG_DESCRIPTION, "/changelog/", "website", main)


def feed(posts):
    def moment(date):
        midnight = datetime.datetime.combine(date, datetime.time(), datetime.timezone.utc)
        return format_datetime(midnight, usegmt=True)

    items = "".join(
        f"""
    <item>
      <title>{escape(post.title)}</title>
      <link>{SITE}{post.address}</link>
      <guid>{SITE}{post.address}</guid>
      <pubDate>{moment(post.date)}</pubDate>
      <description>{escape(post.description)}</description>
    </item>"""
        for post in posts
        if post.date
    )
    return f"""<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0" xmlns:atom="http://www.w3.org/2005/Atom">
  <channel>
    <title>sqlcj blog</title>
    <link>{SITE}/blog/</link>
    <description>{escape(BLOG_DESCRIPTION)}</description>
    <language>en</language>
    <atom:link href="{SITE}/blog/feed.xml" rel="self" type="application/rss+xml"/>{items}
  </channel>
</rss>
"""


def add_to_sitemap(root, posts, changelog):
    sitemap = root / "sitemap-pages.xml"
    text = sitemap.read_text("utf-8")
    entries = f"  <url>\n    <loc>{SITE}/blog/</loc>\n  </url>\n" if posts else ""
    if changelog:
        entries += f"  <url>\n    <loc>{SITE}/changelog/</loc>\n  </url>\n"
    for post in posts:
        day = f"\n    <lastmod>{post.date.isoformat()}</lastmod>" if post.date else ""
        entries += f"  <url>\n    <loc>{SITE}{post.address}</loc>{day}\n  </url>\n"
    sitemap.write_text(text.replace("</urlset>", entries + "</urlset>"), "utf-8")


def write(root, address, text):
    target = root / address.strip("/") / "index.html"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(text, "utf-8")


def main():
    parser = argparse.ArgumentParser(description="Write the blog and the changelog into a copy of landing/.")
    parser.add_argument("--drafts", action="store_true", help="also write the drafts")
    parser.add_argument("--changelog", type=Path, metavar="FILE", help="the CHANGELOG.md to write as a page")
    parser.add_argument("root", type=Path, help="the copy of landing/")
    options = parser.parse_args()
    root = options.root.resolve()
    if root == repository / "landing" or not (root / "sitemap-pages.xml").is_file():
        sys.exit("build-blog: ROOT must be a copy of landing/, not landing/ itself")

    today = datetime.datetime.now(datetime.timezone.utc).date()
    every = [Post(path, today) for path in sorted((repository / "blog").glob("*.md"))]
    shown = [post for post in every if post.published or options.drafts]
    # The newest first, and the drafts without a date before all of them.
    shown.sort(key=lambda post: post.slug)
    shown.sort(key=lambda post: post.date or datetime.date.max, reverse=True)

    by_slug = {post.slug: post for post in shown}
    for index, post in enumerate(shown):
        newer = shown[index - 1] if index else None
        older = shown[index + 1] if index + 1 < len(shown) else None
        write(root, post.address, post_page(post, by_slug, newer, older))
    write(root, "/blog/", list_page(shown))
    (root / "blog/feed.xml").write_text(feed(shown), "utf-8")
    if options.changelog:
        write(root, "/changelog/", changelog_page(options.changelog))
    add_to_sitemap(root, shown, options.changelog)
    print(f"build-blog: wrote {len(shown)} articles, left out {len(every) - len(shown)} drafts")


if __name__ == "__main__":
    main()

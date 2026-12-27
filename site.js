// For every page of the site. landing/site.js is a link to this file.

// A link to another host opens in a new tab. So do the blog's feed, and a link from an
// article to the documentation, so that the article stays open.
for (const link of document.querySelectorAll(
  'a[href^="http"], a[href$=".xml"], .article .text a[href^="/docs/"]'
)) {
  if (link.host !== location.host || !link.matches('[href^="http"]')) {
    link.target = "_blank";
    link.rel = "noopener";
  }
}

// Shows "Copied" at a copy button. Every call starts the time and the effect again.
const copiedTimers = new WeakMap();

function showCopied(button) {
  clearTimeout(copiedTimers.get(button));
  button.classList.remove("copied");
  void button.offsetWidth; // Without a layout in between, the effect would not restart.
  button.classList.add("copied");
  copiedTimers.set(button, setTimeout(() => button.classList.remove("copied"), 1600));
}

// The number of GitHub stars. A browser asks GitHub at most once an hour, and without
// an answer, or without a star yet, a link shows neither the number nor its icon.
{
  const KEY = "sqlcj.stars";
  const HOUR = 60 * 60 * 1000;

  const show = (count) => {
    if (!(count > 0)) return;
    const text = new Intl.NumberFormat("en", { notation: "compact" }).format(count);
    for (const place of document.querySelectorAll(".stars")) {
      place.textContent = text;
      place.setAttribute("aria-label", `${count} stars`);
    }
  };
  const stored = () => {
    try {
      const { count, time } = JSON.parse(localStorage.getItem(KEY));
      return Date.now() - time < HOUR ? count : undefined;
    } catch {
      return undefined;
    }
  };
  const load = async () => {
    const response = await fetch("https://api.github.com/repos/sqlcj/sqlcj");
    if (!response.ok) return;
    const count = (await response.json()).stargazers_count;
    show(count);
    localStorage.setItem(KEY, JSON.stringify({ count, time: Date.now() }));
  };

  const count = stored();
  if (count === undefined) load().catch(() => {});
  else show(count);
}

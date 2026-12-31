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

// The menu in the header closes on a click anywhere but its own button, on Escape, and
// when the Tab key leaves it.
for (const menu of document.querySelectorAll(".menu")) {
  const button = menu.querySelector("summary");
  document.addEventListener("click", (event) => {
    if (!button.contains(event.target)) menu.open = false;
  });
  document.addEventListener("keydown", (event) => {
    if (event.key !== "Escape" || !menu.open) return;
    menu.open = false;
    button.focus();
  });
  menu.addEventListener("focusout", (event) => {
    if (event.relatedTarget && !menu.contains(event.relatedTarget)) menu.open = false;
  });
}

// The version menu of the documentation opens and closes in the same way. The theme writes
// it into the page later, so the document listens in its place.
{
  const version = (open) => document.querySelector(`.md-version__current${open}`);
  const close = () => version('[aria-expanded="true"]')?.setAttribute("aria-expanded", "false");
  document.addEventListener("click", (event) => {
    const button = event.target.closest(".md-version__current");
    const opens = button && button.getAttribute("aria-expanded") !== "true";
    close();
    if (opens) button.setAttribute("aria-expanded", "true");
  });
  document.addEventListener("keydown", (event) => {
    if (event.key !== "Escape" || !version('[aria-expanded="true"]')) return;
    close();
    version("").focus();
  });
  document.addEventListener("focusin", (event) => {
    if (!event.target.closest(".md-version")) close();
  });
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

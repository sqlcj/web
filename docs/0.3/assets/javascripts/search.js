// Zensical draws its search dialog in a shadow root, which the page's style sheet
// cannot reach. This gives the dialog the site's colors, code font, and focus ring,
// and hides the button for filters, because the pages have no tags to filter by. The
// search field needs no ring, because it always has the focus when the dialog opens.
{
  const host = [...document.body.children].find((element) => element.shadowRoot);
  if (host) {
    const style = document.createElement("style");
    // The dialog writes its colors as rgb(var(--color-background) / <alpha>), so
    // each one is given as the inside of a relative color. A browser without
    // relative colors keeps Zensical's own.
    style.textContent = `
      @supports (color: rgb(from currentcolor r g b)) {
        :host > *, :host > * * {
          --color-background: from var(--surface) r g b !important;
          --color-background-subtle: from var(--raised) r g b !important;
          --color-foreground: from var(--ink) r g b !important;
          --color-highlight: var(--link) !important;
          --alpha-light: 0.97 !important;
        }
      }
      button[aria-label="Filters"], [id$="-filters"] { display: none; }
      button svg { stroke: var(--ink-2) !important; opacity: 1 !important; }
      [role="status"] { color: var(--ink-2) !important; }
      menu { color: var(--ink-2) !important; }
      input::placeholder { color: var(--ink-2); }
      input { outline: none !important; }
      :is(a, button):focus-visible { outline: 2px solid var(--focus); outline-offset: -2px; }
      code { font-family: var(--mono), monospace; font-variant-ligatures: none; }
    `;
    host.shadowRoot.append(style);
  }
}

// When the dialog closes, the button in the header gets the focus back. It shows its
// ring only if the Tab key was used after the last click or tap.
{
  const button = document.querySelector(".md-search__button");
  let tabbed = false;
  addEventListener("keydown", (event) => (tabbed ||= event.key === "Tab"), true);
  addEventListener("pointerdown", () => (tabbed = false), true);
  button?.addEventListener("focus", () => button.classList.toggle("no-ring", !tabbed));
}

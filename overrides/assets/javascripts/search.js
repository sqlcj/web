// Zensical draws its search dialog in a shadow root, which the page's style sheet
// cannot reach. Three of its texts have too little contrast, its field shows no
// focus ring, and its code has the system's font. This adds the missing rules to
// that root. Where there is no such root, as in Material for MkDocs, it does
// nothing.
{
  const host = [...document.body.children].find((element) => element.shadowRoot);
  if (host) {
    const style = document.createElement("style");
    style.textContent = `
      menu { color: var(--muted) !important; }
      h4 { opacity: 1 !important; }
      input::placeholder { color: var(--muted); }
      input:focus-visible { outline: 2px solid var(--fg); border-radius: 4px; }
      code { font-family: "JetBrains Mono", monospace; font-variant-ligatures: none; }
    `;
    host.shadowRoot.append(style);
  }
}

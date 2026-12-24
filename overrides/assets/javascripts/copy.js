// Zensical copies a code block while it handles the click on the block's button, and the
// browser reports each copy with an event of its own. So a copy event during such a
// click means that this button has copied.
{
  let pressed;

  document.addEventListener("click", (event) => {
    pressed = event.target.closest?.('.md-code__button[data-md-type="copy"]');
  }, true);
  document.addEventListener("copy", () => {
    if (pressed) showCopied(pressed);
  }, true);
  window.addEventListener("click", () => {
    pressed = undefined;
  });
}

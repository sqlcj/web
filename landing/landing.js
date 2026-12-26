// The mode is stored in Zensical's place and format, so that these pages share it
// with the documentation. The pages' own inline script applies a stored light mode
// before the first paint.
const PALETTE = "/.__palette";
const SCHEMES = ["slate", "default"];

const scheme = () => document.body.getAttribute("data-md-color-scheme");
const setScheme = (value) => document.body.setAttribute("data-md-color-scheme", value);

document.querySelector(".mode").addEventListener("click", () => {
  const index = scheme() === "slate" ? 1 : 0;
  setScheme(SCHEMES[index]);
  const color = { media: "None", scheme: SCHEMES[index], primary: "custom", accent: "custom" };
  try {
    localStorage.setItem(PALETTE, JSON.stringify({ index, color }));
  } catch {
    // Without storage the choice holds for this page alone.
  }
});

// The Back button can restore a page as it was left, before the mode was changed on
// another one.
window.addEventListener("pageshow", (event) => {
  if (!event.persisted) return;
  try {
    const stored = JSON.parse(localStorage.getItem(PALETTE)).color.scheme;
    if (SCHEMES.includes(stored)) setScheme(stored);
  } catch {
    // Nothing usable is stored, so the mode stays.
  }
});

// A connected pair: pointing at a mark shows its partners, and a line joins the row
// of a mark in the first code with the row of its partner in the second.
const LINE_GAP = 9; // between two lines that start or end on the same row
const CODE_GAP = 10; // between the code and the end of a line

for (const pair of document.querySelectorAll(".pair")) {
  const wires = pair.querySelector(".wires");
  const from = pair.querySelector(".from");
  const to = pair.querySelector(".to");

  const activate = (number) => {
    pair.toggleAttribute("data-active", number !== undefined);
    for (const part of pair.querySelectorAll("[data-n]")) {
      part.classList.toggle("active", part.dataset.n === number);
    }
  };
  pair.addEventListener("pointerover", (event) => {
    activate(event.target.closest("[data-n]")?.dataset.n);
  });
  pair.addEventListener("pointerleave", () => activate(undefined));

  const draw = () => {
    wires.replaceChildren();
    const box = wires.getBoundingClientRect();
    if (box.width === 0) return;

    // The height of each number's first mark, and where its line meets it: lines
    // that share a row lie side by side.
    const ends = (side) => {
      const rows = new Map();
      const seen = new Set();
      for (const mark of side.querySelectorAll("mark")) {
        const number = mark.dataset.n;
        if (seen.has(number)) continue;
        seen.add(number);
        const rect = mark.getBoundingClientRect();
        const row = Math.round(rect.top + rect.height / 2 - box.top);
        rows.set(row, [...(rows.get(row) ?? []), number]);
      }
      const found = new Map();
      for (const [row, numbers] of rows) {
        numbers.forEach((number, i) => {
          found.set(number, { row, y: row + (i - (numbers.length - 1) / 2) * LINE_GAP });
        });
      }
      return found;
    };
    // The left and right edges of the code on one row.
    const edges = (side, row) => {
      const range = document.createRange();
      const rects = [...side.querySelectorAll("code")].flatMap((code) => {
        range.selectNodeContents(code);
        return [...range.getClientRects()].filter(
          (rect) => rect.width > 1 && rect.top - box.top < row && rect.bottom - box.top > row,
        );
      });
      return {
        left: Math.min(...rects.map((rect) => rect.left)) - box.left,
        right: Math.max(...rects.map((rect) => rect.right)) - box.left,
      };
    };
    const add = (name, number, attributes) => {
      const element = document.createElementNS("http://www.w3.org/2000/svg", name);
      element.setAttribute("class", `m${number}`);
      element.dataset.n = number;
      for (const [key, value] of Object.entries(attributes)) element.setAttribute(key, value);
      wires.append(element);
    };

    const ending = ends(to);
    for (const [number, start] of ends(from)) {
      const end = ending.get(number);
      if (!end) continue;
      const width = box.width;
      const x1 = Math.min(0, edges(from, start.row).right + CODE_GAP);
      const x2 = Math.max(width, edges(to, end.row).left - CODE_GAP);
      const curve = `C ${width * 0.55} ${start.y} ${width * 0.45} ${end.y} ${width} ${end.y}`;
      add("path", number, { d: `M ${x1} ${start.y} H 0 ${curve} H ${x2}` });
      add("circle", number, { cx: x1, cy: start.y, r: 3.5 });
      add("circle", number, { cx: x2, cy: end.y, r: 3.5 });
    }
  };
  // The observer also calls draw once at the start. A font that arrives later moves
  // the code without a change of the pair's size.
  new ResizeObserver(draw).observe(pair);
  document.fonts.ready.then(draw);
}

// A copy button on every code block under Install and in an article, as in the
// documentation.
// site.js shows the copy at the button, and the status tells it to screen readers.
const status = document.createElement("p");
status.className = "vh";
status.setAttribute("role", "status");
document.body.append(status);

// Some browsers refuse the clipboard's own interface, such as one inside another
// application. The older command copies what is selected.
const copy = async (pre) => {
  try {
    await navigator.clipboard.writeText(pre.textContent);
    return true;
  } catch {
    const selection = getSelection();
    selection.selectAllChildren(pre);
    const copied = document.execCommand("copy");
    selection.removeAllRanges();
    return copied;
  }
};

for (const pre of document.querySelectorAll(".panel pre, .text pre")) {
  const box = document.createElement("div");
  const button = document.createElement("button");
  box.className = "copybox";
  button.type = "button";
  button.className = "copy";
  button.setAttribute("aria-label", "Copy to clipboard");
  pre.before(box);
  box.append(pre, button);
  button.addEventListener("click", async () => {
    if (!(await copy(pre))) return; // The button does not claim a copy that failed.
    showCopied(button);
    status.textContent = "";
    status.textContent = "Copied to clipboard";
  });
}

// Paste into the browser console (or agent-browser eval) on a workout page.
// Reports page overflow, controls outside their card, and field values that do not fit.
(() => {
  const bad = [];
  document.querySelectorAll(".exercise-group, .workout-editor > .exercise-set").forEach(box => {
    const r = box.getBoundingClientRect(), cs = getComputedStyle(box);
    const left = r.left + parseFloat(cs.paddingLeft) + parseFloat(cs.borderLeftWidth) - 0.5;
    const right = r.right - parseFloat(cs.paddingRight) - parseFloat(cs.borderRightWidth) + 0.5;
    box.querySelectorAll("input:not([type=hidden]), button, a, span, h2").forEach(el => {
      const e = el.getBoundingClientRect();
      if (e.width && (e.right > right || e.left < left)) bad.push((el.getAttribute("aria-label") || el.textContent || el.name).slice(0,20) + " +" + Math.round(e.right - right));
    });
  });
  const ctx = document.createElement("canvas").getContext("2d");
  document.querySelectorAll(".workout-editor input:not([type=hidden])").forEach(i => {
    const cs = getComputedStyle(i); ctx.font = cs.font;
    const room = i.clientWidth - parseFloat(cs.paddingLeft) - parseFloat(cs.paddingRight);
    if (ctx.measureText(i.value).width > room + 0.5) bad.push("clipped " + i.value);
  });
  const doc = document.documentElement.scrollWidth - innerWidth;
  return `doc overflow ${doc}px, items outside card: ${bad.length}` + (bad.length ? " [" + [...new Set(bad)].slice(0,6).join(", ") + "]" : "");
})()

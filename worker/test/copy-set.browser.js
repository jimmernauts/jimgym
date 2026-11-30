// Run with agent-browser eval (or paste into the console) on a workout page
// that has an exercise group with at least two sets. It resolves to "PASS" or
// a list of failures. It changes the form but does not save it.
(async () => {
  const wait = () => new Promise((r) => setTimeout(r, 300));
  const group = [...document.querySelectorAll("[data-exercise-group]")]
    .find((g) => g.querySelectorAll(".exercise-set").length > 1 && g.querySelector("[aria-label^=Weight]"));
  if (!group) return "SKIP: no group with two weighted sets";
  const rows = () => [...group.querySelectorAll(".exercise-set")];
  const val = (row, label) => row.querySelector(`[aria-label^="${label}"]`).value;
  const tap = async (row, label) => { row.querySelector(`[aria-label="${label}"]`).click(); await wait(); };
  const fail = [];
  const check = (ok, text) => { if (!ok) fail.push(text); };

  const second = rows()[1];
  second.querySelector("[aria-label^=Weight]").value = "50";
  await tap(second, "Increase reps");
  const reps = val(second, "Reps");
  const before = rows().length;
  await tap(second, "Copy set");
  check(rows().length === before + 1, "copy did not add a row");
  const copy = rows()[2];
  check(val(copy, "Weight") === "50", `copy weight ${val(copy, "Weight")}, expected 50 (typed value)`);
  check(val(copy, "Reps") === reps, `copy reps ${val(copy, "Reps")}, expected ${reps} (stepper value)`);

  await tap(copy, "Increase weight");
  check(val(rows()[2], "Weight") === "50.5", "➕ on the copy did not change the copy");
  check(val(rows()[1], "Weight") === "50", "➕ on the copy changed the original row");

  await tap(rows()[2], "Copy set");
  check(rows().length === before + 2, "copy of a copy did not add a row");
  check(val(rows()[3], "Weight") === "50.5", "copy of a copy has the wrong weight");

  const names = rows().map((r) => r.querySelector("[aria-label^=Weight]").name);
  check(new Set(names).size === names.length, "two rows have the same field name: " + names.join(", "));

  await tap(rows()[3], "Delete set");
  check(rows().length === before + 1, "❌ on the copy did not delete one row");
  check(val(rows()[2], "Weight") === "50.5" && val(rows()[1], "Weight") === "50", "❌ on the copy deleted the wrong row");
  return fail.length ? "FAIL: " + fail.join("; ") : "PASS";
})()

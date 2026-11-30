let JimGymApp = {};

// Moving the actual form controls also changes their submission order.
document.addEventListener("click", (event) => {
  const button = event.target.closest("button[data-move]");
  if (!button) return;
  const group = button.closest("[data-exercise-group]");
  if (button.dataset.move === "up") {
    const previous = group.previousElementSibling;
    if (previous?.hasAttribute("data-exercise-group")) previous.before(group);
  } else {
    const next = group.nextElementSibling;
    if (next?.hasAttribute("data-exercise-group")) next.after(group);
  }
  button.focus({ preventScroll: true });
});

let find_exercise_row = (name, index) => {
  console.log(
    "finding row",
    "exercise_" + name.replaceAll(" ", "_") + "_" + index
  );
  return document.getElementById(
    "exercise_" + name.replaceAll(" ", "_") + "_" + index
  );
};

document.addEventListener("fx:config", (evt) => {
  // if the fx:action target URL is an id of an element, override the fetch function to return the innerHTML of that element.
  // expects there to be an 'index' of -99 in the template which gets replaced with the next available index.
  template = document.getElementById(evt.detail.cfg.action);
  if (template) {
    JimGymApp.template_insertions = JimGymApp.template_insertions ?? 0;
    JimGymApp.template_insertions++;
    evt.detail.cfg.fetch = () => ({
      text: () =>
        template.innerHTML.replaceAll("-99", -100 - JimGymApp.template_insertions),
    });
  }
  // if the action is exactly "delete-my-parent", override the fetch function to return an empty string, deleting the target's parent element.
  if (evt.detail.cfg.action === "delete-parent") {
    evt.detail.cfg.target = evt.detail.cfg.target.parentElement;
    evt.detail.cfg.fetch = () => ({ text: () => "" });
  }

  // if the action is "delete/{name}/{index}", override the fetch function to return an empty string, deleting the targetted exercise row.
  if (evt.detail.cfg.action.startsWith("delete/")) {
    let [name, index] = evt.detail.cfg.action.split("/").slice(1);
    let row = find_exercise_row(name, index);
    if (row) {
      evt.detail.cfg.target = row;
      evt.detail.cfg.fetch = () => ({ text: () => "" });
    } else {
      evt.detail.cfg.abort();
    }
  }

  // if the action is "increment-reps/{name}/{index}" or "decrement-reps/{name}/{index}",
  // override the fetch function to instead manipulate the DOM and modify the value of the associated input element.
  if (evt.detail.cfg.action.startsWith("increment-reps/")) {
    let [name, index] = evt.detail.cfg.action.split("/").slice(1);
    let row = find_exercise_row(name, index);
    let input = row.querySelector(`input[name="${name}|reps|${index}"]`);
    evt.detail.cfg.fetch = () => ({
      text: () => {
        input.value = parseInt(input.value) + 1;
        evt.detail.cfg.abort();
      },
    });
  }
  if (evt.detail.cfg.action.startsWith("decrement-reps/")) {
    let [name, index] = evt.detail.cfg.action.split("/").slice(1);
    let row = find_exercise_row(name, index);
    let input = row.querySelector(`input[name="${name}|reps|${index}"]`);
    evt.detail.cfg.fetch = () => ({
      text: () => {
        input.value = parseInt(input.value) - 1;
        evt.detail.cfg.abort();
      },
    });
  }

  // if the action is "increment-weight/{name}/{index}" or "decrement-weight/{name}/{index}",
  // override the fetch function to instead manipulate the DOM and modify the value of the associated input element.
  if (evt.detail.cfg.action.startsWith("increment-weight/")) {
    let [name, index] = evt.detail.cfg.action.split("/").slice(1);
    let row = find_exercise_row(name, index);
    let input = row.querySelector(`input[name="${name}|weight|${index}"]`);
    evt.detail.cfg.fetch = () => ({
      text: () => {
        input.value = parseFloat(input.value) + 0.5;
        evt.detail.cfg.abort();
      },
    });
  }
  if (evt.detail.cfg.action.startsWith("decrement-weight/")) {
    let [name, index] = evt.detail.cfg.action.split("/").slice(1);
    let row = find_exercise_row(name, index);
    let input = row.querySelector(`input[name="${name}|weight|${index}"]`);
    evt.detail.cfg.fetch = () => ({
      text: () => {
        input.value = parseFloat(input.value) - 0.5;
        evt.detail.cfg.abort();
      },
    });
  }

  // if the action is "clone/{name}/{index}", override the fetch function to instead manipulate the DOM and insert a new exercise row, while updating the index of the new row.
  if (evt.detail.cfg.action.startsWith("clone/")) {
    console.log("clone event", evt.detail.cfg);
    let [name, index] = evt.detail.cfg.action.split("/").slice(1);
    let row = find_exercise_row(name, index);
    console.log("finding row to clone", row);
    if (row) {
      evt.detail.cfg.target = row;
      evt.detail.cfg.fetch = () => ({
        text: () => {
          // Compute next index as max existing index for this exercise name
          const allNameInputs = document.querySelectorAll(
            `input[name^="${name}|name|"]`
          );
          let maxIndex = -1;
          allNameInputs.forEach((el) => {
            const parts = el.name.split("|");
            const maybeIdx = parseInt(parts[2]);
            if (!Number.isNaN(maybeIdx))
              maxIndex = Math.max(maxIndex, maybeIdx);
          });
          const new_index = maxIndex + 1;

          // Clone current row and update all inputs for this exercise name to new index.
          // cloneNode copies the value attributes from the server, not what is on
          // screen, so copy each current value into the clone's value attribute.
          const new_row = row.cloneNode(true);
          const live = row.querySelectorAll("input");
          new_row.querySelectorAll("input").forEach((input, i) => {
            input.setAttribute("value", live[i].value);
          });
          new_row
            .querySelectorAll(`input[name^="${name}|"][name$="|${index}"]`)
            .forEach((input) => {
              const parts = input.name.split("|");
              parts[2] = String(new_index);
              input.name = parts.join("|");
            });
          // Point the copy's buttons at the copy, not at the original row.
          new_row.querySelectorAll("[fx-action]").forEach((button) => {
            const action = button.getAttribute("fx-action");
            const suffix = `/${name}/${index}`;
            if (action.endsWith(suffix)) {
              button.setAttribute("fx-action", action.slice(0, -suffix.length) + `/${name}/${new_index}`);
            }
          });
          new_row.id =
            "exercise_" + name.replaceAll(" ", "_") + "_" + new_index;
          return new_row.outerHTML;
        },
      });
    } else {
      console.log("Could not find row to clone");
      evt.detail.cfg.abort();
    }
    console.log("after setting cfg", evt.detail.cfg);
  }
});

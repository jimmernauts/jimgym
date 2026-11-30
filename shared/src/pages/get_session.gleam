import common
import gleam/dict
import gleam/int
import gleam/list
import gleam/result
import gleam/string
import gleam/uri
import lustre/attribute.{attribute, class, href, id, name, type_}
import lustre/element.{type Element}
import lustre/element/html.{a, div, form, h1, section, text}
import rada/date
import workout_history

pub fn get_session(
  session: common.GymSession,
  action: String,
) -> List(Element(a)) {
  editor(session, action, [])
}

pub fn grouped_session(session: common.GymSession, action: String, order: List(String)) -> List(Element(a)) {
  let groups = order |> list.filter_map(fn(key) {
    use rows <- result.map(dict.get(session.exercises, key))
    let history = "/exercise?name=" <> uri.percent_encode(key)
      <> "&before=" <> date.to_iso_string(session.date)
    let move = fn(direction, label, icon) {
      html.button([type_("button"), attribute("data-move", direction), attribute.aria_label(label), attribute.title(label)], [text(icon)])
    }
    html.section([
      class("exercise-group"),
      attribute("data-exercise-group", ""),
    ], [
      div([class("exercise-group-header")], [
        html.h2([], [text(key)]),
        div([class("exercise-group-actions")], [
          a([href(history), attribute.target("_blank"), attribute.rel("noopener"), attribute.aria_label("History for " <> key <> " (new tab)"), attribute.title("History")], [text("📈")]),
          move("up", "Move up", "⬆️"), move("down", "Move down", "⬇️"),
        ]),
      ]),
      ..rows |> list.reverse |> list.index_map(fn(row, index) { view_exercise_input(row, index, False) })
    ])
  })
  editor(session, action, groups)
}

fn editor(session: common.GymSession, action: String, groups: List(Element(a))) -> List(Element(a)) {
  [
    h1(
      [
        class(
          "workout-title font-slab items-center text-4xl font-bold col-[main-start_/_main-end] row-start-[header] flex flex-row gap-2",
        ),
        attribute.style("min-width", "0"),
      ],
      [
        html.input([
          attribute.form("session-form"),
          class("text-4xl"),
          attribute.style("flex", "0 0 4rem"),
          attribute.style("width", "4rem"),
          id("session_emoji"),
          name("session_emoji"),
          type_("text"),
          attribute.value(session.emoji),
        ]),
        html.input([
          attribute.form("session-form"),
          class("text-4xl flex-1"),
          attribute.style("min-width", "0"),
          id("session_name"),
          name("session_name"),
          type_("text"),
          attribute.value(session.session_name),
        ]),
      ],
    ),
    form(
      [
        class(
          "workout-editor row-start-[content] overflow-y-scroll gap-1 gap-y-3 grid col-[main-start_/_main-end] grid-cols-12 grid-rows-auto w-full text-sm",
        ),
        id("session-form"),
        attribute.action(action),
      ],
      case groups {
        [] -> session.exercises
          |> dict.to_list
          |> list.flat_map(fn(group) { list.index_map(group.1, fn(row, index) { view_exercise_input(row, index, True) }) })
        _ -> groups
      },
    ),
    exercise_input_template(),
  ]
}

//---VIEW HELPERS--------------------------------------------------

// Rows inside a named group keep the name as a hidden field, because save and
// copy use it. Rows without a group heading show an editable name.
fn view_exercise_input(exercise: common.Exercise, index: Int, show_name: Bool) -> Element(a) {
  div(
    [
      class("exercise-set text-xl col-span-full subgrid-cols gap-1 items-baseline"),
      id(
        "exercise_"
        <> exercise.name |> string.replace(" ", "_")
        <> "_"
        <> index |> int.to_string,
      ),
    ],
    case exercise {
      common.SetsExercise(name, reps, weight) -> [
        rep_input(name, reps, index),
        name_input(name, index, show_name),
        case weight {
          -1.0 ->
            html.input([
              type_("hidden"),
              attribute.name(name <> "|weight|" <> int.to_string(index)),
              attribute.value("-1"),
            ])
          _ -> weight_input(name, weight, index)
        },
        exercise_row_buttons(exercise, index),
      ]
      common.TimedExercise(name, duration) -> [
        div([class("exercise-duration col-span-3 flex justify-center gap-1")], [
          html.input([
            attribute.aria_label("Minutes"),
            class("text-right"),
            type_("number"),
            attribute.name(
              exercise.name <> "|duration|" <> index |> int.to_string,
            ),
            attribute.value(duration |> int.to_string),
          ]),
          html.span([class("exercise-duration-unit")], [text("m")]),
        ]),
        name_input(name, index, show_name),
        exercise_row_buttons(exercise, index),
      ]
    },
  )
}

fn rep_input(name: String, reps: Int, index: Int) {
  div([class("exercise-reps col-span-2 flex items-start justify-between gap-1")], [
    html.input([
      attribute.aria_label("Reps"),
      class("w-[2ch] text-right"),
      type_("number"),
      attribute.step("1"),
      attribute.value(reps |> int.to_string),
      attribute.name(name <> "|reps|" <> index |> int.to_string),
    ]),
    div([class("flex flex-col text-sm gap-1")], [
      html.button(
        [
          type_("button"),
          attribute(
            "fx-action",
            "increment-reps/" <> name <> "/" <> index |> int.to_string,
          ),
          attribute("fx-swap", "none"),
          attribute.aria_label("Increase reps"),
        ],
        [text("➕")],
      ),
      html.button(
        [
          type_("button"),
          attribute(
            "fx-action",
            "decrement-reps/" <> name <> "/" <> index |> int.to_string,
          ),
          attribute("fx-swap", "none"),
          attribute.aria_label("Decrease reps"),
        ],
        [text("➖")],
      ),
    ]),
  ])
}

fn weight_input(name: String, weight: Float, index: Int) {
  div([class("exercise-weight col-span-3 flex justify-between gap-1")], [
    div([class("items-baseline flex text-sm")], [
      html.input([
        attribute.aria_label("Weight in kilograms"),
        class("w-[3.5ch] text-right text-xl"),
        type_("number"),
        attribute.step("0.5"),
        attribute.value(weight |> common.float_to_intstring),
        attribute.name(name <> "|weight|" <> index |> int.to_string),
      ]),
      case weight {
        0.0 -> element.none()
        _ -> html.text("kg")
      },
    ]),
    div([class("flex flex-col text-sm gap-1")], [
      html.button(
        [
          type_("button"),
          attribute(
            "fx-action",
            "increment-weight/" <> name <> "/" <> index |> int.to_string,
          ),
          attribute("fx-swap", "none"),
          attribute.aria_label("Increase weight"),
        ],
        [text("➕")],
      ),
      html.button(
        [
          type_("button"),
          attribute(
            "fx-action",
            "decrement-weight/" <> name <> "/" <> index |> int.to_string,
          ),
          attribute("fx-swap", "none"),
          attribute.aria_label("Decrease weight"),
        ],
        [text("➖")],
      ),
    ]),
  ])
}

fn name_input(name: String, index: Int, show: Bool) {
  let field = attribute.name(name <> "|name|" <> index |> int.to_string)
  case show {
    True -> html.input([
      class("exercise-name col-start-4 col-span-5 text-left field-sizing-content"),
      attribute.aria_label("Exercise name"),
      type_("text"),
      attribute.value(name),
      field,
    ])
    False -> html.input([type_("hidden"), attribute.value(name), field])
  }
}

fn exercise_row_buttons(exercise: common.Exercise, index: Int) {
  div([class("exercise-set-actions col-start-12 flex flex-col self-end text-sm gap-1")], [
    html.button(
      [
        type_("button"),
        attribute(
          "fx-action",
          "delete/" <> exercise.name <> "/" <> index |> int.to_string,
        ),
        attribute("fx-swap", "outerHTML"),
        attribute.aria_label("Delete set"),
        attribute.title("Delete set"),
      ],
      [text("❌")],
    ),
    html.button(
      [
        type_("button"),
        attribute(
          "fx-action",
          "clone/" <> exercise.name <> "/" <> index |> int.to_string,
        ),
        attribute("fx-swap", "afterend"),
        attribute.aria_label("Copy set"),
        attribute.title("Copy set"),
      ],
      [text("📚")],
    ),
  ])
}

//this is the default template we get when we insert a new exercise. 
//it uses an index of 99 which gets replaced by the fixi extension when it is swapped in.
fn exercise_input_template() -> Element(a) {
  element.fragment([
    html.template([id("/new-sets-exercise-input")], [
      view_exercise_input(common.SetsExercise("New Exercise", 0, 0.0), -99, True),
    ]),
    html.template([id("/new-timed-exercise-input")], [
      view_exercise_input(common.TimedExercise("New Exercise", 0), -99, True),
    ]),
  ])
}

pub fn get_session_mini(session: common.GymSession) -> List(Element(a)) {
  [
    section(
      [
        class(
          "row-start-8 row-span-1 col-span-7 subgrid-cols gap-1 overflow-y-scroll",
        ),
        id("mini_details"),
      ],
      [
        workout_history.view(session.exercises),
        a(
          [
            href(
              "/"
              <> int.to_string(session.date |> date.year)
              <> "/"
              <> int.to_string(session.date |> date.month_number)
              <> "/"
              <> int.to_string(session.date |> date.day),
            ),
            class("row-span-full col-7 flex-col justify-center items-center"),
          ],
          [text("🔎")],
        ),
      ],
    ),
  ]
}

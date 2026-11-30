import common
import gleam/int
import gleam/list
import gleam/result
import gleam/string_tree
import gleam/uri
import lustre/attribute.{
  attribute, charset, class, content, href, id, name, rel, style, styles, type_,
}
import lustre/element.{type Element}
import lustre/element/html.{
  a, button, div, h1, nav, section, text,
}
import rada/date

pub fn view(
  body: List(Element(a)),
  nav_elements: List(Element(a)),
) -> string_tree.StringTree {
  html.html([], [
    html.head([], [
      html.meta([
        charset("UTF-8"),
        name("viewport"),
        content("width=device-width, initial-scale=1.0"),
      ]),
      html.title([], "Jim's Gym Tracker"),
      html.link([rel("icon"), href("/favicon.svg"), type_("image/svg+xml")]),
      html.link([rel("stylesheet"), href("/jimgym.css")]),
      html.link([rel("stylesheet"), href("/workout.css")]),
    ]),
    html.body([], [
      html.main(
        [
          class(
            "h-dvh grid p-2 gap-2
    2xl:grid-cols-[[start]_1fr_[full-start]_3fr_[main-start]_90%_[main-end]_3fr_[full-end]_1fr_[end]]
    xl:grid-cols-[[start]_1fr_[full-start]_3fr_[main-start]_95%_[main-end]_3fr_[full-end]_1fr_[end]]
    lg:grid-cols-[[start]_1fr_[full-start]_3fr_[main-start]_95%_[main-end]_3fr_[full-end]_1fr_[end]]
    md:grid-cols-[[start_full-start]_1fr_[main-start]_95%_[main-end]_1fr_[full-end_end]]
    grid-cols-[[start_full-start_main-start]_100%_[main-end_full-end_end]]
    grid-rows-[[header]_8%_[content]_82%_[footer]_8%]
    font-hand",
          ),
        ],
        body |> common.list_append_one(view_nav(nav_elements)),
      ),
      html.script([attribute.src("/fixi.js")], ""),
      html.script([attribute.src("/ext-fixi.js")], ""),
    ]),
  ])
  |> element.to_document_string_tree
}

pub fn home(
  model: List(common.GymSession),
  session_templates: List(common.SessionTemplate),
) -> List(Element(a)) {
  let sessions = model
  [
    h1(
      [
        class(
          "text-5xl flex items-center font-bold col-[main-start_/_main-end] row-start-[header]",
        ),
      ],
      [text("💪🤸‍♂️🏋️")],
    ),
    section(
      [
        class(
          "mt-2 font-slab flex flex-col gap-4  col-[main-start_/_main-end] row-start-[content]",
        ),
      ],
      [
        case list.find(sessions, fn(session) { session.date == date.today() }) {
          Error(_) ->
            button(
              [
                class(
                  "bg-uchu-light-gray border-2 border-uchu-yin rounded-md overflow-hidden col-span-6 p-3 cursor-pointer flex gap-2 justify-start items-center",
                ),
                attribute.attribute("popovertarget", "session-template-picker"),
              ],
              [
                h1([class("font-bold text-3xl")], [text("🟢 ")]),
                h1([class("font-bold text-3xl")], [text("Start new session")]),
              ],
            )
          Ok(_) ->
            a(
              [
                class(
                  "font-slab font-bold flex justify-start p-3 text-3xl text-uchu-yin fill-diagonal-uchu-light-gray border-uchu-yin border-2 rounded-md col-span-6 gap-2 items-center",
                ),
                attribute.href(
                  "/"
                  <> date.today() |> date.year |> int.to_string
                  <> "/"
                  <> date.today() |> date.month_number |> int.to_string
                  <> "/"
                  <> date.today() |> date.day |> int.to_string,
                ),
              ],
              [
                h1([class("font-bold text-3xl")], [text("⌛ ")]),
                h1([class("font-bold text-3xl")], [text("Session in progress")]),
              ],
            )
        },
        a(
          [
            class(
              "bg-uchu-light-gray border-2 border-uchu-yin rounded-md overflow-hidden col-span-6 p-3 cursor-pointer flex gap-2 justify-start items-center",
            ),
            attribute.href(
              "/"
              <> date.today() |> date.year |> int.to_string
              <> "/"
              <> date.today() |> date.month_number |> int.to_string,
            ),
          ],
          [
            h1([class("font-bold text-3xl")], [text("🕵️ ")]),
            h1([class("font-bold text-3xl")], [text("Review")]),
          ],
        ),
        a(
          [
            class(
              "bg-uchu-light-gray border-2 border-uchu-yin rounded-md overflow-hidden col-span-6 p-3 cursor-pointer flex gap-2 justify-start items-center",
            ),
            attribute.href("/setup"),
          ],
          [
            h1([class("font-bold text-3xl")], [text("⚙️ ")]),
            h1([class("font-bold text-3xl")], [text("Setup sessions")]),
          ],
        ),
      ],
    ),
    section(
      [
        class(
          "font-slab bg-white p-2 w-full overflow-y-auto",
        ),
        // Fit between the header and the bottom bar so the whole list can scroll.
        style("inset", "4.75rem 0 4rem"),
        style("height", "auto"),
        style("max-height", "calc(100dvh - 8.75rem)"),
        style("margin", "0"),
        attribute("popover", ""),
        id("session-template-picker"),
      ],
      [
        div(
          [class("flex flex-col gap-4")],
          session_templates |> list.map(view_session_template_card),
        ),
      ],
    ),
  ]
}

//--VIEW HELPERS------------------------------------------------------------------

pub fn save_session_button() -> Element(a) {
  html.button(
    [
      attribute.form("session-form"),
      attribute.formmethod("post"),
      class("self-center"),
      attribute.aria_label("Save workout"),
      attribute.title("Save workout"),
    ],
    [text("💾")],
  )
}

pub fn add_input_button() -> Element(a) {
  element.fragment([
    html.button(
      [
        class("self-center"),
        attribute.popovertarget("add-input-picker"),
        style("anchor-name", "--add-input-picker"),
        attribute.aria_label("Add exercise"),
        attribute.title("Add exercise"),
      ],
      [text("➕")],
    ),
    html.aside(
      [
        id("add-input-picker"),
        attribute.popover("auto"),
        class("rounded border border-uchu-yin bg-white p-2 absolute"),
        styles([
          #("inset", "auto"),
          #("position-anchor", "--add-input-picker"),
          #("position-area", "top"),
        ]),
      ],
      [
        html.button(
          [
            attribute("fx-action", "/new-sets-exercise-input"),
            attribute("fx-target", "#session-form"),
            attribute("fx-swap", "beforeend"),
          ],
          [text("Reps and weight")],
        ),
        html.button(
          [
            attribute("fx-action", "/new-timed-exercise-input"),
            attribute("fx-target", "#session-form"),
            attribute("fx-swap", "beforeend"),
          ],
          [text("Timed exercise")],
        ),
      ],
    ),
  ])
}

pub fn view_fragment(fragment: List(Element(a))) -> string_tree.StringTree {
  case list.length(fragment) {
    0 -> element.none()
    1 -> fragment |> list.first |> result.unwrap(element.none())
    _ -> element.fragment(fragment)
  }
  |> element.to_string_tree
}

fn view_nav(children: List(Element(a))) -> Element(a) {
  nav(
    [
      class(
        "col-[main-start_/_main-end] row-start-[footer] text-2xl p-4 border-t border-uchu-yin gap-6 flex justify-around flex-row",
      ),
    ],
    [
      a(
        [attribute.href("/"), attribute.aria_label("Home"), class("self-center")],
        [text("🏡")],
      ),
      ..children
    ],
  )
}

// Each family goes straight to the next step; its activities are chosen there.
fn view_session_template_card(template: common.SessionTemplate) -> Element(a) {
  a(
    [
      class(
        "block pt-2 pb-1 px-2 bg-uchu-light-gray border-2 border-uchu-yin rounded-md font-slab font-bold text-3xl",
      ),
      attribute.href("/new?template=" <> uri.percent_encode(template.name)),
    ],
    [text(template.emoji <> " " <> template.name)],
  )
}

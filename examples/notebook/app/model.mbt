///|
/// Kestrel Travel Notebook ("From Naples to the Alps") data model, seed notes,
/// filtering logic, and JSON state serialization for pure-MoonBit state preservation.

///|
#derive(Eq, ToJson, @json.FromJson)
pub struct TravelDoc {
  id : String
  title : String
  space : String
  tags : Array[String]
  pinned : Bool
  archived : Bool
  lead : String
  body : String
  next_stop : String
}

///|
#derive(Eq, ToJson, @json.FromJson)
pub struct TravelTask {
  id : String
  document_id : String
  title : String
  due : String
  done : Bool
}

///|
#derive(Eq, ToJson, @json.FromJson)
pub struct NotebookModel {
  documents : Array[TravelDoc]
  tasks : Array[TravelTask]
  document_id : String
  section : String
  filter : String
  query : String
  show_sidebar : Bool
  show_completed : Bool
  text_size : Double
  adding_task : Bool
  task_draft : String
  composing_note : Bool
  note_title_draft : String
  note_body_draft : String
  status_toast : String
}

///|
pub(all) enum NotebookMsg {
  ToggleSidebar
  SetSection(String)
  SetFilter(String)
  SetQuery(String)
  SelectDoc(String)
  SetTaskDone(String, Bool)
  ArchiveDoc(String)
  ToggleAddTaskPopover
  DismissAddTaskPopover
  EditTaskDraft(String)
  SubmitNewTask
  ToggleQuickNotePopover
  DismissQuickNotePopover
  EditNoteTitle(String)
  EditNoteBody(String)
  SubmitQuickNote
  QueueMenuAction(String)
  SetTextSize(String)
  CopySelectedNote
  ClipboardCopied(String)
  ReaderMenuAction(String)
}

///|
fn make_note(
  id : String,
  title : String,
  space : String,
  tags : Array[String],
  lead : String,
  body : String,
  next_stop~ : String = "",
  pinned~ : Bool = false,
  archived~ : Bool = false,
) -> TravelDoc {
  { id, title, space, tags, pinned, archived, lead, body, next_stop, }
}

///|
fn make_task(
  id : String,
  document_id : String,
  title : String,
  due~ : String = "",
  done~ : Bool = false,
) -> TravelTask {
  { id, document_id, title, due, done, }
}

///|
pub fn initial_notebook() -> NotebookModel {
  let documents : Array[TravelDoc] = [
    make_note(
      "naples",
      "Postcards from Naples",
      "Naples",
      ["#journal", "#food"],
      "I still have the paper bag from that first sfogliatella.",
      "I ate it standing outside the station and got crumbs all over my map. By the third morning the man at the bar knew I wanted my espresso there, not to go. I meant to write down his name. I drew the little blue cups instead.",
    ),
    make_note(
      "alpine-trip",
      "From Naples to the Alps",
      "Itineraries",
      ["#rail", "#hiking"],
      "Last time I went south for Naples. This summer I’m taking the slow way north.",
      "First, a few days by the water in Cinque Terre. Then Turin for the market at Porta Palazzo, and Courmayeur for a stretch of the Tour du Mont Blanc. I’m saving Milan for the journey east and Zermatt for the last few days. No plans for the final morning except a window seat.",
      next_stop="Cinque Terre — I’m looking for a room in Levanto so I can leave the bag behind. One day for the villages by train, one for a walk, and a spare afternoon for whichever beach I want to go back to.",
      pinned=true,
    ),
    make_note(
      "hut-reply",
      "A reply from the rifugio",
      "Inbox",
      ["#hut-nights"],
      "Ask which nights still have two bunks together.",
      "I pencilled the hut into the map, not the calendar. Once they write back I can decide how long to stay in Courmayeur.",
    ),
    make_note(
      "turin",
      "A market morning in Turin",
      "Turin",
      ["#markets", "#food"],
      "Leave the first morning for Porta Palazzo.",
      "I want to buy peaches for the train and find a café under the arcades. The Egyptian Museum can have the afternoon; I don’t want to carry a museum ticket around while I’m choosing tomatoes.",
    ),
    make_note(
      "milan",
      "Milan between trains",
      "Milan",
      ["#rail"],
      "Stay the night instead of calling Milan a connection.",
      "Leave the bag near Centrale, take a notebook to Brera, and walk until it’s time for dinner. I’ve left the next train unbooked so there’s room for a second coffee.",
    ),
    make_note(
      "coast",
      "Five villages, no rush",
      "Cinque Terre",
      ["#coast", "#rail"],
      "Base in Levanto and travel light.",
      "Start with a swim, check which paths are open, then pick a village for lunch. Bring the little notebook: I want to sketch the boats pulled up in Riomaggiore.",
    ),
    make_note(
      "tmb",
      "Tour du Mont Blanc",
      "Mont Blanc",
      ["#hiking", "#hut-nights"],
      "Walk a few stages from Courmayeur, not the whole loop this time.",
      "Choose the overnight stops before the daily distances. I’ve marked Val Ferret on the paper map and left a spare day in town if the weather turns.",
    ),
    make_note(
      "zermatt",
      "Three nights in Zermatt",
      "Zermatt",
      ["#hiking", "#rail"],
      "A room near the station, with space to dry two pairs of boots.",
      "I want at least one unhurried morning in the valley. If the sky is clear I’ll take the Gornergrat train; if it’s low cloud, there’s a bakery I’d like to find again.",
    ),
    make_note(
      "ferry",
      "The ferry ticket I kept",
      "Naples",
      ["#journal"],
      "The ink has almost faded off the ticket.",
      "I tucked it beside a drawing of the bay. Next time I’ll take the same early boat and sit on the other side.",
      archived=true,
    ),
  ]
  let tasks : Array[TravelTask] = [
    make_task(
      "postcards",
      "naples",
      "Post the cards from the old town",
      done=true,
    ),
    make_task("film", "naples", "Develop the roll from the bay", done=true),
    make_task(
      "notebook",
      "naples",
      "Paste the ferry ticket into my journal",
      due="Today",
    ),
    make_task("recipe", "naples", "Write down Rosa’s pasta recipe", done=true),
    make_task("levanto", "alpine-trip", "Book a room in Levanto"),
    make_task("turin-train", "alpine-trip", "Choose the train to Turin"),
    make_task("hut", "alpine-trip", "Reserve a bunk near Courmayeur"),
    make_task(
      "trail-map",
      "alpine-trip",
      "Pack the Tour du Mont Blanc map",
      due="Jun 12",
    ),
    make_task(
      "milan-night",
      "alpine-trip",
      "Find a small hotel in Milan",
      due="Jun 14",
    ),
    make_task(
      "zermatt-train",
      "alpine-trip",
      "Save the train times to Zermatt",
      due="Jun 16",
    ),
  ]
  {
    documents,
    tasks,
    document_id: "alpine-trip",
    section: "Tasks",
    filter: "All",
    query: "",
    show_sidebar: true,
    show_completed: true,
    text_size: 15.0,
    adding_task: false,
    task_draft: "",
    composing_note: false,
    note_title_draft: "",
    note_body_draft: "",
    status_toast: "",
  }
}

///|
fn contains_ci(haystack : String, needle : String) -> Bool {
  if needle.is_empty() {
    return true
  }
  haystack.to_lower().contains(needle.to_lower())
}

///|
fn doc_has_tag(doc : TravelDoc, tag : String) -> Bool {
  for t in doc.tags {
    if t == tag {
      return true
    }
  }
  false
}

///|
fn doc_has_any_task(tasks : Array[TravelTask], doc_id : String) -> Bool {
  for t in tasks {
    if t.document_id == doc_id {
      return true
    }
  }
  false
}

///|
fn belongs_to(
  section : String,
  doc : TravelDoc,
  tasks : Array[TravelTask],
) -> Bool {
  if section == "Archive" {
    return doc.archived
  }
  if doc.archived {
    return false
  }
  match section {
    "All Notes" => true
    "Tasks" => doc_has_any_task(tasks, doc.id)
    "Pinned" => doc.pinned
    _ => doc.space == section || doc_has_tag(doc, section)
  }
}

///|
fn find_document(docs : Array[TravelDoc], doc_id : String) -> TravelDoc? {
  for d in docs {
    if d.id == doc_id {
      return Some(d)
    }
  }
  None
}

///|
fn visible_tasks_for(m : NotebookModel, doc_id : String) -> Array[TravelTask] {
  let matches_title = match find_document(m.documents, doc_id) {
    Some(d) => contains_ci(d.title, m.query)
    None => false
  }
  let out : Array[TravelTask] = []
  for t in m.tasks {
    if t.document_id != doc_id {
      continue
    }
    let filter_ok = match m.filter {
      "All" => true
      "Today" => !t.done && t.due == "Today"
      "Upcoming" => !t.done && !t.due.is_empty() && t.due != "Today"
      _ => true
    }
    if !filter_ok {
      continue
    }
    if !m.show_completed && t.done {
      continue
    }
    if !m.query.is_empty() && !matches_title && !contains_ci(t.title, m.query) {
      continue
    }
    out.push(t)
  }
  out
}

///|
fn visible_documents(m : NotebookModel) -> Array[TravelDoc] {
  let out : Array[TravelDoc] = []
  for d in m.documents {
    if !belongs_to(m.section, d, m.tasks) {
      continue
    }
    let vt = visible_tasks_for(m, d.id)
    let doc_matches = m.query.is_empty() ||
      contains_ci(d.title, m.query) ||
      contains_ci(d.lead, m.query) ||
      contains_ci(d.body, m.query) ||
      contains_ci(d.space, m.query)
    if !vt.is_empty() ||
      (m.section != "Tasks" && m.filter == "All" && doc_matches) {
      out.push(d)
    }
  }
  out
}

///|
fn doc_completion(tasks : Array[TravelTask], doc_id : String) -> (Int32, Int32) {
  let mut done = 0
  let mut total = 0
  for t in tasks {
    if t.document_id == doc_id {
      total = total + 1
      if t.done {
        done = done + 1
      }
    }
  }
  (done, total)
}

///|
fn doc_tasks_all(
  tasks : Array[TravelTask],
  doc_id : String,
) -> Array[TravelTask] {
  let out : Array[TravelTask] = []
  for t in tasks {
    if t.document_id == doc_id {
      out.push(t)
    }
  }
  out
}

///|
fn section_badge_count(m : NotebookModel, name : String) -> Int32 {
  if name == "Inbox" || name == "Pinned" || name == "Archive" {
    return 0
  }
  if name == "Tasks" {
    let mut open_tasks = 0
    for t in m.tasks {
      if !t.done {
        match find_document(m.documents, t.document_id) {
          Some(d) => if !d.archived { open_tasks = open_tasks + 1 }
          None => ()
        }
      }
    }
    return open_tasks
  }
  let mut count = 0
  for d in m.documents {
    if belongs_to(name, d, m.tasks) {
      count = count + 1
    }
  }
  count
}

///|
fn sorted_unique_tags(docs : Array[TravelDoc]) -> Array[String] {
  let seen : Map[String, Bool] = Map([])
  let out : Array[String] = []
  for d in docs {
    for tag in d.tags {
      if !seen.contains(tag) {
        seen[tag] = true
        out.push(tag)
      }
    }
  }
  out.sort()
  out
}

///|
fn space_items() -> Array[(String, String, @UiNative.ColorToken)] {
  [
    ("Itineraries", "map", Green),
    ("Naples", "sun.max", Orange),
    ("Cinque Terre", "water.waves", Teal),
    ("Turin", "tram", Purple),
    ("Mont Blanc", "mountain.2", Teal),
    ("Milan", "building.columns", Pink),
    ("Zermatt", "snowflake", Blue),
  ]
}

///|
fn window_title_for(m : NotebookModel) -> String {
  match find_document(m.documents, m.document_id) {
    Some(doc) => "Kestrel Travel Notebook — \{doc.title}"
    None => "Kestrel Travel Notebook — \{m.section}"
  }
}

///|
fn format_note_for_clipboard(doc : TravelDoc) -> String {
  let buf = StringBuilder()
  buf.write_string(doc.title)
  if !doc.lead.is_empty() {
    buf.write_string("\n\n")
    buf.write_string(doc.lead)
  }
  if !doc.body.is_empty() {
    buf.write_string("\n\n")
    buf.write_string(doc.body)
  }
  if !doc.next_stop.is_empty() {
    buf.write_string("\n\nFirst stop: ")
    buf.write_string(doc.next_stop)
  }
  buf.to_string()
}

///|
pub fn NotebookModel::active_doc_count(self : NotebookModel) -> Int32 {
  let mut n = 0
  for d in self.documents {
    if !d.archived {
      n = n + 1
    }
  }
  n
}

///|
pub fn NotebookModel::open_task_count(self : NotebookModel) -> Int32 {
  let mut n = 0
  for t in self.tasks {
    if !t.done {
      match find_document(self.documents, t.document_id) {
        Some(d) => if !d.archived { n = n + 1 }
        None => ()
      }
    }
  }
  n
}

///|
pub fn NotebookModel::done_task_count(self : NotebookModel) -> Int32 {
  let mut n = 0
  for t in self.tasks {
    if t.done {
      n = n + 1
    }
  }
  n
}

///|
pub fn NotebookModel::archived_doc_count(self : NotebookModel) -> Int32 {
  let mut n = 0
  for d in self.documents {
    if d.archived {
      n = n + 1
    }
  }
  n
}

///|
pub fn NotebookModel::selected_doc(self : NotebookModel) -> TravelDoc? {
  find_document(self.documents, self.document_id)
}

///|
pub fn NotebookModel::summary_json(self : NotebookModel) -> String {
  let obj : Map[String, Json] = Map([])
  obj["docId"] = Json::string(self.document_id)
  obj["section"] = Json::string(self.section)
  obj["filter"] = Json::string(self.filter)
  obj["query"] = Json::string(self.query)
  obj["docs"] = Json::number(self.documents.length().to_double())
  obj["tasks"] = Json::number(self.tasks.length().to_double())
  obj["done"] = Json::number(self.done_task_count().to_double())
  obj["archived"] = Json::number(self.archived_doc_count().to_double())
  obj["textSize"] = Json::number(self.text_size)
  obj["showSidebar"] = Json::boolean(self.show_sidebar)
  Json::object(obj).stringify()
}

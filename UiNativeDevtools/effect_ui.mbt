///|
/// Effect UI component-instance snapshots & timeline time-travel helpers over
/// `MountedNativeRoot`, backing the DevTools `"effect-ui"` Trees kind.

///|
fn effect_ui_path_parts(path : String) -> Array[String] {
  path.split("/").map(fn(s) { s.to_owned() }).to_array()
}

///|
fn effect_ui_parent_path(path : String) -> String? {
  let parts = effect_ui_path_parts(path)
  if parts.length() <= 1 {
    return None
  }
  let mut parent = parts[0]
  for i in 1..<(parts.length() - 1) {
    parent = parent + "/" + parts[i]
  }
  Some(parent)
}

///|
fn effect_ui_depth(path : String) -> Int32 {
  let parts = effect_ui_path_parts(path)
  if parts.length() == 0 {
    0
  } else {
    parts.length() - 1
  }
}

///|
fn effect_ui_segment_name(path : String) -> String {
  let parts = effect_ui_path_parts(path)
  let seg = if parts.length() == 0 { path } else { parts[parts.length() - 1] }
  match seg.find("[") {
    Some(i) => seg[0:i].to_owned()
    None => seg
  }
}

///|
/// Snapshot every mounted Effect UI component instance reachable from `root`'s
/// log/models, with deterministic lexical path order and kernel-style `parent_id`.
pub fn[Node, Model, Msg] effect_ui_snapshots(
  root : @UiNativeReconciler.MountedNativeRoot[Node, Model, Msg],
) -> Array[@devtools.EffectUiNodeSnapshot] {
  let entries = root.runtime().log_entries()
  let models : Map[String, Json] = match root.export_state_json() {
    Object(obj) =>
      match obj.get("models") {
        Some(Object(m)) => m
        _ => Map([])
      }
    _ => Map([])
  }
  let seen : Map[String, Bool] = Map([])
  fn see(path : String) -> Unit {
    seen[path] = true
    match effect_ui_parent_path(path) {
      Some(parent) => see(parent)
      None => ()
    }
  }

  for entry in entries {
    see(entry.path)
  }
  for path, _ in models {
    see(path)
  }
  let paths : Array[String] = []
  for path, _ in seen {
    paths.push(path)
  }
  paths.sort_by(fn(a, b) { a.lexical_compare(b) })
  let ids : Map[String, Int32] = Map([])
  let mut next_id = 1
  for path in paths {
    ids[path] = next_id
    next_id += 1
  }
  let out : Array[@devtools.EffectUiNodeSnapshot] = []
  for path in paths {
    let mut seq = 0
    let mut commands = 0
    let mut last_msg = ""
    let mut last_any = ""
    let mut component = ""
    for entry in entries {
      if entry.path == path {
        seq += 1
        last_any = entry.detail
        if entry.kind == "cmd" {
          commands += 1
        }
        if entry.kind == "msg" {
          last_msg = entry.detail
          component = entry.detail
        }
      }
    }
    if component == "" {
      component = effect_ui_segment_name(path)
    }
    if last_msg == "" {
      last_msg = last_any
    }
    let parent_id = match effect_ui_parent_path(path) {
      Some(parent) =>
        match ids.get(parent) {
          Some(id) => id
          None => -1
        }
      None => -1
    }
    let model_json = match models.get(path) {
      Some(j) => j.stringify()
      None => ""
    }
    out.push({
      id: ids[path],
      parent_id,
      depth: effect_ui_depth(path),
      path,
      component,
      model_json,
      last_msg,
      seq,
      commands,
      subscriptions: 0,
    })
  }
  out
}

///|
/// Per-entry export-state recorder for the Effect UI inspector timeline.
pub struct EffectUiRecorder {
  priv records : Map[Int32, String]
  priv mut next_seq : Int32
  priv mut attached : Bool
}

///|
pub fn EffectUiRecorder::new() -> EffectUiRecorder {
  { records: Map([]), next_seq: 0, attached: false, }
}

///|
fn effect_ui_model_at(export_text : String, path : String) -> String {
  let parsed : Json = @json.parse(export_text) catch { _ => return "" }
  match parsed {
    Object(obj) =>
      match obj.get("models") {
        Some(Object(m)) =>
          match m.get(path) {
            Some(j) => j.stringify()
            None => ""
          }
        _ => ""
      }
    _ => ""
  }
}

///|
fn[Node, Model, Msg] attach_effect_ui_recorder(
  root : @UiNativeReconciler.MountedNativeRoot[Node, Model, Msg],
  recorder : EffectUiRecorder,
) -> Unit {
  recorder.next_seq = root.runtime().log_entries().length() + 1
  ignore(
    root
    .runtime()
    .add_lifecycle_listener(fn(_entry) {
      recorder.records[recorder.next_seq] = root.export_state_json().stringify()
      recorder.next_seq += 1
    }),
  )
}

///|
/// Attach the lifecycle recorder on first use (idempotent).
pub fn[Node, Model, Msg] ensure_effect_ui_recording(
  root : @UiNativeReconciler.MountedNativeRoot[Node, Model, Msg],
  recorder : EffectUiRecorder,
) -> Unit {
  if recorder.attached {
    return
  }
  recorder.attached = true
  attach_effect_ui_recorder(root, recorder)
}

///|
/// Recorded Effect UI timeline entries (`seq` is 1-based log order) with
/// per-entry instance model JSON where a snapshot was recorded.
pub fn[Node, Model, Msg] effect_ui_entries(
  root : @UiNativeReconciler.MountedNativeRoot[Node, Model, Msg],
  recorder : EffectUiRecorder,
) -> Array[@devtools.EffectUiEntrySnapshot] {
  ensure_effect_ui_recording(root, recorder)
  let log = root.runtime().log_entries()
  let out : Array[@devtools.EffectUiEntrySnapshot] = []
  for i in 0..<log.length() {
    let entry = log[i]
    let seq = i + 1
    let model_json = match recorder.records.get(seq) {
      Some(text) => effect_ui_model_at(text, entry.path)
      None => ""
    }
    out.push({
      seq,
      path: entry.path,
      kind: entry.kind,
      detail: entry.detail,
      model_json,
    })
  }
  out
}

///|
/// Time-travel: restore `root` to the export-state snapshot recorded for `seq`
/// and re-attach the recorder to the fresh remounted runtime.
pub fn[Node, Model, Msg] effect_ui_restore(
  root : @UiNativeReconciler.MountedNativeRoot[Node, Model, Msg],
  recorder : EffectUiRecorder,
  seq : Int32,
) -> Bool {
  match recorder.records.get(seq) {
    Some(text) => {
      let parsed : Result[Json, _] = Ok(@json.parse(text)) catch { e => Err(e) }
      match parsed {
        Ok(j) => {
          root.reload_state_json(j)
          recorder.records.clear()
          attach_effect_ui_recorder(root, recorder)
          true
        }
        Err(_) => false
      }
    }
    None => false
  }
}

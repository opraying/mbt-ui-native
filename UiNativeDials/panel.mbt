///|
/// Self-contained dials panel component. Hosts mount it as a bound child:
///
/// ```moonbit
/// let dials = @UiNativeDials.dials_panel().bind_child("dials", props=fn(_, p) {
///   @UiNativeDials.DialsProps::new(p.dials_source)
/// })
/// // UiComp::make(..., children=[dials.decl()], view=fn(h, m) { ... dials.place(h) ... })
/// ```

///|
/// Visual treatment. `System` follows the host design system (semantic tokens,
/// light/dark aware); `Overlay` is a fixed dark translucent card for panels
/// floating over canvas or GPU content.
#derive(Eq, Debug)
pub(all) enum DialsAppearance {
  System
  Overlay
}

///|
pub(all) struct DialsProps {
  source : DialsSource
  panel_ids : Array[String]
  title : String
  subtitle : String
  searchable : Bool
  width : Double
  max_height : Double
  appearance : DialsAppearance
}

///|
/// `panel_ids` limits and orders the panels shown (empty = all registered).
pub fn DialsProps::new(
  source : DialsSource,
  panel_ids~ : Array[String] = [],
  title~ : String = "Dials",
  subtitle~ : String = "",
  searchable~ : Bool = true,
  width~ : Double = 300.0,
  max_height~ : Double = 560.0,
  appearance~ : DialsAppearance = System,
) -> DialsProps {
  {
    source,
    panel_ids,
    title,
    subtitle,
    searchable,
    width,
    max_height,
    appearance,
  }
}

///|
/// In-progress text entry (numeric value, hex color, or text control).
#derive(Eq, Debug)
pub(all) struct DialsEdit {
  panel_id : String
  path : String
  text : String
}

///|
/// Active canvas drag: which control, which part (thumb, handle, stop, node)
/// and the values captured when the gesture started.
#derive(Eq, Debug)
pub(all) struct DialsDrag {
  panel_id : String
  path : String
  part : Int32
  origin : Array[Double]
}

///|
pub(all) struct DialsModel {
  revision : Int32
  query : String
  toggled : Array[String]
  editing : DialsEdit?
  notice : String
  drag : DialsDrag?
  /// Selected gradient stop per color control (`fold_key`).
  stops : Map[String, Int32]
}

///|
pub(all) enum DialsMsg {
  Refresh
  SetQuery(String)
  SetNum(String, String, Double)
  SetBool(String, String, Bool)
  SetStr(String, String, String)
  Trigger(String, String)
  ResetValue(String, String)
  ToggleFold(String)
  BeginEdit(String, String, String)
  EditText(String, String, String)
  CommitEdit
  CancelEdit
  EditKey(String)
  PanelMenu(String, String)
  Copied(String)
  /// Atomic multi-value write: panel, (path, number) pairs, commit?
  SetNums(String, Array[(String, Double)], Bool)
  /// String write with an explicit phase: panel, path, text, commit?
  SetText(String, String, String, Bool)
  DragStart(String, String, Int32, Array[Double])
  SetPlaying(String, String, Bool)
  SetTimeScale(Double)
  SelectStop(String, Int32)
  Noop
}

///|
fn fold_key(panel_id : String, path : String) -> String {
  panel_id + "\u{1}" + path
}

///|
fn is_open(m : DialsModel, key : String, default_open : Bool) -> Bool {
  let flipped = m.toggled.contains(key)
  if flipped {
    !default_open
  } else {
    default_open
  }
}

///|
fn visible_panels(p : DialsProps) -> Array[@dials.DialPanel] {
  let all = (p.source.panels)()
  if p.panel_ids.length() == 0 {
    return all
  }
  let out : Array[@dials.DialPanel] = []
  for id in p.panel_ids {
    for panel in all {
      if panel.id == id {
        out.push(panel)
      }
    }
  }
  out
}

///|
fn find_panel(p : DialsProps, panel_id : String) -> @dials.DialPanel? {
  for panel in (p.source.panels)() {
    if panel.id == panel_id {
      return Some(panel)
    }
  }
  None
}

///|
/// Text shown for a control's current value in the value cell / edit field.
pub fn dial_value_text(
  control : @dials.DialControlMeta,
  value : @dials.DialValue?,
) -> String {
  match (control.kind, value) {
    (Slider(step~, ..), Some(Num(n))) => @dials.format_dial_number(n, step)
    (_, Some(v)) => v.display()
    (_, None) => ""
  }
}

///|
/// Parse an edit buffer into a value for `control`.
pub fn parse_dial_input(
  control : @dials.DialControlMeta,
  text : String,
) -> Result[@dials.DialValue, String] {
  let t = text.trim().to_owned()
  match control.kind {
    Slider(..) =>
      Ok(Num(@string.parse_double(t))) catch {
        _ => Err("'\{t}' is not a number")
      }
    Toggle =>
      match t.to_lower() {
        "true" | "on" | "1" | "yes" => Ok(BoolVal(true))
        "false" | "off" | "0" | "no" => Ok(BoolVal(false))
        _ => Err("'\{t}' is not a boolean")
      }
    Color(..) =>
      if t.has_prefix("#") {
        Ok(StrVal(t))
      } else {
        Ok(StrVal("#" + t))
      }
    _ => Ok(StrVal(text))
  }
}

///|
fn send_cmd(
  m : DialsModel,
  p : DialsProps,
  cmd : @dials.DialCommand,
) -> DialsModel {
  match (p.source.send)(cmd) {
    Ok(_) => if m.notice == "" { m } else { { ..m, notice: "", } }
    Err(e) => { ..m, notice: e, }
  }
}

///|
fn set_cmd(
  panel_id : String,
  path : String,
  value : @dials.DialValue,
  phase : @dials.EditPhase,
) -> @dials.DialCommand {
  SetValue(panel_id~, path~, value~, phase~)
}

///|
fn commit_edit(m : DialsModel, p : DialsProps) -> DialsModel {
  guard m.editing is Some(e) else { return m }
  let cleared = { ..m, editing: None, }
  guard find_panel(p, e.panel_id) is Some(panel) else { return cleared }
  guard @dials.find_control(panel.controls, e.path) is Some(control) else {
    return cleared
  }
  match parse_dial_input(control, e.text) {
    Ok(v) => send_cmd(cleared, p, set_cmd(e.panel_id, e.path, v, Commit))
    Err(msg) => { ..m, notice: msg, }
  }
}

///|
fn step_edit(
  m : DialsModel,
  p : DialsProps,
  dir : Double,
  coarse : Bool,
) -> DialsModel {
  guard m.editing is Some(e) else { return m }
  guard find_panel(p, e.panel_id) is Some(panel) else { return m }
  guard @dials.find_control(panel.controls, e.path) is Some(control) else {
    return m
  }
  guard control.kind is Slider(step~, ..) else { return m }
  let fallback = match panel.value(e.path) {
    Some(Num(n)) => n
    _ => 0.0
  }
  let base = @string.parse_double(e.text.trim()) catch { _ => fallback }
  let delta = step * dir * (if coarse { 10.0 } else { 1.0 })
  let next = send_cmd(
    m,
    p,
    set_cmd(e.panel_id, e.path, Num(base + delta), Commit),
  )
  match find_panel(p, e.panel_id) {
    Some(fresh) =>
      {
        ..next,
        editing: Some({
          ..e,
          text: dial_value_text(control, fresh.value(e.path)),
        }),
      }
    None => next
  }
}

///|
fn[R] menu_action(
  ctx : @Ui.UpdateCtx[DialsProps, DialsModel, DialsMsg, R],
  m : DialsModel,
  p : DialsProps,
  panel_id : String,
  item : String,
) -> @Ui.UpdateStep[DialsModel, DialsMsg, R] {
  match item {
    "reset" => ctx.set(send_cmd(m, p, ResetPanel(panel_id~)))
    "undo" => ctx.set(send_cmd(m, p, Undo(panel_id~)))
    "redo" => ctx.set(send_cmd(m, p, Redo(panel_id~)))
    "copy-mbt" | "copy-json" =>
      match find_panel(p, panel_id) {
        Some(panel) => {
          let text = if item == "copy-mbt" {
            panel.to_mbt()
          } else {
            panel.values_json().stringify(indent=2)
          }
          let what = if item == "copy-mbt" { "MoonBit" } else { "JSON" }
          ctx
          .set({ ..m, notice: "Copied \{panel.name} as \{what}", })
          .run_one(@UiNative.copy_clipboard(text, on_done=fn(s) { Copied(s) }))
        }
        None => ctx.set(m)
      }
    "save-preset" => {
      let n = match find_panel(p, panel_id) {
        Some(panel) => panel.presets.length() + 1
        None => 1
      }
      ctx.set(send_cmd(m, p, SavePreset(panel_id~, name="Preset \{n}")))
    }
    _ =>
      if item.has_prefix("reset-folder:") {
        let path = item.clamped_view(start=13).to_owned()
        match find_panel(p, panel_id) {
          Some(panel) =>
            match @dials.find_control(panel.controls, path) {
              Some(folder) => {
                let mut next = m
                for c in @dials.flatten_controls(folder.children()) {
                  if c.holds_value() && panel.is_modified(c.path) {
                    next = send_cmd(next, p, ResetValue(panel_id~, path=c.path))
                  }
                }
                ctx.set(next)
              }
              None => ctx.set(m)
            }
          None => ctx.set(m)
        }
      } else if item.has_prefix("apply:") {
        let name = item.clamped_view(start=6).to_owned()
        ctx.set(send_cmd(m, p, ApplyPreset(panel_id~, name~)))
      } else if item.has_prefix("delete:") {
        let name = item.clamped_view(start=7).to_owned()
        ctx.set(send_cmd(m, p, DeletePreset(panel_id~, name~)))
      } else {
        ctx.set(m)
      }
  }
}

///|
/// The dials panel component (generic over the host environment `R`).
pub fn[R] dials_panel() -> @Ui.UiComp[DialsProps, DialsModel, DialsMsg, R] {
  let send_ref : Ref[(DialsMsg) -> Unit] = Ref(fn(_) { () })
  @Ui.UiComp::make(
    "DialsPanel",
    init=fn(ctx) {
      ctx.set({
        revision: 0,
        query: "",
        toggled: [],
        editing: None,
        notice: "",
        drag: None,
        stops: Map([]),
      })
    },
    update=fn(ctx, msg) {
      let m = ctx.model()
      let p = ctx.props()
      match msg {
        Refresh => ctx.set({ ..m, revision: m.revision + 1, })
        SetQuery(query) => ctx.set({ ..m, query, })
        SetNum(pid, path, v) =>
          ctx.set(send_cmd(m, p, set_cmd(pid, path, Num(v), Update)))
        SetBool(pid, path, b) =>
          ctx.set(send_cmd(m, p, set_cmd(pid, path, BoolVal(b), Commit)))
        SetStr(pid, path, s) =>
          ctx.set(send_cmd(m, p, set_cmd(pid, path, StrVal(s), Commit)))
        Trigger(pid, path) =>
          ctx.set(send_cmd(m, p, TriggerAction(panel_id=pid, path~)))
        ResetValue(pid, path) =>
          ctx.set(send_cmd(m, p, ResetValue(panel_id=pid, path~)))
        ToggleFold(key) => {
          let toggled = if m.toggled.contains(key) {
            m.toggled.filter(fn(k) { k != key })
          } else {
            [..m.toggled, key]
          }
          ctx.set({ ..m, toggled, })
        }
        BeginEdit(pid, path, text) =>
          ctx.set({ ..m, editing: Some({ panel_id: pid, path, text, }), })
        EditText(pid, path, text) =>
          ctx.set({ ..m, editing: Some({ panel_id: pid, path, text, }), })
        CommitEdit => ctx.set(commit_edit(m, p))
        CancelEdit => ctx.set({ ..m, editing: None, })
        EditKey(key) =>
          match key {
            "Escape" => ctx.set({ ..m, editing: None, })
            "Enter" => ctx.set(commit_edit(m, p))
            "ArrowUp" => ctx.set(step_edit(m, p, 1.0, false))
            "ArrowDown" => ctx.set(step_edit(m, p, -1.0, false))
            "PageUp" | "Shift+ArrowUp" => ctx.set(step_edit(m, p, 1.0, true))
            "PageDown" | "Shift+ArrowDown" =>
              ctx.set(step_edit(m, p, -1.0, true))
            _ => ctx.set(m)
          }
        PanelMenu(pid, item) => menu_action(ctx, m, p, pid, item)
        Copied(_) => ctx.set(m)
        SetNums(pid, pairs, commit) => {
          let next = send_cmd(
            m,
            p,
            SetValues(
              panel_id=pid,
              values=pairs.map(fn(kv) { (kv.0, @dials.DialValue::Num(kv.1)) }),
              phase=if commit { Commit } else { Update },
            ),
          )
          ctx.set(if commit { { ..next, drag: None, } } else { next })
        }
        SetText(pid, path, s, commit) => {
          let next = send_cmd(
            m,
            p,
            set_cmd(pid, path, StrVal(s), if commit { Commit } else { Update }),
          )
          ctx.set(if commit { { ..next, drag: None, } } else { next })
        }
        DragStart(pid, path, part, origin) =>
          ctx.set({ ..m, drag: Some({ panel_id: pid, path, part, origin, }), })
        SetPlaying(pid, path, on) =>
          ctx.set(send_cmd(m, p, SetPlaying(panel_id=pid, path~, playing=on)))
        SetTimeScale(scale) => ctx.set(send_cmd(m, p, SetTimeScale(scale~)))
        SelectStop(key, index) => {
          let stops = m.stops.copy()
          stops.set(key, index)
          ctx.set({ ..m, stops, })
        }
        Noop => ctx.set(m)
      }
    },
    subscriptions=fn(_m, p) {
      [
        @Ui.SubItem::make_sync("dials-watch:" + p.source.id, fn(dispatch) {
          send_ref.val = dispatch
          (p.source.watch)(fn() { dispatch(Refresh) })
        }),
      ]
    },
    props_eq=fn(a, b) {
      a.source.id == b.source.id &&
      a.panel_ids == b.panel_ids &&
      a.title == b.title &&
      a.subtitle == b.subtitle &&
      a.searchable == b.searchable &&
      a.width == b.width &&
      a.max_height == b.max_height
    },
    view=fn(ctx, m) {
      dials_view(ctx.props(), m, dispatch=fn(msg) { (send_ref.val)(msg) })
    },
  )
}

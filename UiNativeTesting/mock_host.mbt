///|
priv struct MockNode {
  id : Int32
  kind : @UiNative.NativeKind
  mut parent : Int32?
  children : Array[Int32]
  props : Map[String, @UiNativeReconciler.NativeProp]
  mut listener : ((@UiNativeReconciler.NativeEvent) -> Unit)?
  mut destroyed : Bool
  mut frame : @Layout.Rect?
  mut scroll_content_size : (Double, Double)?
  mut popover_size : (Double, Double)?
}

///|
/// Headless in-memory native widget host implementing `HostOps[Int32]` for deterministic testing.
pub struct MockNativeHost {
  priv root_node_id : Int32
  priv mut next_id : Int32
  priv nodes : Map[Int32, MockNode]
  priv mut title : String
  priv mut clipboard : String
  priv mut focused : Int32?
  priv mut created : Int32
  priv mut destroyed : Int32
  priv mut inserts : Int32
  priv mut prop_writes : Int32
  priv mut commits : Int32
  priv echo_controlled : Bool
  priv mut viewport_w : Double
  priv mut viewport_h : Double
  priv mut scale : Double
  priv titlebar_safe_left : Double
}

///|
/// Create a fresh `MockNativeHost` with root node id `0` and `engine_layout = true` by default.
/// Pass `echo_controlled=true` to simulate OS widgets that synchronously echo controlled events during `set_prop`.
pub fn MockNativeHost::new(
  echo_controlled~ : Bool = false,
  viewport_w~ : Double = 1280.0,
  viewport_h~ : Double = 820.0,
  scale~ : Double = 1.0,
  titlebar_safe_left~ : Double = 0.0,
) -> MockNativeHost {
  let nodes : Map[Int32, MockNode] = Map([])
  nodes[0] = {
    id: 0,
    kind: @UiNative.NativeKind::Root,
    parent: None,
    children: [],
    props: Map([]),
    listener: None,
    destroyed: false,
    frame: Some(@Layout.Rect::new(x=0.0, y=0.0, w=viewport_w, h=viewport_h)),
    scroll_content_size: None,
    popover_size: None,
  }
  {
    root_node_id: 0,
    next_id: 1,
    nodes,
    title: "",
    clipboard: "",
    focused: None,
    created: 0,
    destroyed: 0,
    inserts: 0,
    prop_writes: 0,
    commits: 0,
    echo_controlled,
    viewport_w,
    viewport_h,
    scale,
    titlebar_safe_left,
  }
}

///|
/// Return the root container node ID (`0`).
pub fn MockNativeHost::root_id(self : MockNativeHost) -> Int32 {
  self.root_node_id
}

///|
fn MockNativeHost::unlink(self : MockNativeHost, node_id : Int32) -> Unit {
  match self.nodes.get(node_id) {
    Some(n) =>
      match n.parent {
        Some(pid) => {
          match self.nodes.get(pid) {
            Some(parent_node) => {
              let mut found : Int32 = -1
              for i in 0..<parent_node.children.length() {
                if parent_node.children[i] == node_id {
                  found = i
                  break
                }
              }
              if found >= 0 {
                ignore(parent_node.children.remove(found))
              }
            }
            None => ()
          }
          n.parent = None
        }
        None => ()
      }
    None => ()
  }
}

///|
fn MockNativeHost::measure_mock_leaf(
  self : MockNativeHost,
  node_id : Int32,
  avail_w : Double?,
  _avail_h : Double?,
) -> (Double, Double) {
  match self.nodes.get(node_id) {
    None => (0.0, 0.0)
    Some(n) => {
      let font_size = match n.props.get("font_size") {
        Some(FontSize(sz)) if sz > 0.0 => sz
        _ =>
          match n.props.get("text_role") {
            Some(TextRole(r)) => r.default_font_size()
            _ => 13.0
          }
      }
      let pad = match n.props.get("padding") {
        Some(Padding(p)) => p
        _ => @UiNative.Insets::zero()
      }
      let char_w = font_size * 0.6
      let line_h = (font_size * 1.4).ceil()
      match n.kind {
        Label => {
          let text = match n.props.get("text") {
            Some(Text(s)) => s
            _ => ""
          }
          let w = text.length().to_double() * char_w + pad.left + pad.right
          let h = line_h + pad.top + pad.bottom
          (w, h)
        }
        Paragraph => {
          let text = match n.props.get("text") {
            Some(Text(s)) => s
            _ => ""
          }
          let natural_w = text.length().to_double() * char_w
          let content_avail : Double? = match avail_w {
            Some(aw) => {
              let inner = aw - pad.left - pad.right
              if inner > 0.0 {
                Some(inner)
              } else {
                None
              }
            }
            None => None
          }
          let (w, h) = match content_avail {
            Some(cw) if natural_w > cw => {
              let lines = (natural_w / cw).ceil().max(1.0)
              (cw, lines * line_h)
            }
            _ => (natural_w, line_h)
          }
          (w + pad.left + pad.right, h + pad.top + pad.bottom)
        }
        Button | MenuButton => {
          let title = match n.props.get("title") {
            Some(Title(s)) => s
            _ => ""
          }
          let w = (title.length().to_double() * 8.0 + 24.0).max(44.0)
          (w, 28.0)
        }
        Popover => {
          let w = match n.props.get("anchor_width") {
            Some(AnchorWidth(aw)) if aw > 0.0 => aw
            _ => {
              let title = match n.props.get("title") {
                Some(Title(s)) => s
                _ => ""
              }
              (title.length().to_double() * 8.0 + 24.0).max(44.0)
            }
          }
          (w, 28.0)
        }
        Icon => (font_size, font_size)
        TextField | SearchField => (180.0, 28.0)
        Checkbox => {
          let title = match n.props.get("title") {
            Some(Title(s)) => s
            _ => ""
          }
          (title.length().to_double() * 8.0 + 24.0, 22.0)
        }
        Switch => (44.0, 24.0)
        Segmented => {
          let count = match n.props.get("items") {
            Some(Items(xs)) if !xs.is_empty() => xs.length()
            _ => 1
          }
          (count.to_double() * 72.0, 28.0)
        }
        Slider => (140.0, 22.0)
        Progress => (140.0, 8.0)
        Divider =>
          match n.props.get("vertical") {
            Some(Vertical(true)) => (1.0, 16.0)
            _ => (16.0, 1.0)
          }
        _ => (0.0, 0.0)
      }
    }
  }
}

///|
/// Build a `HostOps[Int32]` capability table backed by this `MockNativeHost` (with `engine_layout = true`).
pub fn MockNativeHost::host_ops(
  self : MockNativeHost,
) -> @UiNativeReconciler.HostOps[Int32] {
  @UiNativeReconciler.HostOps::make(
    root_node=fn() { self.root_node_id },
    create_node=fn(kind) {
      let id = self.next_id
      self.next_id += 1
      self.created += 1
      self.nodes[id] = {
        id,
        kind,
        parent: None,
        children: [],
        props: Map([]),
        listener: None,
        destroyed: false,
        frame: None,
        scroll_content_size: None,
        popover_size: None,
      }
      id
    },
    insert_before=fn(parent_id, child_id, before_id) {
      if before_id == Some(child_id) {
        return
      }
      self.inserts += 1
      self.unlink(child_id)
      match (self.nodes.get(parent_id), self.nodes.get(child_id)) {
        (Some(parent_node), Some(child_node)) => {
          let mut insert_idx = parent_node.children.length()
          match before_id {
            Some(anchor) =>
              for i in 0..<parent_node.children.length() {
                if parent_node.children[i] == anchor {
                  insert_idx = i
                  break
                }
              }
            None => ()
          }
          parent_node.children.insert(insert_idx, child_id)
          child_node.parent = Some(parent_id)
        }
        _ => ()
      }
    },
    detach_node=fn(node_id) { self.unlink(node_id) },
    destroy_node=fn(node_id) {
      match self.nodes.get(node_id) {
        Some(n) if !n.destroyed => {
          self.unlink(node_id)
          n.destroyed = true
          n.listener = None
          n.children.clear()
          if self.focused == Some(node_id) {
            self.focused = None
          }
          self.nodes.remove(node_id)
          self.destroyed += 1
        }
        _ => ()
      }
    },
    set_prop=fn(node_id, prop) {
      self.prop_writes += 1
      match self.nodes.get(node_id) {
        Some(n) => {
          n.props[prop.key()] = prop
          if self.echo_controlled {
            match n.listener {
              Some(cb) =>
                match (n.kind, prop) {
                  (TextField | SearchField, Value(s)) => cb(Edit(s))
                  (Checkbox | Switch, Checked(b)) => cb(ChangeBool(b))
                  (Segmented, Selected(s)) => cb(ChangeStr(s))
                  (Slider, NumValue(v)) => cb(ChangeNum(v))
                  _ => ()
                }
              None => ()
            }
          }
        }
        None => ()
      }
    },
    set_listener=fn(node_id, listener) {
      match self.nodes.get(node_id) {
        Some(n) => n.listener = listener
        None => ()
      }
    },
    run_host_effect=fn(kind, target, arg) {
      match kind {
        "native_focus" =>
          match target {
            Some(id) if self.nodes.contains(id) => {
              self.focused = Some(id)
              "true"
            }
            _ => "false"
          }
        "native_blur" =>
          match target {
            Some(id) if self.focused == Some(id) => {
              self.focused = None
              "true"
            }
            _ => "false"
          }
        "copy_clipboard" => {
          self.clipboard = arg
          "ok"
        }
        _ => ""
      }
    },
    set_window_title=fn(title) { self.title = title },
    commit=fn() { self.commits += 1 },
    engine_layout=true,
    viewport_size=fn() { (self.viewport_w, self.viewport_h, self.scale) },
    titlebar_safe_insets=fn() {
      @UiNative.Insets::make(left=self.titlebar_safe_left)
    },
    measure_leaf=fn(node_id, avail_w, avail_h) {
      self.measure_mock_leaf(node_id, avail_w, avail_h)
    },
    set_frame=fn(node_id, x, y, w, h) {
      match self.nodes.get(node_id) {
        Some(n) => n.frame = Some(@Layout.Rect::new(x~, y~, w~, h~))
        None => ()
      }
    },
    set_scroll_content_size=fn(node_id, w, h) {
      match self.nodes.get(node_id) {
        Some(n) => n.scroll_content_size = Some((w, h))
        None => ()
      }
    },
    set_popover_frame=fn(node_id, w, h) {
      match self.nodes.get(node_id) {
        Some(n) => n.popover_size = Some((w, h))
        None => ()
      }
    },
  )
}

///|
/// Mount `comp` onto a fresh `MockNativeHost` and return `(host, root)`.
pub fn[Props, Model, Msg] mount_mock_root(
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  initial_url~ : String = "/",
  hydrated_state? : Json,
  echo_controlled~ : Bool = false,
  viewport_w~ : Double = 1280.0,
  viewport_h~ : Double = 820.0,
  scale~ : Double = 1.0,
  titlebar_safe_left~ : Double = 0.0,
) -> (MockNativeHost, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  let host = MockNativeHost::new(
    echo_controlled~,
    viewport_w~,
    viewport_h~,
    scale~,
    titlebar_safe_left~,
  )
  let root = @UiNativeReconciler.mount_native_root(
    host.host_ops(),
    comp,
    props,
    initial_url~,
    hydrated_state?,
  )
  (host, root)
}

///|
/// Return the last layout frame assigned to `node_id` via `HostOps::set_frame`.
pub fn MockNativeHost::frame_of(
  self : MockNativeHost,
  node_id : Int32,
) -> @Layout.Rect? {
  match self.nodes.get(node_id) {
    Some(n) => n.frame
    None => None
  }
}

///|
/// Return the last scroll document content `(width, height)` assigned to `node_id`.
pub fn MockNativeHost::scroll_content_size_of(
  self : MockNativeHost,
  node_id : Int32,
) -> (Double, Double)? {
  match self.nodes.get(node_id) {
    Some(n) => n.scroll_content_size
    None => None
  }
}

///|
/// Return the last popover panel `(width, height)` assigned to `node_id`.
pub fn MockNativeHost::popover_size_of(
  self : MockNativeHost,
  node_id : Int32,
) -> (Double, Double)? {
  match self.nodes.get(node_id) {
    Some(n) => n.popover_size
    None => None
  }
}

///|
/// Update the mock host's logical viewport dimensions and optional display scale factor.
/// Call `mounted.relayout()` afterward to recompute frames without re-rendering VNodes.
pub fn MockNativeHost::set_viewport(
  self : MockNativeHost,
  width : Double,
  height : Double,
  scale? : Double,
) -> Unit {
  self.viewport_w = width
  self.viewport_h = height
  match scale {
    Some(s) => self.scale = s
    None => ()
  }
  match self.nodes.get(self.root_node_id) {
    Some(root) =>
      root.frame = Some(@Layout.Rect::new(x=0.0, y=0.0, w=width, h=height))
    None => ()
  }
}

///|
/// Return the number of currently mounted live native widget nodes (excluding root `0`).
pub fn MockNativeHost::live_node_count(self : MockNativeHost) -> Int32 {
  let total = self.nodes.length()
  if total > 0 {
    total - 1
  } else {
    0
  }
}

///|
/// Find the first live node in tree order whose `TestId` prop matches `testid`.
pub fn MockNativeHost::node_by_testid(
  self : MockNativeHost,
  testid : String,
) -> Int32? {
  fn search(id : Int32) -> Int32? {
    match self.nodes.get(id) {
      Some(n) => {
        match n.props.get("testid") {
          Some(TestId(found)) if found == testid => return Some(id)
          _ => ()
        }
        for child_id in n.children {
          match search(child_id) {
            Some(hit) => return Some(hit)
            None => ()
          }
        }
        None
      }
      None => None
    }
  }
  search(self.root_node_id)
}

///|
/// Return the `NativeKind` of `node_id` if it is live.
pub fn MockNativeHost::kind_of(
  self : MockNativeHost,
  node_id : Int32,
) -> @UiNative.NativeKind? {
  match self.nodes.get(node_id) {
    Some(n) => Some(n.kind)
    None => None
  }
}

///|
/// Read the visible text of `node_id` (`Text`, `Title`, `Value`, or concatenated descendant text).
pub fn MockNativeHost::text_of(
  self : MockNativeHost,
  node_id : Int32,
) -> String {
  let buf = StringBuilder()
  fn collect(id : Int32) -> Unit {
    match self.nodes.get(id) {
      Some(n) => {
        match n.props.get("text") {
          Some(Text(s)) => buf.write_string(s)
          _ =>
            match n.props.get("title") {
              Some(Title(s)) => buf.write_string(s)
              _ =>
                match n.props.get("value") {
                  Some(Value(s)) => buf.write_string(s)
                  _ => ()
                }
            }
        }
        for child_id in n.children {
          collect(child_id)
        }
      }
      None => ()
    }
  }
  collect(node_id)
  buf.to_string()
}

///|
/// Read a typed `NativeProp` by its canonical slot key (e.g. `"text"`, `"value"`, `"checked"`, `"surface"`).
pub fn MockNativeHost::prop_of(
  self : MockNativeHost,
  node_id : Int32,
  key : String,
) -> @UiNativeReconciler.NativeProp? {
  match self.nodes.get(node_id) {
    Some(n) => n.props.get(key)
    None => None
  }
}

///|
/// Return a copy of `node_id`'s current ordered child IDs.
pub fn MockNativeHost::children_of(
  self : MockNativeHost,
  node_id : Int32,
) -> Array[Int32] {
  match self.nodes.get(node_id) {
    Some(n) => n.children.copy()
    None => []
  }
}

///|
/// Read the latest window title set via `HostOps::set_window_title`.
pub fn MockNativeHost::window_title(self : MockNativeHost) -> String {
  self.title
}

///|
/// Read the latest text copied via `"copy_clipboard"` host effect.
pub fn MockNativeHost::clipboard_text(self : MockNativeHost) -> String {
  self.clipboard
}

///|
/// Read the currently focused live node ID, if any.
pub fn MockNativeHost::focused_node(self : MockNativeHost) -> Int32? {
  self.focused
}

///|
/// Total number of `create_node` calls recorded since construction (or last `reset_counters`).
pub fn MockNativeHost::created_count(self : MockNativeHost) -> Int32 {
  self.created
}

///|
/// Total number of `destroy_node` calls recorded since construction (or last `reset_counters`).
pub fn MockNativeHost::destroyed_count(self : MockNativeHost) -> Int32 {
  self.destroyed
}

///|
/// Total number of `insert_before` calls recorded since construction (or last `reset_counters`).
pub fn MockNativeHost::insert_count(self : MockNativeHost) -> Int32 {
  self.inserts
}

///|
/// Total number of `set_prop` calls recorded since construction (or last `reset_counters`).
pub fn MockNativeHost::set_prop_count(self : MockNativeHost) -> Int32 {
  self.prop_writes
}

///|
/// Total number of `commit` calls recorded since construction (or last `reset_counters`).
pub fn MockNativeHost::commit_count(self : MockNativeHost) -> Int32 {
  self.commits
}

///|
/// Reset instrumentation counters (`created`, `destroyed`, `inserts`, `prop_writes`, `commits`) to `0`.
pub fn MockNativeHost::reset_counters(self : MockNativeHost) -> Unit {
  self.created = 0
  self.destroyed = 0
  self.inserts = 0
  self.prop_writes = 0
  self.commits = 0
}

///|
fn prop_to_json(prop : @UiNativeReconciler.NativeProp) -> Json {
  match prop {
    Padding(i) => Json::string(i.encode())
    Spacing(v)
    | FlexGrow(v)
    | FlexShrink(v)
    | Width(v)
    | Height(v)
    | MinWidth(v)
    | MaxWidth(v)
    | MinHeight(v)
    | MaxHeight(v)
    | RowGap(v)
    | ColumnGap(v)
    | CornerRadius(v)
    | FontSize(v)
    | NumValue(v)
    | Min(v)
    | Max(v)
    | Step(v)
    | AnchorWidth(v) => Json::number(v)
    Grow(b)
    | FillCross(b)
    | TitlebarSafeArea(b)
    | Vertical(b)
    | Horizontal(b)
    | Border(b)
    | Selectable(b)
    | Checked(b)
    | Indeterminate(b)
    | Open(b)
    | Disabled(b) => Json::boolean(b)
    Align(a) => Json::string(a.to_token())
    Justify(j) => Json::string(j.to_token())
    Wrap(w) => Json::string(w.to_token())
    GridColumns(ts) | GridRows(ts) =>
      Json::string(@UiNative.encode_grid_tracks(ts))
    Surface(s) => Json::string(s.to_token())
    TextRole(r) => Json::string(r.to_token())
    FontWeight(w) => Json::string(w.to_token())
    Color(c) => Json::string(c.to_token())
    Variant(s)
    | Text(s)
    | Title(s)
    | Value(s)
    | Selected(s)
    | Placeholder(s)
    | Symbol(s)
    | TestId(s)
    | Tooltip(s) => Json::string(s)
    Items(pairs) => {
      let arr : Array[Json] = Array(capacity=pairs.length())
      for p in pairs {
        arr.push(Json::array([Json::string(p.0), Json::string(p.1)]))
      }
      Json::array(arr)
    }
  }
}

///|
/// Produce a deterministic JSON snapshot of the entire live native widget tree and host state.
pub fn MockNativeHost::snapshot_json(self : MockNativeHost) -> Json {
  fn node_json(id : Int32) -> Json {
    match self.nodes.get(id) {
      Some(n) => {
        let prop_obj : Map[String, Json] = Map([])
        for k, v in n.props {
          prop_obj[k] = prop_to_json(v)
        }
        let kids : Array[Json] = Array(capacity=n.children.length())
        for cid in n.children {
          kids.push(node_json(cid))
        }
        let obj : Map[String, Json] = Map([])
        obj["id"] = Json::number(n.id.to_double())
        obj["kind"] = Json::string(n.kind.tag())
        obj["props"] = Json::object(prop_obj)
        obj["children"] = Json::array(kids)
        Json::object(obj)
      }
      None => Json::null()
    }
  }
  let root_obj : Map[String, Json] = Map([])
  root_obj["window_title"] = Json::string(self.title)
  root_obj["clipboard_text"] = Json::string(self.clipboard)
  root_obj["focused_node"] = match self.focused {
    Some(id) => Json::number(id.to_double())
    None => Json::null()
  }
  root_obj["tree"] = node_json(self.root_node_id)
  Json::object(root_obj)
}

///|
fn MockNativeHost::emit(
  self : MockNativeHost,
  node_id : Int32,
  event : @UiNativeReconciler.NativeEvent,
) -> Unit {
  match self.nodes.get(node_id) {
    Some(n) =>
      match n.listener {
        Some(cb) => cb(event)
        None => ()
      }
    None => ()
  }
}

///|
/// Simulate a user press/click on `node_id`.
pub fn MockNativeHost::click(self : MockNativeHost, node_id : Int32) -> Unit {
  self.emit(node_id, Press)
}

///|
/// Simulate a user typing `value` into a text/search input widget (mutates host state before firing `Edit`).
pub fn MockNativeHost::edit_text(
  self : MockNativeHost,
  node_id : Int32,
  value : String,
) -> Unit {
  match self.nodes.get(node_id) {
    Some(n) => {
      n.props["value"] = Value(value)
      self.emit(node_id, Edit(value))
    }
    None => ()
  }
}

///|
/// Simulate a user toggling a checkbox/switch widget to `checked` (mutates host state before firing `ChangeBool`).
pub fn MockNativeHost::toggle_bool(
  self : MockNativeHost,
  node_id : Int32,
  checked : Bool,
) -> Unit {
  match self.nodes.get(node_id) {
    Some(n) => {
      n.props["checked"] = Checked(checked)
      self.emit(node_id, ChangeBool(checked))
    }
    None => ()
  }
}

///|
/// Simulate selecting an option `item_id` on a `Segmented` control or `MenuButton`.
pub fn MockNativeHost::select_item(
  self : MockNativeHost,
  node_id : Int32,
  item_id : String,
) -> Unit {
  match self.nodes.get(node_id) {
    Some(n) => {
      if n.kind == @UiNative.NativeKind::Segmented {
        n.props["selected"] = Selected(item_id)
      }
      self.emit(node_id, ChangeStr(item_id))
    }
    None => ()
  }
}

///|
/// Simulate dragging a `Slider` widget to `value` (mutates host state before firing `ChangeNum`).
pub fn MockNativeHost::change_num(
  self : MockNativeHost,
  node_id : Int32,
  value : Double,
) -> Unit {
  match self.nodes.get(node_id) {
    Some(n) => {
      n.props["num_value"] = NumValue(value)
      self.emit(node_id, ChangeNum(value))
    }
    None => ()
  }
}

///|
/// Simulate dismissing an open `Popover` widget.
pub fn MockNativeHost::dismiss_popover(
  self : MockNativeHost,
  node_id : Int32,
) -> Unit {
  self.emit(node_id, Dismiss)
}

///|
/// Simulate pressing a keyboard key (e.g. `"Enter"`, `"Escape"`) on `node_id`.
pub fn MockNativeHost::press_key(
  self : MockNativeHost,
  node_id : Int32,
  key : String,
) -> Unit {
  self.emit(node_id, KeyDown(key))
}

///|
/// Simulate scrolling a `Scroll` widget to offset `(x, y)` (emits `NativeEvent::Scroll(x, y)`).
pub fn MockNativeHost::scroll_to(
  self : MockNativeHost,
  node_id : Int32,
  x : Double,
  y : Double,
) -> Unit {
  self.emit(node_id, Scroll(x, y))
}

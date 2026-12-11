///|
/// Hosted `@UiKit` component event emitted for a guest-visible component node id.
#derive(Eq, Debug)
pub(all) struct KitHostEvent {
  node : Int32
  name : String
  args : Array[@UiHostCore.HostPropValue]
}

///|
/// Errors raised by `UiKitHostRegistry` operations.
#derive(Eq, Debug)
pub(all) enum KitHostError {
  UnknownTag(String)
  NotFound(String)
  BadArgs(String)
  UnsupportedAction(String)
}

///|
priv struct KitInstance[Node] {
  anchor_id : Int32
  render_host_id : Int32
  tag : String
  props : Map[String, @UiHostCore.HostPropValue]
  slot_hosts : Map[String, Int32]
  child_slots : Map[Int32, String]
  mut rev : Int32
  mut mounted : @UiNativeReconciler.MountedNativeRoot[Node, Int32, Int32]?
  /// Guest-controlled bool props of authoring pilots (`checked`, `open`)
  /// mirrored into controlled Signals; synced from `props` on every bump.
  sigs : Map[String, @Reactive.Signal[Bool]]
}

///|
/// Mutable runtime context passed into custom `KitComponentHandler` render and
/// command callbacks on `UiKitHostRegistry`.
pub struct KitComponentContext {
  priv id : Int32
  priv component_tag : String
  priv props : Map[String, @UiHostCore.HostPropValue]
  priv emit_fn : (String, Array[@UiHostCore.HostPropValue]) -> Unit
  priv bump_fn : () -> Unit
}

///|
pub fn KitComponentContext::node_id(self : KitComponentContext) -> Int32 {
  self.id
}

///|
pub fn KitComponentContext::tag(self : KitComponentContext) -> String {
  self.component_tag
}

///|
pub fn KitComponentContext::prop_str(
  self : KitComponentContext,
  key : String,
  default~ : String = "",
) -> String {
  prop_str(self.props, key, default~)
}

///|
pub fn KitComponentContext::prop_bool(
  self : KitComponentContext,
  key : String,
  default~ : Bool = false,
) -> Bool {
  prop_bool(self.props, key, default~)
}

///|
pub fn KitComponentContext::prop_num(
  self : KitComponentContext,
  key : String,
  default~ : Double = 0.0,
) -> Double {
  prop_num(self.props, key, default~)
}

///|
pub fn KitComponentContext::prop_bytes(
  self : KitComponentContext,
  key : String,
) -> Bytes? {
  match self.props.get(key) {
    Some(Bytes(bs)) => Some(bs)
    _ => None
  }
}

///|
pub fn KitComponentContext::set_prop_state(
  self : KitComponentContext,
  key : String,
  value : @UiHostCore.HostPropValue,
) -> Unit {
  self.props.set(key, value)
  (self.bump_fn)()
}

///|
pub fn KitComponentContext::emit(
  self : KitComponentContext,
  name : String,
  args : Array[@UiHostCore.HostPropValue],
) -> Unit {
  (self.emit_fn)(name, args)
}

///|
pub fn KitComponentContext::slot_anchor(
  self : KitComponentContext,
  slot_name : String,
) -> @Ui.ViewNode[Int32, @Ui.NoEnv] {
  @Ui.ViewBuilder::make("ui:vstack")
  .attr("data-slot", slot_name)
  .prop_str("testid", "\{self.component_tag}:\{slot_name}:anchor")
  .to_node()
}

///|
/// Extensible hosted component registration handler for `UiKitHostRegistry`.
pub struct KitComponentHandler {
  render : (KitComponentContext) -> @Ui.ViewNode[Int32, @Ui.NoEnv]
  command : ((KitComponentContext, String, String) -> Result[
    String,
    KitHostError,
  ])?
  is_overlay : Bool
  default_slot : String
}

///|
pub fn KitComponentHandler::make(
  render~ : (KitComponentContext) -> @Ui.ViewNode[Int32, @Ui.NoEnv],
  command? : (KitComponentContext, String, String) -> Result[
    String,
    KitHostError,
  ],
  is_overlay~ : Bool = false,
  default_slot~ : String = "default",
) -> KitComponentHandler {
  { render, command, is_overlay, default_slot, }
}

///|
/// Registry mounting stateful/styled `@UiKit` components (addressed by bare component name, e.g. `Button`) directly
/// inside a shared `@UiHost.UiHostSession[Node]`.
///
/// Component anchors are real kernel `VStack` nodes so tree operations, layout
/// audit, and DevTools treat them like native nodes while `@UiNativeReconciler`
/// renders the component interior inside a dedicated child subtree.
pub struct UiKitHostRegistry[Node] {
  session : @UiHost.UiHostSession[Node]
  priv instances : Map[Int32, KitInstance[Node]]
  priv custom_handlers : Map[String, KitComponentHandler]
  priv outbox : Array[KitHostEvent]
  /// The `UiKitAuthoring` env shared into every instance (pilots
  /// `Button` / `Switch` / `Dialog` render through its registry).
  priv kit_env : @UiKitAuthoring.KitEnvRef
}

///|
pub fn[Node] UiKitHostRegistry::new(
  session : @UiHost.UiHostSession[Node],
) -> UiKitHostRegistry[Node] {
  {
    session,
    instances: Map([]),
    custom_handlers: Map([]),
    outbox: [],
    kit_env: @UiKitAuthoring.KitEnvRef::new(
      @UiKitAuthoring.builtin_env(@UiKitSkinCore.default_skin()),
    ),
  }
}

///|
/// The `UiKitAuthoring` env the pilot components (`Button`, `Switch`,
/// `Dialog`) render with; its `agents` registry carries their agent
/// snapshots.
pub fn[Node] UiKitHostRegistry::kit_env(
  self : UiKitHostRegistry[Node],
) -> @UiKitAuthoring.KitEnv? {
  self.kit_env.env()
}

///|
/// Replace the authoring env (design, binding policy, registry). Must be
/// called before the first instance is created (`KitEnvRef` identity is
/// what instances share).
pub fn[Node] UiKitHostRegistry::set_kit_env_before_mount(
  self : UiKitHostRegistry[Node],
  env : @UiKitAuthoring.KitEnv,
) -> Unit {
  self.kit_env.set_env_before_mount(Some(env))
}

///|
/// Register or override a component handler on this registry. `tag` is the
/// component's wire name: a built-in bare name (override) or a namespaced
/// third-party `<ns>:<Name>` (§3.5 rule 4). Bare non-built-in names and the
/// retired `kit:` prefix are rejected (`InvalidName`).
pub fn[Node] UiKitHostRegistry::register_component(
  self : UiKitHostRegistry[Node],
  tag : String,
  handler : KitComponentHandler,
) -> Result[Unit, @UiKitAuthoring.RegisterError] {
  match @UiKitAuthoring.validate_component_name(tag) {
    Ok(_) => {
      self.custom_handlers.set(tag, handler)
      Ok(())
    }
    Err(e) => Err(e)
  }
}

///|
/// Return whether `tag` is handled by a custom registration or built-in catalog.
pub fn[Node] UiKitHostRegistry::has_tag(
  self : UiKitHostRegistry[Node],
  tag : String,
) -> Bool {
  self.custom_handlers.contains(tag) ||
  supported_kit_tags.contains(normalize_kit_tag(tag))
}

///|
fn normalize_kit_tag(tag : String) -> String {
  if tag == "Textarea" {
    "TextArea"
  } else {
    tag
  }
}

///|
let supported_kit_tags : Array[String] = [
  "Button", "Badge", "Card", "Switch", "Checkbox", "Input", "TextArea", "Field",
  "Slider", "Progress", "RadioGroup", "ToggleGroup", "Callout", "Separator", "Avatar",
  "Kbd", "Skeleton", "Tabs", "Accordion", "Dialog", "Sheet", "Popover", "Tooltip",
  "Menu", "Select", "Toast", "Breadcrumb", "Pagination", "EmptyState", "Combobox",
  "CommandPalette", "DataTable", "TreeView", "NavStack", "NavScreen", "NavTabs",
  "NavSplit", "Icon", "MetricCard", "BarChart", "StackedBar", "LineChart", "AreaChart",
  "PieChart", "BandBarChart", "CodeView", "DiffView", "MathFormula", "RichText",
  "MarkdownDocument",
]

///|
/// Canonical bare component-name tags supported by `UiKitHostRegistry` (50 total).
pub fn UiKitHostRegistry::supported_tags() -> Array[String] {
  supported_kit_tags.copy()
}

///|
let supported_kit_actions : Array[String] = [
  "clear", "close", "decrement", "dismiss", "increment", "open", "pop", "pop_to_root",
  "press", "select", "set_checked", "set_value", "toggle", "toggle_sidebar", "toggle_trailing",
]

///|
/// Canonical snake_case command actions supported by `UiKitHostRegistry::command`.
pub fn UiKitHostRegistry::supported_actions() -> Array[String] {
  supported_kit_actions.copy()
}

///|
fn is_overlay_kit_tag(tag : String) -> Bool {
  tag == "Dialog" ||
  tag == "Sheet" ||
  tag == "Popover" ||
  tag == "Tooltip" ||
  tag == "Toast"
}

///|
fn[Node] UiKitHostRegistry::emit(
  self : UiKitHostRegistry[Node],
  node : Int32,
  name : String,
  args : Array[@UiHostCore.HostPropValue],
) -> Unit {
  self.outbox.push({ node, name, args, })
}

///|
fn[Node] bump_instance(inst : KitInstance[Node]) -> Unit {
  for key, sig in inst.sigs {
    ignore(sig.set(prop_bool(inst.props, key)))
  }
  inst.rev += 1
  match inst.mounted {
    Some(m) => m.send(inst.rev)
    None => ()
  }
}

///|
fn prop_str(
  props : Map[String, @UiHostCore.HostPropValue],
  key : String,
  default~ : String = "",
) -> String {
  match props.get(key) {
    Some(Str(s)) => s
    Some(Num(n)) => n.to_string()
    Some(Bool(b)) => b.to_string()
    Some(Bytes(_)) | None => default
  }
}

///|
fn prop_str_opt(
  props : Map[String, @UiHostCore.HostPropValue],
  key : String,
) -> String? {
  match props.get(key) {
    Some(Str(s)) if !s.is_empty() => Some(s)
    _ => None
  }
}

///|
fn prop_bool(
  props : Map[String, @UiHostCore.HostPropValue],
  key : String,
  default~ : Bool = false,
) -> Bool {
  match props.get(key) {
    Some(Bool(b)) => b
    Some(Num(n)) => n != 0.0
    Some(Str(s)) => s == "true" || s == "1"
    Some(Bytes(_)) | None => default
  }
}

///|
fn prop_num(
  props : Map[String, @UiHostCore.HostPropValue],
  key : String,
  default~ : Double = 0.0,
) -> Double {
  match props.get(key) {
    Some(Num(n)) => n
    Some(Str(s)) => @UiHostCore.parse_double_wire(s[:]).unwrap_or(default)
    _ => default
  }
}

///|
fn parse_json_safe(raw : String) -> Json? {
  if raw.is_empty() {
    return None
  }
  Some(@json.parse(raw)) catch {
    _ => None
  }
}

///|
fn prop_json_pairs(
  props : Map[String, @UiHostCore.HostPropValue],
  key : String,
) -> Array[(String, String)] {
  let out : Array[(String, String)] = []
  guard prop_str_opt(props, key) is Some(raw) else { return out }
  guard parse_json_safe(raw) is Some(Array(arr)) else { return out }
  for item in arr {
    match item {
      String(s) => out.push((s, s))
      Array([String(id), String(lbl), ..]) => out.push((id, lbl))
      Object(obj) => {
        let id = match obj.get("id") {
          Some(String(s)) => s
          _ =>
            match obj.get("value") {
              Some(String(s)) => s
              _ => ""
            }
        }
        let lbl = match obj.get("label") {
          Some(String(s)) => s
          _ =>
            match obj.get("title") {
              Some(String(s)) => s
              _ => id
            }
        }
        if !id.is_empty() || !lbl.is_empty() {
          out.push((id, lbl))
        }
      }
      _ => ()
    }
  }
  out
}

///|
fn prop_json_str_array(
  props : Map[String, @UiHostCore.HostPropValue],
  key : String,
) -> Array[String] {
  let out : Array[String] = []
  guard prop_str_opt(props, key) is Some(raw) else { return out }
  guard parse_json_safe(raw) is Some(Array(arr)) else { return out }
  for item in arr {
    match item {
      String(s) => out.push(s)
      _ => ()
    }
  }
  out
}

///|
fn encode_json_str_array(items : Array[String]) -> String {
  Json::array(items.map(Json::string)).stringify()
}

///|
fn toggle_in_str_array(
  items : Array[String],
  target : String,
) -> (Array[String], Bool) {
  let next : Array[String] = []
  let mut removed = false
  for item in items {
    if item == target {
      removed = true
    } else {
      next.push(item)
    }
  }
  if !removed {
    next.push(target)
  }
  (next, !removed)
}

///|
fn parse_bool_cmd_arg(raw : String) -> Bool? {
  match raw.trim().to_owned().to_lower() {
    "true" | "1" => Some(true)
    "false" | "0" => Some(false)
    _ => None
  }
}

///|
fn toggle_tree_row_expanded(
  props : Map[String, @UiHostCore.HostPropValue],
  row_id : String,
) -> Bool {
  match prop_str_opt(props, "rows") {
    Some(raw) =>
      match parse_json_safe(raw) {
        Some(Array(arr)) => {
          let mut found = false
          let mut now_expanded = true
          let updated : Array[Json] = Array(capacity=arr.length())
          for item in arr {
            match item {
              Object(obj) => {
                let id_match = match obj.get("id") {
                  Some(String(s)) => s == row_id
                  _ => false
                }
                if id_match {
                  found = true
                  let was_exp = match obj.get("expanded") {
                    Some(True) => true
                    _ => false
                  }
                  now_expanded = !was_exp
                  let next_obj : Map[String, Json] = Map([])
                  obj.each(fn(k, v) { next_obj.set(k, v) })
                  next_obj.set("expanded", Json::boolean(now_expanded))
                  updated.push(Json::object(next_obj))
                } else {
                  updated.push(item)
                }
              }
              _ => updated.push(item)
            }
          }
          if found {
            props.set("rows", Str(Json::array(updated).stringify()))
            return now_expanded
          }
        }
        _ => ()
      }
    None => ()
  }
  let (next_ids, now_expanded) = toggle_in_str_array(
    prop_json_str_array(props, "expanded_ids"),
    row_id,
  )
  props.set("expanded_ids", Str(encode_json_str_array(next_ids)))
  now_expanded
}

///|
fn prop_json_menu_items(
  props : Map[String, @UiHostCore.HostPropValue],
  key : String,
) -> (Array[@UiKit.MenuItemSpec], Map[String, String]) {
  let out : Array[@UiKit.MenuItemSpec] = []
  let subtitles : Map[String, String] = Map([])
  guard prop_str_opt(props, key) is Some(raw) else { return (out, subtitles) }
  guard parse_json_safe(raw) is Some(Array(arr)) else {
    return (out, subtitles)
  }
  for item in arr {
    match item {
      Object(obj) => {
        let id = match obj.get("id") {
          Some(String(s)) => s
          _ => ""
        }
        let label = match obj.get("label") {
          Some(String(s)) => s
          _ =>
            match obj.get("title") {
              Some(String(s)) => s
              _ => id
            }
        }
        let disabled = match obj.get("disabled") {
          Some(True) => true
          _ => false
        }
        let shortcut = match obj.get("shortcut") {
          Some(String(s)) => s
          _ => ""
        }
        match obj.get("subtitle") {
          Some(String(sub)) if !sub.is_empty() => subtitles.set(id, sub)
          _ => ()
        }
        out.push(@UiKit.MenuItemSpec::new(id, label, disabled~, shortcut~))
      }
      String(s) => out.push(@UiKit.MenuItemSpec::new(s, s))
      _ => ()
    }
  }
  (out, subtitles)
}

///|
fn prop_json_table(
  props : Map[String, @UiHostCore.HostPropValue],
) -> (Array[@UiKit.DataTableColumn], Array[@UiKit.DataTableRow]) {
  let cols : Array[@UiKit.DataTableColumn] = []
  let rows : Array[@UiKit.DataTableRow] = []
  match prop_str_opt(props, "columns") {
    Some(raw) =>
      match parse_json_safe(raw) {
        Some(Array(arr)) =>
          for c in arr {
            match c {
              Object(obj) => {
                let id = match obj.get("id") {
                  Some(String(s)) => s
                  _ => ""
                }
                let label = match obj.get("label") {
                  Some(String(s)) => s
                  _ => id
                }
                cols.push({ id, label, })
              }
              String(s) => cols.push({ id: s, label: s, })
              _ => ()
            }
          }
        _ => ()
      }
    None => ()
  }
  match prop_str_opt(props, "rows") {
    Some(raw) =>
      match parse_json_safe(raw) {
        Some(Array(arr)) =>
          for r in arr {
            match r {
              Object(obj) => {
                let id = match obj.get("id") {
                  Some(String(s)) => s
                  _ => ""
                }
                let cells : Array[String] = []
                match obj.get("cells") {
                  Some(Array(cs)) =>
                    for cell in cs {
                      match cell {
                        String(s) => cells.push(s)
                        Number(n, ..) => cells.push(n.to_string())
                        True => cells.push("true")
                        False => cells.push("false")
                        _ => ()
                      }
                    }
                  _ => ()
                }
                rows.push({ id, cells, })
              }
              _ => ()
            }
          }
        _ => ()
      }
    None => ()
  }
  (cols, rows)
}

///|
fn prop_json_tree_rows(
  props : Map[String, @UiHostCore.HostPropValue],
) -> Array[@UiKit.TreeViewRow] {
  let out : Array[@UiKit.TreeViewRow] = []
  guard prop_str_opt(props, "rows") is Some(raw) else { return out }
  guard parse_json_safe(raw) is Some(Array(arr)) else { return out }
  for r in arr {
    match r {
      Object(obj) => {
        let id = match obj.get("id") {
          Some(String(s)) => s
          _ => ""
        }
        let label = match obj.get("label") {
          Some(String(s)) => s
          _ => id
        }
        let depth = match obj.get("depth") {
          Some(Number(n, ..)) => n.to_int()
          _ => 0
        }
        let has_children = match obj.get("has_children") {
          Some(True) => true
          _ => false
        }
        let expanded = match obj.get("expanded") {
          Some(True) => true
          _ => false
        }
        out.push({ id, label, depth, has_children, expanded, })
      }
      _ => ()
    }
  }
  out
}

///|
fn[Node] make_component_ctx(
  reg : UiKitHostRegistry[Node],
  inst : KitInstance[Node],
) -> KitComponentContext {
  {
    id: inst.anchor_id,
    component_tag: inst.tag,
    props: inst.props,
    emit_fn: fn(ev, args) { reg.emit(inst.anchor_id, ev, args) },
    bump_fn: fn() { bump_instance(inst) },
  }
}

///|
fn[Node] inst_bool_sig(
  inst : KitInstance[Node],
  key : String,
) -> @Reactive.Signal[Bool] {
  match inst.sigs.get(key) {
    Some(s) => s
    None => {
      let s = @Reactive.Signal::new(prop_bool(inst.props, key))
      inst.sigs.set(key, s)
      s
    }
  }
}

///|
fn[Node] render_kit_instance(
  reg : UiKitHostRegistry[Node],
  inst : KitInstance[Node],
  h : @Ui.ViewCtx[Unit],
) -> @Ui.ViewNode[Int32, @Ui.NoEnv] {
  match reg.custom_handlers.get(inst.tag) {
    Some(handler) => return (handler.render)(make_component_ctx(reg, inst))
    None => ()
  }
  let props = inst.props
  let id = inst.anchor_id
  // No ambient theme (§3.7 v2): the registry's KitEnv skin is the default;
  // a guest `design` prop names a builtin skin explicitly.
  let env_design = match reg.kit_env.env() {
    Some(e) => e.design()
    None => @UiKitSkinCore.default_design()
  }
  let ds : @TailwindTokens.DesignSystemSpec = match
    prop_str_opt(props, "design") {
    Some(name) =>
      match @UiKitSkinBuiltin.find_skin(name) {
        Some(s) => s.design()
        None => env_design
      }
    None => env_design
  }
  let extra_class = prop_str(props, "class")
  let testid = prop_str_opt(props, "testid")
  match inst.tag {
    // P2 pilots render through the UiKitAuthoring registry (same
    // implementation as the MoonBit-native path; guest-only styling extras
    // such as `class` / `trailing` are not part of the component contract).
    "Button" =>
      @UiKitAuthoring.button(
        h,
        prop_str(
          props,
          "label",
          default=prop_str(props, "text", default="Button"),
        ),
        variant=prop_str(props, "variant", default="primary"),
        size=prop_str(props, "size", default="md"),
        disabled=prop_bool(props, "disabled"),
        on_press=fn(_) { reg.emit(id, "press", []) },
        testid=testid.unwrap_or(""),
      )
    "Badge" =>
      @UiKit.badge(
        prop_str(
          props,
          "label",
          default=prop_str(props, "text", default="Badge"),
        ),
        design=ds,
        tone=prop_str(props, "tone", default="neutral"),
        dot=prop_bool(props, "dot"),
        extra_class~,
        testid?,
      )
    "Card" =>
      @UiKit.card(
        [],
        design=ds,
        title?=prop_str_opt(props, "title"),
        detail?=prop_str_opt(props, "detail"),
        extra_class~,
        testid?,
      )
    "Switch" =>
      @UiKitAuthoring.switch(
        h,
        checked=inst_bool_sig(inst, "checked"),
        disabled=prop_bool(props, "disabled"),
        on_change=fn(next, _) {
          props.set("checked", Bool(next))
          reg.emit(id, "change", [Bool(next)])
          bump_instance(inst)
        },
        testid=testid.unwrap_or(""),
      )
    "Checkbox" =>
      @UiKit.checkbox(
        checked=prop_bool(props, "checked"),
        label=prop_str(props, "label", default="Option"),
        design=ds,
        disabled=prop_bool(props, "disabled"),
        on_toggle_cb=fn() {
          let next = !prop_bool(props, "checked")
          props.set("checked", Bool(next))
          reg.emit(id, "change", [Bool(next)])
          bump_instance(inst)
        },
        extra_class~,
        testid?,
      )
    "Input" =>
      @UiKit.input(
        value=prop_str(props, "value"),
        placeholder=prop_str(props, "placeholder"),
        input_type=prop_str(props, "input_type", default="text"),
        design=ds,
        disabled=prop_bool(props, "disabled"),
        invalid=prop_bool(props, "invalid"),
        on_input=fn(val) {
          props.set("value", Str(val))
          reg.emit(id, "input", [Str(val)])
          inst.rev
        },
        extra_class~,
        testid?,
      )
    "TextArea" =>
      @UiKit.textarea(
        value=prop_str(props, "value"),
        placeholder=prop_str(props, "placeholder"),
        design=ds,
        disabled=prop_bool(props, "disabled"),
        on_input=fn(val) {
          props.set("value", Str(val))
          reg.emit(id, "input", [Str(val)])
          inst.rev
        },
        extra_class~,
        testid?,
      )
    "Slider" =>
      @UiKit.slider(
        value=prop_num(props, "value", default=prop_num(props, "num_value")),
        min=prop_num(props, "min"),
        max=prop_num(props, "max", default=100.0),
        design=ds,
        disabled=prop_bool(props, "disabled"),
        label=prop_str(props, "label"),
        on_change=fn(val) {
          props.set("value", Num(val))
          reg.emit(id, "change", [Num(val)])
          inst.rev
        },
        extra_class~,
        testid?,
      )
    "Progress" =>
      @UiKit.progress(
        value=prop_num(props, "value"),
        indeterminate=prop_bool(props, "indeterminate"),
        label=prop_str(props, "label"),
        design=ds,
        extra_class~,
        testid?,
      )
    "RadioGroup" => {
      let opts = prop_json_pairs(props, "options")
      @UiKit.radio_group(
        opts[:],
        value=prop_str(props, "value"),
        design=ds,
        disabled=prop_bool(props, "disabled"),
        on_change_cb=fn(val) {
          props.set("value", Str(val))
          reg.emit(id, "change", [Str(val)])
          bump_instance(inst)
        },
        extra_class~,
        testid?,
      )
    }
    "ToggleGroup" => {
      let opts = prop_json_pairs(props, "options")
      let selected_ids = prop_json_str_array(props, "selected_ids")
      @UiKit.toggle_group(
        opts[:],
        active=prop_str(props, "active", default=prop_str(props, "value")),
        selected_ids=selected_ids[:],
        design=ds,
        disabled=prop_bool(props, "disabled"),
        fill=prop_bool(props, "fill"),
        on_toggle_cb=fn(val) {
          props.set("active", Str(val))
          reg.emit(id, "toggle", [Str(val)])
          bump_instance(inst)
        },
        extra_class~,
        testid?,
      )
    }
    "Callout" =>
      @UiKit.callout(
        [],
        title=prop_str(props, "title"),
        tone=prop_str(props, "tone", default="neutral"),
        design=ds,
        extra_class~,
        testid?,
      )
    "Separator" =>
      @UiKit.separator(
        vertical=prop_bool(props, "vertical"),
        design=ds,
        extra_class~,
        testid?,
      )
    "Avatar" =>
      @UiKit.avatar(
        prop_str(
          props,
          "initials",
          default=prop_str(props, "label", default="?"),
        ),
        size=prop_str(props, "size", default="md"),
        tone=prop_str(props, "tone", default="accent"),
        design=ds,
        extra_class~,
        testid?,
      )
    "Kbd" =>
      @UiKit.kbd(
        prop_str(
          props,
          "text",
          default=prop_str(props, "label", default="⌘K"),
        ),
        design=ds,
        extra_class~,
        testid?,
      )
    "Skeleton" =>
      @UiKit.skeleton(
        variant=prop_str(props, "variant", default="block"),
        design=ds,
        extra_class~,
        testid?,
      )
    "Tabs" => {
      let items = prop_json_pairs(props, "items")
      let active = prop_str(
        props,
        "active",
        default=if items.is_empty() { "" } else { items[0].0 },
      )
      @UiKit.tabs(
        items[:],
        active~,
        design=ds,
        on_select_cb=fn(tab_id) {
          props.set("active", Str(tab_id))
          reg.emit(id, "select", [Str(tab_id)])
          bump_instance(inst)
        },
        extra_class~,
        testid?,
      )
    }
    "Accordion" => {
      let raw_items = prop_json_pairs(props, "items")
      let active = prop_str(props, "active")
      let open_ids = prop_json_str_array(props, "open_ids")
      let items : Array[@UiKit.AccordionItem[Int32, @Ui.NoEnv]] = []
      for pair in raw_items {
        let is_open = pair.0 == active || open_ids.contains(pair.0)
        items.push({
          id: pair.0,
          title: pair.1,
          open: is_open,
          body: @Ui.ViewNode::empty(),
        })
      }
      @UiKit.accordion(
        items[:],
        design=ds,
        on_toggle_cb=fn(item_id) {
          let next = if prop_str(props, "active") == item_id {
            ""
          } else {
            item_id
          }
          props.set("active", Str(next))
          reg.emit(id, "toggle", [Str(item_id)])
          bump_instance(inst)
        },
        extra_class~,
        testid?,
      )
    }
    "Dialog" =>
      @UiKitAuthoring.dialog(
        h,
        h.el("ui:vstack").to_node(),
        open=inst_bool_sig(inst, "open"),
        on_close=fn(_) {
          props.set("open", Bool(false))
          reg.emit(id, "dismiss", [])
          sync_slot_visibility_for(reg, inst)
          bump_instance(inst)
        },
        testid=testid.unwrap_or(""),
      )
    "Sheet" =>
      @UiKit.sheet(
        [],
        open=prop_bool(props, "open"),
        side=prop_str(props, "side", default="right"),
        design=ds,
        close_on_backdrop=prop_bool(props, "close_on_backdrop", default=true),
        on_dismiss_cb=fn() {
          props.set("open", Bool(false))
          reg.emit(id, "dismiss", [])
          bump_instance(inst)
        },
        extra_class~,
        testid?,
      )
    "Popover" =>
      @UiKit.popover(
        [],
        open=prop_bool(props, "open"),
        design=ds,
        extra_class~,
        testid?,
      )
    "Tooltip" =>
      @UiKit.tooltip(
        prop_str(props, "text", default=prop_str(props, "label")),
        open=prop_bool(props, "open", default=true),
        design=ds,
        extra_class~,
        testid?,
      )
    "Menu" => {
      let (items, subtitles) = prop_json_menu_items(props, "items")
      @UiKit.menu(
        items[:],
        open=prop_bool(props, "open", default=true),
        highlighted=prop_str(props, "highlighted"),
        subtitles~,
        design=ds,
        on_select_cb=fn(item_id) { reg.emit(id, "select", [Str(item_id)]) },
        extra_class~,
        testid?,
      )
    }
    "Select" => {
      let opts = prop_json_pairs(props, "options")
      @UiKit.select(
        opts[:],
        value=prop_str(props, "value"),
        placeholder=prop_str(props, "placeholder", default="Select…"),
        open=prop_bool(props, "open"),
        highlighted=prop_str(props, "highlighted"),
        design=ds,
        disabled=prop_bool(props, "disabled"),
        on_toggle_cb=fn() {
          let next = !prop_bool(props, "open")
          props.set("open", Bool(next))
          reg.emit(id, "open_change", [Bool(next)])
          bump_instance(inst)
        },
        on_select_cb=fn(val) {
          props.set("value", Str(val))
          props.set("open", Bool(false))
          reg.emit(id, "select", [Str(val)])
          bump_instance(inst)
        },
        extra_class~,
        testid?,
      )
    }
    "Toast" =>
      if !prop_bool(props, "open", default=true) {
        @Ui.ViewNode::empty()
      } else {
        @UiKit.toast(
          title=prop_str(props, "title", default="Notification"),
          body=prop_str(props, "body"),
          design=ds,
          on_dismiss_cb=fn() {
            props.set("open", Bool(false))
            reg.emit(id, "dismiss", [])
            bump_instance(inst)
          },
          extra_class~,
          testid?,
        )
      }
    "Breadcrumb" => {
      let items = prop_json_pairs(props, "items")
      @UiKit.breadcrumb(
        items[:],
        design=ds,
        on_navigate_cb=fn(item_id) { reg.emit(id, "navigate", [Str(item_id)]) },
        separator_text=prop_str(props, "separator", default="/"),
        extra_class~,
        testid?,
      )
    }
    "Pagination" =>
      @UiKit.pagination(
        page=prop_num(props, "page", default=1.0).to_int(),
        total_pages=prop_num(props, "total_pages", default=1.0).to_int(),
        disabled=prop_bool(props, "disabled"),
        prev_label=prop_str(props, "prev_label", default="Prev"),
        next_label=prop_str(props, "next_label", default="Next"),
        design=ds,
        on_page_cb=fn(p) {
          props.set("page", Num(p.to_double()))
          reg.emit(id, "change", [Num(p.to_double())])
          bump_instance(inst)
        },
        extra_class~,
        testid?,
      )
    "EmptyState" =>
      @UiKit.empty_state(
        title=prop_str(props, "title", default="Empty"),
        detail=prop_str(props, "detail"),
        design=ds,
        extra_class~,
        testid?,
      )
    "Combobox" => {
      let opts = prop_json_pairs(props, "options")
      let query = prop_str(props, "query")
      let q = query.trim().to_owned().to_lower()
      let filtered : Array[(String, String)] = []
      for opt in opts {
        if q.is_empty() || opt.1.to_lower().contains(q) {
          filtered.push(opt)
        }
      }
      let rows : Array[@Ui.ViewNode[Int32, @Ui.NoEnv]] = [
        @UiKit.input(
          value=query,
          placeholder=prop_str(props, "placeholder", default="Search…"),
          input_type="search",
          design=ds,
          on_input=fn(next_q) {
            props.set("query", Str(next_q))
            reg.emit(id, "query", [Str(next_q)])
            inst.rev
          },
          extra_class~,
          testid?,
        ),
      ]
      if prop_bool(props, "open") {
        rows.push(
          @UiKit.select_panel(
            filtered[:],
            value=prop_str(props, "selected", default=prop_str(props, "value")),
            panel_part_key="combobox.panel",
            design=ds,
            on_select_cb=fn(val) {
              props.set("selected", Str(val))
              props.set("open", Bool(false))
              reg.emit(id, "select", [Str(val)])
              bump_instance(inst)
            },
          ),
        )
      }
      @Ui.ViewBuilder::make("ui:vstack")
      .attr("class", "flex-col gap-1")
      .prop_str("class", "flex-col gap-1")
      .prop_str("chrome", "styled")
      .children(rows)
    }
    "CommandPalette" =>
      if !prop_bool(props, "open") {
        @Ui.ViewNode::empty()
      } else {
        let (items, subtitles) = prop_json_menu_items(props, "commands")
        let query = prop_str(props, "query")
        let q = query.trim().to_owned().to_lower()
        let filtered : Array[@UiKit.MenuItemSpec] = []
        for cmd in items {
          if q.is_empty() || cmd.label.to_lower().contains(q) {
            filtered.push(cmd)
          }
        }
        let panel_cls = @UiKit.part_class(
          ds,
          "command.panel",
          extra=extra_class,
        )
        let list_cls = @UiKit.part_class(ds, "command.list")
        let content = @Ui.ViewBuilder::make("ui:vstack")
          .prop_str("chrome", "styled")
          .prop_str("class", panel_cls)
          .children([
            @UiKit.input(
              value=query,
              placeholder=prop_str(
                props,
                "placeholder",
                default="Type a command…",
              ),
              input_type="search",
              design=ds,
              on_input=fn(next_q) {
                props.set("query", Str(next_q))
                reg.emit(id, "query", [Str(next_q)])
                inst.rev
              },
            ),
            @Ui.ViewBuilder::make("ui:vstack")
            .prop_str("chrome", "styled")
            .prop_str("class", list_cls)
            .children([
              @UiKit.menu(
                filtered[:],
                open=true,
                highlighted=prop_str(props, "highlighted"),
                subtitles~,
                design=ds,
                on_select_cb=fn(cmd_id) {
                  props.set("open", Bool(false))
                  reg.emit(id, "select", [Str(cmd_id)])
                  bump_instance(inst)
                },
              ),
            ]),
          ])
        @UiKit.dialog(
          [content],
          open=true,
          design=ds,
          on_dismiss_cb=fn() {
            props.set("open", Bool(false))
            reg.emit(id, "dismiss", [])
            bump_instance(inst)
          },
          testid?,
        )
      }
    "DataTable" => {
      let (cols, rows) = prop_json_table(props)
      @UiKit.data_table(
        cols[:],
        rows[:],
        selected_id=prop_str(props, "selected_id"),
        sort_column=prop_str(props, "sort_column"),
        sort_dir=prop_str(props, "sort_dir"),
        design=ds,
        on_sort_cb=fn(col_id) { reg.emit(id, "sort", [Str(col_id)]) },
        on_select_row_cb=fn(row_id) {
          props.set("selected_id", Str(row_id))
          reg.emit(id, "select", [Str(row_id)])
          bump_instance(inst)
        },
        extra_class~,
        testid?,
      )
    }
    "Field" =>
      @UiKit.field(
        @Ui.ViewNode::empty(),
        label=prop_str(props, "label"),
        hint=prop_str(props, "hint"),
        error=prop_str(props, "error"),
        design=ds,
        extra_class~,
        testid?,
      )
    "TreeView" => {
      let rows = prop_json_tree_rows(props)
      @UiKit.tree_view(
        rows[:],
        selected_id=prop_str(props, "selected_id"),
        design=ds,
        on_toggle_cb=fn(row_id) { reg.emit(id, "toggle", [Str(row_id)]) },
        on_select_cb=fn(row_id) {
          props.set("selected_id", Str(row_id))
          reg.emit(id, "select", [Str(row_id)])
          bump_instance(inst)
        },
        extra_class~,
        testid?,
      )
    }
    "NavStack" => {
      let (screen_count, active_opt) = nav_stack_active_screen(reg, inst)
      let active_props = match active_opt {
        Some(cid) =>
          match reg.instances.get(cid) {
            Some(sub) if sub.tag == "NavScreen" => Some(sub.props)
            _ => None
          }
        None => None
      }
      let header_hidden = if props.contains("header_hidden") {
        prop_bool(props, "header_hidden")
      } else {
        match active_props {
          Some(ap) => prop_bool(ap, "header_hidden")
          None => false
        }
      }
      if header_hidden {
        @Ui.ViewNode::empty()
      } else {
        let title = match prop_str_opt(props, "title") {
          Some(t) => t
          None =>
            match active_props {
              Some(ap) => prop_str(ap, "title")
              None => ""
            }
        }
        let subtitle = match prop_str_opt(props, "subtitle") {
          Some(s) => s
          None =>
            match active_props {
              Some(ap) => prop_str(ap, "subtitle")
              None => ""
            }
        }
        let can_back = if props.contains("can_back") {
          prop_bool(props, "can_back")
        } else {
          screen_count > 1
        }
        let hdr_tid = match testid {
          Some(t) => Some("\{t}-header")
          None => None
        }
        let back_tid = match testid {
          Some(t) => Some("\{t}-back")
          None => None
        }
        @UiKit.nav_header_bar(
          title~,
          subtitle~,
          back_label=prop_str(props, "back_label", default="Back"),
          can_back~,
          large_title=prop_bool(props, "large_title"),
          design=ds,
          on_back_cb=fn() { reg.emit(id, "back", []) },
          back_testid?=back_tid,
          testid?=hdr_tid,
        )
      }
    }
    "NavTabs" => {
      let pairs = prop_json_pairs(props, "items")
      let active = prop_str(props, "active")
      let placement = prop_str(props, "placement", default="top")
      let bar_tid = match testid {
        Some(t) => Some("\{t}-bar")
        None => None
      }
      @UiKit.nav_tabs_bar(
        pairs[:],
        active~,
        placement~,
        design=ds,
        on_change_cb=fn(val) {
          props.set("active", Str(val))
          sync_nav_instance(reg, inst)
          reg.emit(id, "change", [Str(val)])
          bump_instance(inst)
        },
        item_testid_prefix?=testid,
        testid?=bar_tid,
      )
    }
    "NavScreen" | "NavSplit" => @Ui.ViewNode::empty()
    _ => render_widget_tag(reg, inst)
  }
}

///|
fn merge_nav_class(base : String, extra : String) -> String {
  if extra.is_empty() {
    base
  } else {
    "\{base} \{extra}"
  }
}

///|
fn[Node] find_screen_key(
  reg : UiKitHostRegistry[Node],
  node_id : Int32,
) -> String? {
  match reg.instances.get(node_id) {
    Some(sub) if sub.tag == "NavScreen" =>
      match prop_str_opt(sub.props, "screen_key") {
        Some(k) => Some(k)
        None => reg.session.node_testid_of(node_id)
      }
    _ => reg.session.node_testid_of(node_id)
  }
}

///|
fn[Node] nav_stack_active_screen(
  reg : UiKitHostRegistry[Node],
  inst : KitInstance[Node],
) -> (Int32, Int32?) {
  guard inst.slot_hosts.get("default") is Some(sh_id) else { return (0, None) }
  let children = reg.session.children_of(sh_id)
  let count = children.length()
  if count == 0 {
    return (0, None)
  }
  match prop_str_opt(inst.props, "active_key") {
    Some(key) => {
      for cid in children {
        if find_screen_key(reg, cid) == Some(key) {
          return (count, Some(cid))
        }
      }
      (count, Some(children[count - 1]))
    }
    None => (count, Some(children[count - 1]))
  }
}

///|
fn is_nav_tag(tag : String) -> Bool {
  tag == "NavStack" ||
  tag == "NavScreen" ||
  tag == "NavTabs" ||
  tag == "NavSplit"
}

///|
fn[Node] parent_navigator_instance(
  reg : UiKitHostRegistry[Node],
  inst : KitInstance[Node],
) -> KitInstance[Node]? {
  match reg.session.parent_of(inst.anchor_id) {
    Some(sh_id) =>
      match reg.session.parent_of(sh_id) {
        Some(parent_id) =>
          match reg.instances.get(parent_id) {
            Some(pinst) if pinst.tag == "NavStack" || pinst.tag == "NavTabs" =>
              Some(pinst)
            _ => None
          }
        None => None
      }
    None => None
  }
}

///|
fn[Node] ensure_nav_anchor_order(
  session : @UiHost.UiHostSession[Node],
  anchor_id : Int32,
  desired : Array[Int32],
) -> Unit {
  if desired.length() < 2 {
    return
  }
  let cur = session.children_of(anchor_id)
  let filtered : Array[Int32] = []
  for id in cur {
    if desired.contains(id) {
      filtered.push(id)
    }
  }
  let mut matches = filtered.length() == desired.length()
  if matches {
    for i in 0..<desired.length() {
      if filtered[i] != desired[i] {
        matches = false
        break
      }
    }
  }
  if !matches {
    for id in desired {
      session.insert_before(anchor_id, id)
    }
  }
}

///|
fn[Node] sync_nav_instance(
  reg : UiKitHostRegistry[Node],
  inst : KitInstance[Node],
) -> Unit {
  if !is_nav_tag(inst.tag) {
    return
  }
  match prop_str_opt(inst.props, "testid") {
    Some(tid) =>
      reg.session.set_prop(inst.anchor_id, @UiHostCore.HostProp::TestId(tid))
    None => ()
  }
  let extra = prop_str(inst.props, "class")
  match inst.tag {
    "NavStack" => {
      reg.session.set_class(
        inst.anchor_id,
        merge_nav_class("w-full h-full flex-col", extra),
      )
      let (_, active_opt) = nav_stack_active_screen(reg, inst)
      let header_hidden = if inst.props.contains("header_hidden") {
        prop_bool(inst.props, "header_hidden")
      } else {
        match active_opt {
          Some(cid) =>
            match reg.instances.get(cid) {
              Some(sub) if sub.tag == "NavScreen" =>
                prop_bool(sub.props, "header_hidden")
              _ => false
            }
          None => false
        }
      }
      reg.session.set_class(
        inst.render_host_id,
        if header_hidden {
          "hidden"
        } else {
          "w-full shrink-0 flex-col"
        },
      )
      match inst.slot_hosts.get("default") {
        Some(sh_id) => {
          reg.session.set_class(sh_id, "w-full flex-1 min-h-0 flex-col")
          for cid in reg.session.children_of(sh_id) {
            reg.session.set_class(
              cid,
              if Some(cid) == active_opt {
                "w-full flex-1 min-h-0 flex-col"
              } else {
                "hidden"
              },
            )
          }
        }
        None => ()
      }
    }
    "NavScreen" => {
      reg.session.set_class(inst.render_host_id, "hidden")
      match inst.slot_hosts.get("default") {
        Some(sh_id) =>
          reg.session.set_class(sh_id, "w-full flex-1 min-h-0 flex-col")
        None => ()
      }
      if parent_navigator_instance(reg, inst) is None {
        let active = match inst.props.get("active") {
          Some(Bool(false)) => false
          _ => true
        }
        reg.session.set_class(
          inst.anchor_id,
          if active {
            merge_nav_class("w-full flex-1 min-h-0 flex-col", extra)
          } else {
            "hidden"
          },
        )
      }
    }
    "NavTabs" => {
      let placement = prop_str(inst.props, "placement", default="top")
      reg.session.set_class(
        inst.anchor_id,
        merge_nav_class("w-full h-full flex-col", extra),
      )
      reg.session.set_class(inst.render_host_id, "w-full shrink-0 flex-col")
      match inst.slot_hosts.get("default") {
        Some(sh_id) => {
          reg.session.set_class(sh_id, "w-full flex-1 min-h-0 flex-col")
          if placement == "bottom" {
            ensure_nav_anchor_order(reg.session, inst.anchor_id, [
              sh_id,
              inst.render_host_id,
            ])
          } else {
            ensure_nav_anchor_order(reg.session, inst.anchor_id, [
              inst.render_host_id,
              sh_id,
            ])
          }
          let children = reg.session.children_of(sh_id)
          if !children.is_empty() {
            let active = prop_str(inst.props, "active")
            let pairs = prop_json_pairs(inst.props, "items")
            let mut active_cid : Int32? = None
            if !active.is_empty() {
              for i, cid in children {
                let by_key = find_screen_key(reg, cid) == Some(active)
                let by_pair = i < pairs.length() && pairs[i].0 == active
                let by_idx = i.to_string() == active
                if by_key || by_pair || by_idx {
                  active_cid = Some(cid)
                  break
                }
              }
            } else {
              active_cid = Some(children[0])
            }
            for cid in children {
              reg.session.set_class(
                cid,
                if Some(cid) == active_cid {
                  "w-full flex-1 min-h-0 flex-col"
                } else {
                  "hidden"
                },
              )
            }
          }
        }
        None => ()
      }
    }
    "NavSplit" => {
      reg.session.set_class(
        inst.anchor_id,
        merge_nav_class("w-full h-full flex-row", extra),
      )
      reg.session.set_class(inst.render_host_id, "hidden")
      let order : Array[Int32] = []
      for slot_name in ["sidebar", "default", "trailing"] {
        match inst.slot_hosts.get(slot_name) {
          Some(sh_id) => order.push(sh_id)
          None => ()
        }
      }
      ensure_nav_anchor_order(reg.session, inst.anchor_id, order)
      match inst.slot_hosts.get("sidebar") {
        Some(sh_id) =>
          if prop_bool(inst.props, "sidebar_open", default=true) {
            reg.session.set_class(
              sh_id, "h-full shrink-0 flex-col border-r border-border bg-panel",
            )
            reg.session.set_prop(
              sh_id,
              @UiHostCore.HostProp::Width(
                prop_num(inst.props, "sidebar_width", default=240.0),
              ),
            )
          } else {
            reg.session.set_class(sh_id, "hidden")
          }
        None => ()
      }
      match inst.slot_hosts.get("default") {
        Some(sh_id) =>
          reg.session.set_class(sh_id, "h-full flex-1 min-w-0 flex-col")
        None => ()
      }
      match inst.slot_hosts.get("trailing") {
        Some(sh_id) =>
          if prop_bool(inst.props, "trailing_open", default=false) {
            reg.session.set_class(
              sh_id, "h-full shrink-0 flex-col border-l border-border bg-panel",
            )
            reg.session.set_prop(
              sh_id,
              @UiHostCore.HostProp::Width(
                prop_num(inst.props, "trailing_width", default=280.0),
              ),
            )
          } else {
            reg.session.set_class(sh_id, "hidden")
          }
        None => ()
      }
    }
    _ => ()
  }
}

///|
fn[Node] notify_parent_navigator(
  reg : UiKitHostRegistry[Node],
  inst : KitInstance[Node],
) -> Unit {
  if inst.tag != "NavScreen" {
    return
  }
  match parent_navigator_instance(reg, inst) {
    Some(pinst) => {
      sync_nav_instance(reg, pinst)
      bump_instance(pinst)
    }
    None => ()
  }
}

///|
fn[Node] is_overlay_for_registry(
  reg : UiKitHostRegistry[Node],
  tag : String,
) -> Bool {
  match reg.custom_handlers.get(tag) {
    Some(h) => h.is_overlay
    None => is_overlay_kit_tag(tag)
  }
}

///|
fn[Node] sync_slot_visibility_for(
  reg : UiKitHostRegistry[Node],
  inst : KitInstance[Node],
) -> Unit {
  if !is_overlay_for_registry(reg, inst.tag) {
    return
  }
  let def_open = inst.tag == "Tooltip" || inst.tag == "Toast"
  let vis_cls = if prop_bool(inst.props, "open", default=def_open) {
    "flex-col"
  } else {
    "hidden"
  }
  for _, sh_id in inst.slot_hosts {
    reg.session.set_class(sh_id, vis_cls)
  }
}

///|
/// Create a hosted `@UiKit` component instance for `tag` (`"<Name>"`)
/// returning its kernel anchor `VStack` node id.
pub fn[Node] UiKitHostRegistry::create(
  self : UiKitHostRegistry[Node],
  tag : String,
) -> Result[Int32, KitHostError] {
  let canonical = if self.custom_handlers.contains(tag) {
    tag
  } else {
    normalize_kit_tag(tag)
  }
  if !self.custom_handlers.contains(canonical) &&
    !supported_kit_tags.contains(canonical) {
    return Err(
      UnknownTag(
        if tag.has_prefix("kit:") {
          "unknown component: \{tag} (the kit: wire prefix is retired; use the bare name)"
        } else {
          "unknown component: \{tag}"
        },
      ),
    )
  }
  let anchor_live = self.session.create_host_node(
    @UiHostCore.NativeKind::VStack,
  )
  let render_live = self.session.create_host_node(
    @UiHostCore.NativeKind::VStack,
  )
  self.session.insert_before_nodes(anchor_live, render_live, None)
  let inst : KitInstance[Node] = {
    anchor_id: anchor_live.id,
    render_host_id: render_live.id,
    tag: canonical,
    props: Map([]),
    slot_hosts: Map([]),
    child_slots: Map([]),
    rev: 0,
    mounted: None,
    sigs: Map([]),
  }
  let comp : @Ui.UiComp[Unit, Int32, Int32, @Ui.NoEnv] = @Ui.UiComp::make(
    canonical,
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, next) { ctx.set(next) },
    shares=[@UiKitAuthoring.kit_env_share(fn(_) { Some(self.kit_env) })],
    view=fn(h, _rev) { render_kit_instance(self, inst, h) },
  )
  let mounted = @UiNativeReconciler.mount_into_session(
    self.session,
    render_live,
    comp,
    (),
    owns_session=false,
  )
  inst.mounted = Some(mounted)
  self.instances.set(anchor_live.id, inst)
  sync_nav_instance(self, inst)
  Ok(anchor_live.id)
}

///|
pub fn[Node] UiKitHostRegistry::is_component(
  self : UiKitHostRegistry[Node],
  id : Int32,
) -> Bool {
  self.instances.get(id) is Some(_)
}

///|
pub fn[Node] UiKitHostRegistry::set_prop(
  self : UiKitHostRegistry[Node],
  id : Int32,
  key : String,
  value : @UiHostCore.HostPropValue,
) -> Result[Unit, KitHostError] {
  guard self.instances.get(id) is Some(inst) else {
    return Err(NotFound("component \{id} not found"))
  }
  inst.props.set(key, value)
  sync_slot_visibility_for(self, inst)
  sync_nav_instance(self, inst)
  notify_parent_navigator(self, inst)
  bump_instance(inst)
  Ok(())
}

///|
pub fn[Node] UiKitHostRegistry::unset_prop(
  self : UiKitHostRegistry[Node],
  id : Int32,
  key : String,
) -> Result[Unit, KitHostError] {
  guard self.instances.get(id) is Some(inst) else {
    return Err(NotFound("component \{id} not found"))
  }
  inst.props.remove(key)
  sync_slot_visibility_for(self, inst)
  sync_nav_instance(self, inst)
  notify_parent_navigator(self, inst)
  bump_instance(inst)
  Ok(())
}

///|
/// Insert a guest-created child node into the named `slot` (`None` = `"default"`)
/// of component `comp_id`, preserved across component prop re-renders.
pub fn[Node] UiKitHostRegistry::insert_child(
  self : UiKitHostRegistry[Node],
  comp_id : Int32,
  child_id : Int32,
  slot : String?,
  before_id : Int32?,
) -> Result[Unit, KitHostError] {
  guard self.instances.get(comp_id) is Some(inst) else {
    return Err(NotFound("component \{comp_id} not found"))
  }
  if self.session.get_node(child_id) is None {
    return Err(NotFound("child \{child_id} not found"))
  }
  let fallback_slot = match self.custom_handlers.get(inst.tag) {
    Some(h) if !h.default_slot.is_empty() => h.default_slot
    _ => "default"
  }
  let slot_name = match slot {
    Some(s) if !s.is_empty() => s
    _ => fallback_slot
  }
  let slot_host_id = match inst.slot_hosts.get(slot_name) {
    Some(existing) => existing
    None => {
      let sh_id = self.session.create_node(@UiHostCore.NativeKind::VStack)
      self.session.set_prop(
        sh_id,
        @UiHostCore.HostProp::TestId("\{inst.tag}:\{slot_name}"),
      )
      self.session.insert_before(inst.anchor_id, sh_id)
      inst.slot_hosts.set(slot_name, sh_id)
      sync_slot_visibility_for(self, inst)
      sh_id
    }
  }
  inst.child_slots.set(child_id, slot_name)
  match before_id {
    Some(b) => {
      if self.session.get_node(b) is None {
        return Err(NotFound("before node \{b} not found"))
      }
      self.session.insert_before(slot_host_id, child_id, before_id=b)
    }
    None => self.session.insert_before(slot_host_id, child_id)
  }
  if is_nav_tag(inst.tag) {
    sync_nav_instance(self, inst)
    bump_instance(inst)
  }
  Ok(())
}

///|
pub fn[Node] UiKitHostRegistry::remove_child(
  self : UiKitHostRegistry[Node],
  comp_id : Int32,
  child_id : Int32,
) -> Result[Unit, KitHostError] {
  guard self.instances.get(comp_id) is Some(inst) else {
    return Err(NotFound("component \{comp_id} not found"))
  }
  if self.session.get_node(child_id) is None {
    return Err(NotFound("child \{child_id} not found"))
  }
  inst.child_slots.remove(child_id)
  self.session.detach_node(child_id)
  if is_nav_tag(inst.tag) {
    sync_nav_instance(self, inst)
    bump_instance(inst)
  }
  Ok(())
}

///|
/// Execute a component method or metadata query (`"component_specs"`, `"open"`,
/// `"close"`, `"dismiss"`, `"press"`, `"toggle"`, `"set_checked"`, `"select"`,
/// `"set_value"`, `"clear"`, `"increment"`, `"decrement"`, `"pop"`,
/// `"pop_to_root"`, `"toggle_sidebar"`, `"toggle_trailing"`).
pub fn[Node] UiKitHostRegistry::command(
  self : UiKitHostRegistry[Node],
  id : Int32,
  name : String,
  arg : String,
) -> Result[String, KitHostError] {
  if name == "component_specs" {
    return Ok(@UiKitSpec.component_catalog_json().stringify())
  }
  guard self.instances.get(id) is Some(inst) else {
    return Err(NotFound("component \{id} not found"))
  }
  match self.custom_handlers.get(inst.tag) {
    Some(handler) =>
      match handler.command {
        Some(cmd_fn) => return cmd_fn(make_component_ctx(self, inst), name, arg)
        None => ()
      }
    None => ()
  }
  let canon = @UiKitSpec.to_snake_case(name)
  match canon {
    "open" => {
      inst.props.set("open", Bool(true))
      sync_slot_visibility_for(self, inst)
      bump_instance(inst)
      Ok("")
    }
    "close" => {
      inst.props.set("open", Bool(false))
      sync_slot_visibility_for(self, inst)
      bump_instance(inst)
      Ok("")
    }
    "dismiss" => {
      inst.props.set("open", Bool(false))
      sync_slot_visibility_for(self, inst)
      self.emit(id, "dismiss", [])
      bump_instance(inst)
      Ok("")
    }
    "press" => {
      if !prop_bool(inst.props, "disabled") {
        self.emit(id, "press", [])
      }
      Ok("")
    }
    "set_checked" => {
      guard parse_bool_cmd_arg(arg) is Some(next) else {
        return Err(BadArgs("set_checked expects boolean arg, got: \{arg}"))
      }
      inst.props.set("checked", Bool(next))
      self.emit(id, "change", [Bool(next)])
      bump_instance(inst)
      Ok(next.to_string())
    }
    "clear" => {
      inst.props.set("value", Str(""))
      if inst.tag == "Combobox" || inst.tag == "CommandPalette" {
        inst.props.set("query", Str(""))
        self.emit(id, "query", [Str("")])
      } else {
        self.emit(id, "input", [Str("")])
      }
      bump_instance(inst)
      Ok("")
    }
    "increment" | "decrement" => {
      let min_v = prop_num(inst.props, "min", default=0.0)
      let max_v = prop_num(inst.props, "max", default=100.0)
      let lo = if min_v <= max_v { min_v } else { max_v }
      let hi = if min_v <= max_v { max_v } else { min_v }
      let cur = prop_num(
        inst.props,
        "value",
        default=prop_num(inst.props, "num_value", default=lo),
      )
      let raw_step = prop_num(inst.props, "step", default=1.0)
      let step = if raw_step > 0.0 { raw_step } else { 1.0 }
      let delta = if canon == "increment" { step } else { -step }
      let next = (cur + delta).max(lo).min(hi)
      inst.props.set("value", Num(next))
      inst.props.set("num_value", Num(next))
      self.emit(id, "change", [Num(next)])
      bump_instance(inst)
      Ok(next.to_string())
    }
    "toggle" =>
      if inst.tag == "Switch" || inst.tag == "Checkbox" {
        let next = !prop_bool(inst.props, "checked")
        inst.props.set("checked", Bool(next))
        self.emit(id, "change", [Bool(next)])
        bump_instance(inst)
        Ok(next.to_string())
      } else if inst.tag == "ToggleGroup" {
        let now_on = if inst.props.contains("selected_ids") {
          let (next_ids, on) = toggle_in_str_array(
            prop_json_str_array(inst.props, "selected_ids"),
            arg,
          )
          inst.props.set("selected_ids", Str(encode_json_str_array(next_ids)))
          if on {
            inst.props.set("active", Str(arg))
            inst.props.set("value", Str(arg))
          } else if prop_str(inst.props, "active") == arg {
            inst.props.set("active", Str(""))
            inst.props.set("value", Str(""))
          }
          on
        } else {
          let cur = prop_str(
            inst.props,
            "active",
            default=prop_str(inst.props, "value"),
          )
          let on = cur != arg
          let next_val = if on { arg } else { "" }
          inst.props.set("active", Str(next_val))
          inst.props.set("value", Str(next_val))
          on
        }
        self.emit(id, "toggle", [Str(arg)])
        bump_instance(inst)
        Ok(now_on.to_string())
      } else if inst.tag == "Accordion" {
        let now_open = if inst.props.contains("open_ids") {
          let (next_ids, on) = toggle_in_str_array(
            prop_json_str_array(inst.props, "open_ids"),
            arg,
          )
          inst.props.set("open_ids", Str(encode_json_str_array(next_ids)))
          if on {
            inst.props.set("active", Str(arg))
          } else if prop_str(inst.props, "active") == arg {
            inst.props.set("active", Str(""))
          }
          on
        } else {
          let on = prop_str(inst.props, "active") != arg
          inst.props.set("active", Str(if on { arg } else { "" }))
          on
        }
        self.emit(id, "toggle", [Str(arg)])
        bump_instance(inst)
        Ok(now_open.to_string())
      } else if inst.tag == "TreeView" {
        let now_expanded = toggle_tree_row_expanded(inst.props, arg)
        self.emit(id, "toggle", [Str(arg)])
        bump_instance(inst)
        Ok(now_expanded.to_string())
      } else {
        let next = !prop_bool(inst.props, "open")
        inst.props.set("open", Bool(next))
        sync_slot_visibility_for(self, inst)
        bump_instance(inst)
        Ok(next.to_string())
      }
    "select" => {
      if inst.tag == "Tabs" {
        inst.props.set("active", Str(arg))
      } else if inst.tag == "NavTabs" {
        inst.props.set("active", Str(arg))
        sync_nav_instance(self, inst)
      } else {
        inst.props.set("value", Str(arg))
        inst.props.set("selected", Str(arg))
        inst.props.set("selected_id", Str(arg))
        inst.props.set("open", Bool(false))
      }
      bump_instance(inst)
      Ok(arg)
    }
    "set_value" =>
      if inst.tag == "Combobox" || inst.tag == "CommandPalette" {
        inst.props.set("query", Str(arg))
        inst.props.set("value", Str(arg))
        self.emit(id, "query", [Str(arg)])
        bump_instance(inst)
        Ok(arg)
      } else if inst.tag == "Slider" {
        guard @UiHostCore.parse_double_wire(arg[:]) is Some(raw_v) else {
          return Err(
            BadArgs("slider set_value expects numeric arg, got: \{arg}"),
          )
        }
        let min_v = prop_num(inst.props, "min", default=0.0)
        let max_v = prop_num(inst.props, "max", default=100.0)
        let lo = if min_v <= max_v { min_v } else { max_v }
        let hi = if min_v <= max_v { max_v } else { min_v }
        let clamped = raw_v.max(lo).min(hi)
        inst.props.set("value", Num(clamped))
        inst.props.set("num_value", Num(clamped))
        self.emit(id, "change", [Num(clamped)])
        bump_instance(inst)
        Ok(clamped.to_string())
      } else {
        inst.props.set("value", Str(arg))
        if inst.tag == "Input" || inst.tag == "TextArea" {
          self.emit(id, "input", [Str(arg)])
        }
        bump_instance(inst)
        Ok(arg)
      }
    "pop" if inst.tag == "NavStack" => {
      self.emit(id, "back", [])
      Ok("")
    }
    "pop_to_root" if inst.tag == "NavStack" => {
      self.emit(id, "pop_to_root", [])
      Ok("")
    }
    "toggle_sidebar" if inst.tag == "NavSplit" => {
      let next = !prop_bool(inst.props, "sidebar_open", default=true)
      inst.props.set("sidebar_open", Bool(next))
      sync_nav_instance(self, inst)
      self.emit(id, "sidebar_open_change", [Bool(next)])
      Ok(next.to_string())
    }
    "toggle_trailing" if inst.tag == "NavSplit" => {
      let next = !prop_bool(inst.props, "trailing_open", default=false)
      inst.props.set("trailing_open", Bool(next))
      sync_nav_instance(self, inst)
      self.emit(id, "trailing_open_change", [Bool(next)])
      Ok(next.to_string())
    }
    _ =>
      Err(
        UnsupportedAction(
          "unsupported component command \{name} on \{inst.tag}",
        ),
      )
  }
}

///|
pub fn[Node] UiKitHostRegistry::destroy(
  self : UiKitHostRegistry[Node],
  id : Int32,
) -> Unit {
  guard self.instances.get(id) is Some(inst) else { return }
  self.instances.remove(id)
  match inst.mounted {
    Some(m) => {
      m.dispose()
      inst.mounted = None
    }
    None => ()
  }
  let _ = inst.render_host_id
  self.session.destroy_node(inst.anchor_id)
}

///|
pub fn[Node] UiKitHostRegistry::drain_events(
  self : UiKitHostRegistry[Node],
) -> Array[KitHostEvent] {
  let out = self.outbox.copy()
  self.outbox.clear()
  out
}

///|
pub fn[Node] UiKitHostRegistry::dispose(self : UiKitHostRegistry[Node]) -> Unit {
  let ids : Array[Int32] = []
  self.instances.each(fn(id, _inst) { ids.push(id) })
  for id in ids {
    self.destroy(id)
  }
  self.outbox.clear()
}

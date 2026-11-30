///|
/// Typed property applied to a native host widget by `UiNativeReconciler`.
#derive(Eq, Debug)
pub(all) enum NativeProp {
  // Layout
  Padding(@UiNative.Insets)
  Spacing(Double)
  Grow(Bool)
  FillCross(Bool)
  Align(@UiNative.Align)
  Width(Double)
  Height(Double)
  MinWidth(Double)
  MinHeight(Double)
  Vertical(Bool)
  Horizontal(Bool)
  // Surface & chrome
  Surface(@UiNative.SurfaceToken)
  CornerRadius(Double)
  Border(Bool)
  Variant(String)
  // Typography & color
  TextRole(@UiNative.TextRole)
  FontSize(Double)
  FontWeight(@UiNative.FontWeight)
  Color(@UiNative.ColorToken)
  Selectable(Bool)
  // Content & controlled values
  Text(String)
  Title(String)
  Value(String)
  NumValue(Double)
  Checked(Bool)
  Selected(String)
  Min(Double)
  Max(Double)
  Step(Double)
  Indeterminate(Bool)
  Placeholder(String)
  Symbol(String)
  Items(Array[(String, String)])
  // Popover
  Open(Bool)
  AnchorWidth(Double)
  // State & metadata
  Disabled(Bool)
  TestId(String)
  Tooltip(String)
}

///|
pub impl Show for NativeProp with fn output(self, logger) {
  match self {
    Padding(v) => {
      logger.write_string("Padding(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    Spacing(v) => logger.write_string("Spacing(\{v})")
    Grow(v) => logger.write_string("Grow(\{v})")
    FillCross(v) => logger.write_string("FillCross(\{v})")
    Align(v) => {
      logger.write_string("Align(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    Width(v) => logger.write_string("Width(\{v})")
    Height(v) => logger.write_string("Height(\{v})")
    MinWidth(v) => logger.write_string("MinWidth(\{v})")
    MinHeight(v) => logger.write_string("MinHeight(\{v})")
    Vertical(v) => logger.write_string("Vertical(\{v})")
    Horizontal(v) => logger.write_string("Horizontal(\{v})")
    Surface(v) => {
      logger.write_string("Surface(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    CornerRadius(v) => logger.write_string("CornerRadius(\{v})")
    Border(v) => logger.write_string("Border(\{v})")
    Variant(v) => logger.write_string("Variant(\{v})")
    TextRole(v) => {
      logger.write_string("TextRole(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    FontSize(v) => logger.write_string("FontSize(\{v})")
    FontWeight(v) => {
      logger.write_string("FontWeight(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    Color(v) => {
      logger.write_string("Color(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    Selectable(v) => logger.write_string("Selectable(\{v})")
    Text(v) => logger.write_string("Text(\{v})")
    Title(v) => logger.write_string("Title(\{v})")
    Value(v) => logger.write_string("Value(\{v})")
    NumValue(v) => logger.write_string("NumValue(\{v})")
    Checked(v) => logger.write_string("Checked(\{v})")
    Selected(v) => logger.write_string("Selected(\{v})")
    Min(v) => logger.write_string("Min(\{v})")
    Max(v) => logger.write_string("Max(\{v})")
    Step(v) => logger.write_string("Step(\{v})")
    Indeterminate(v) => logger.write_string("Indeterminate(\{v})")
    Placeholder(v) => logger.write_string("Placeholder(\{v})")
    Symbol(v) => logger.write_string("Symbol(\{v})")
    Items(v) => logger.write_string("Items(len=\{v.length()})")
    Open(v) => logger.write_string("Open(\{v})")
    AnchorWidth(v) => logger.write_string("AnchorWidth(\{v})")
    Disabled(v) => logger.write_string("Disabled(\{v})")
    TestId(v) => logger.write_string("TestId(\{v})")
    Tooltip(v) => logger.write_string("Tooltip(\{v})")
  }
}

///|
/// Canonical slot key identifying a `NativeProp` variant for diffing and inspection.
pub fn NativeProp::key(self : NativeProp) -> String {
  match self {
    Padding(_) => "padding"
    Spacing(_) => "spacing"
    Grow(_) => "grow"
    FillCross(_) => "fill_cross"
    Align(_) => "align"
    Width(_) => "width"
    Height(_) => "height"
    MinWidth(_) => "min_width"
    MinHeight(_) => "min_height"
    Vertical(_) => "vertical"
    Horizontal(_) => "horizontal"
    Surface(_) => "surface"
    CornerRadius(_) => "corner_radius"
    Border(_) => "border"
    Variant(_) => "variant"
    TextRole(_) => "text_role"
    FontSize(_) => "font_size"
    FontWeight(_) => "font_weight"
    Color(_) => "color"
    Selectable(_) => "selectable"
    Text(_) => "text"
    Title(_) => "title"
    Value(_) => "value"
    NumValue(_) => "num_value"
    Checked(_) => "checked"
    Selected(_) => "selected"
    Min(_) => "min"
    Max(_) => "max"
    Step(_) => "step"
    Indeterminate(_) => "indeterminate"
    Placeholder(_) => "placeholder"
    Symbol(_) => "symbol"
    Items(_) => "items"
    Open(_) => "open"
    AnchorWidth(_) => "anchor_width"
    Disabled(_) => "disabled"
    TestId(_) => "testid"
    Tooltip(_) => "tooltip"
  }
}

///|
fn default_reset_prop(key : String) -> NativeProp? {
  match key {
    "padding" => Some(Padding(@UiNative.Insets::zero()))
    "spacing" => Some(Spacing(0.0))
    "grow" => Some(Grow(false))
    "fill_cross" => Some(FillCross(false))
    "align" => Some(Align(@UiNative.Align::Start))
    "width" => Some(Width(0.0))
    "height" => Some(Height(0.0))
    "min_width" => Some(MinWidth(0.0))
    "min_height" => Some(MinHeight(0.0))
    "vertical" => Some(Vertical(false))
    "horizontal" => Some(Horizontal(false))
    "surface" => Some(Surface(@UiNative.SurfaceToken::None))
    "corner_radius" => Some(CornerRadius(0.0))
    "border" => Some(Border(false))
    "variant" => Some(Variant(""))
    "text_role" => Some(TextRole(@UiNative.TextRole::Body))
    "font_size" => Some(FontSize(0.0))
    "font_weight" => Some(FontWeight(@UiNative.FontWeight::Regular))
    "color" => Some(Color(@UiNative.ColorToken::Primary))
    "selectable" => Some(Selectable(false))
    "text" => Some(Text(""))
    "title" => Some(Title(""))
    "value" => Some(Value(""))
    "num_value" => Some(NumValue(0.0))
    "checked" => Some(Checked(false))
    "selected" => Some(Selected(""))
    "min" => Some(Min(0.0))
    "max" => Some(Max(1.0))
    "step" => Some(Step(0.0))
    "indeterminate" => Some(Indeterminate(false))
    "placeholder" => Some(Placeholder(""))
    "symbol" => Some(Symbol(""))
    "items" => Some(Items([]))
    "open" => Some(Open(false))
    "anchor_width" => Some(AnchorWidth(0.0))
    "disabled" => Some(Disabled(false))
    "testid" => Some(TestId(""))
    "tooltip" => Some(Tooltip(""))
    _ => None
  }
}

///|
fn decode_native_prop(name : String, val : @Ui.PropValue) -> NativeProp? {
  match (name, val) {
    ("padding", Str(s)) =>
      match @UiNative.Insets::decode(s) {
        Some(insets) => Some(Padding(insets))
        None => None
      }
    ("spacing", Num(n)) => Some(Spacing(n))
    ("grow", Bool(b)) => Some(Grow(b))
    ("fill_cross", Bool(b)) => Some(FillCross(b))
    ("align", Str(s)) =>
      match @UiNative.Align::from_token(s) {
        Some(a) => Some(Align(a))
        None => None
      }
    ("width", Num(n)) => Some(Width(n))
    ("height", Num(n)) => Some(Height(n))
    ("min_width", Num(n)) => Some(MinWidth(n))
    ("min_height", Num(n)) => Some(MinHeight(n))
    ("vertical", Bool(b)) => Some(Vertical(b))
    ("horizontal", Bool(b)) => Some(Horizontal(b))
    ("surface", Str(s)) =>
      match @UiNative.SurfaceToken::from_token(s) {
        Some(tok) => Some(Surface(tok))
        None => None
      }
    ("corner_radius", Num(n)) => Some(CornerRadius(n))
    ("border", Bool(b)) => Some(Border(b))
    ("variant", Str(s)) => Some(Variant(s))
    ("text_role", Str(s)) =>
      match @UiNative.TextRole::from_token(s) {
        Some(r) => Some(TextRole(r))
        None => None
      }
    ("font_size", Num(n)) => Some(FontSize(n))
    ("font_weight", Str(s)) =>
      match @UiNative.FontWeight::from_token(s) {
        Some(w) => Some(FontWeight(w))
        None => None
      }
    ("color", Str(s)) =>
      match @UiNative.ColorToken::from_token(s) {
        Some(c) => Some(Color(c))
        None => None
      }
    ("selectable", Bool(b)) => Some(Selectable(b))
    ("text", Str(s)) => Some(Text(s))
    ("title", Str(s)) => Some(Title(s))
    ("value", Str(s)) => Some(Value(s))
    ("num_value", Num(n)) => Some(NumValue(n))
    ("checked", Bool(b)) => Some(Checked(b))
    ("selected", Str(s)) => Some(Selected(s))
    ("min", Num(n)) => Some(Min(n))
    ("max", Num(n)) => Some(Max(n))
    ("step", Num(n)) => Some(Step(n))
    ("indeterminate", Bool(b)) => Some(Indeterminate(b))
    ("placeholder", Str(s)) => Some(Placeholder(s))
    ("symbol", Str(s)) => Some(Symbol(s))
    ("items", Str(s)) => Some(Items(@UiNative.decode_items(s)))
    ("open", Bool(b)) => Some(Open(b))
    ("anchor_width", Num(n)) => Some(AnchorWidth(n))
    ("disabled", Bool(b)) => Some(Disabled(b))
    ("testid", Str(s)) => Some(TestId(s))
    ("tooltip", Str(s)) => Some(Tooltip(s))
    _ => None
  }
}

///|
fn dyn_prop_key(attr_key : String) -> String? {
  match attr_key {
    "data-testid" => Some("testid")
    "ui_prop:padding" => Some("padding")
    "ui_prop:spacing" => Some("spacing")
    "ui_prop:grow" => Some("grow")
    "ui_prop:fill_cross" => Some("fill_cross")
    "ui_prop:align" => Some("align")
    "ui_prop:width" => Some("width")
    "ui_prop:height" => Some("height")
    "ui_prop:min_width" => Some("min_width")
    "ui_prop:min_height" => Some("min_height")
    "ui_prop:vertical" => Some("vertical")
    "ui_prop:horizontal" => Some("horizontal")
    "ui_prop:surface" => Some("surface")
    "ui_prop:corner_radius" => Some("corner_radius")
    "ui_prop:border" => Some("border")
    "ui_prop:variant" => Some("variant")
    "ui_prop:text_role" => Some("text_role")
    "ui_prop:font_size" => Some("font_size")
    "ui_prop:font_weight" => Some("font_weight")
    "ui_prop:color" => Some("color")
    "ui_prop:selectable" => Some("selectable")
    "ui_prop:text" => Some("text")
    "ui_prop:title" => Some("title")
    "ui_prop:value" => Some("value")
    "ui_prop:num_value" => Some("num_value")
    "ui_prop:checked" => Some("checked")
    "ui_prop:selected" => Some("selected")
    "ui_prop:min" => Some("min")
    "ui_prop:max" => Some("max")
    "ui_prop:step" => Some("step")
    "ui_prop:indeterminate" => Some("indeterminate")
    "ui_prop:placeholder" => Some("placeholder")
    "ui_prop:symbol" => Some("symbol")
    "ui_prop:open" => Some("open")
    "ui_prop:anchor_width" => Some("anchor_width")
    "ui_prop:disabled" => Some("disabled")
    "ui_prop:testid" => Some("testid")
    "ui_prop:tooltip" => Some("tooltip")
    _ => None
  }
}

///|
fn decode_native_dyn_prop(attr_key : String, raw : String) -> NativeProp? {
  match attr_key {
    "data-testid" => if raw.is_empty() { None } else { Some(TestId(raw)) }
    "ui_prop:padding" =>
      match @UiNative.Insets::decode(raw) {
        Some(insets) => Some(Padding(insets))
        None => None
      }
    "ui_prop:spacing" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(Spacing(n))
        None => None
      }
    "ui_prop:grow" => Some(Grow(raw == "true"))
    "ui_prop:fill_cross" => Some(FillCross(raw == "true"))
    "ui_prop:align" =>
      match @UiNative.Align::from_token(raw) {
        Some(a) => Some(Align(a))
        None => None
      }
    "ui_prop:width" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(Width(n))
        None => None
      }
    "ui_prop:height" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(Height(n))
        None => None
      }
    "ui_prop:min_width" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(MinWidth(n))
        None => None
      }
    "ui_prop:min_height" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(MinHeight(n))
        None => None
      }
    "ui_prop:vertical" => Some(Vertical(raw == "true"))
    "ui_prop:horizontal" => Some(Horizontal(raw == "true"))
    "ui_prop:surface" =>
      match @UiNative.SurfaceToken::from_token(raw) {
        Some(tok) => Some(Surface(tok))
        None => None
      }
    "ui_prop:corner_radius" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(CornerRadius(n))
        None => None
      }
    "ui_prop:border" => Some(Border(raw == "true"))
    "ui_prop:variant" => Some(Variant(raw))
    "ui_prop:text_role" =>
      match @UiNative.TextRole::from_token(raw) {
        Some(r) => Some(TextRole(r))
        None => None
      }
    "ui_prop:font_size" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(FontSize(n))
        None => None
      }
    "ui_prop:font_weight" =>
      match @UiNative.FontWeight::from_token(raw) {
        Some(w) => Some(FontWeight(w))
        None => None
      }
    "ui_prop:color" =>
      match @UiNative.ColorToken::from_token(raw) {
        Some(c) => Some(Color(c))
        None => None
      }
    "ui_prop:selectable" => Some(Selectable(raw == "true"))
    "ui_prop:text" => Some(Text(raw))
    "ui_prop:title" => Some(Title(raw))
    "ui_prop:value" => Some(Value(raw))
    "ui_prop:num_value" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(NumValue(n))
        None => None
      }
    "ui_prop:checked" => Some(Checked(raw == "true"))
    "ui_prop:selected" => Some(Selected(raw))
    "ui_prop:min" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(Min(n))
        None => None
      }
    "ui_prop:max" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(Max(n))
        None => None
      }
    "ui_prop:step" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(Step(n))
        None => None
      }
    "ui_prop:indeterminate" => Some(Indeterminate(raw == "true"))
    "ui_prop:placeholder" => Some(Placeholder(raw))
    "ui_prop:symbol" => Some(Symbol(raw))
    "ui_prop:open" => Some(Open(raw == "true"))
    "ui_prop:anchor_width" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(AnchorWidth(n))
        None => None
      }
    "ui_prop:disabled" => Some(Disabled(raw == "true"))
    "ui_prop:testid" => Some(TestId(raw))
    "ui_prop:tooltip" => Some(Tooltip(raw))
    _ => None
  }
}

///|
/// Typed user interaction event emitted by a native host widget.
#derive(Eq, Debug)
pub(all) enum NativeEvent {
  Press
  Edit(String)
  ChangeBool(Bool)
  ChangeStr(String)
  ChangeNum(Double)
  Dismiss
  KeyDown(String)
}

///|
pub impl Show for NativeEvent with fn output(self, logger) {
  match self {
    Press => logger.write_string("Press")
    Edit(s) => logger.write_string("Edit(\{s})")
    ChangeBool(b) => logger.write_string("ChangeBool(\{b})")
    ChangeStr(s) => logger.write_string("ChangeStr(\{s})")
    ChangeNum(n) => logger.write_string("ChangeNum(\{n})")
    Dismiss => logger.write_string("Dismiss")
    KeyDown(k) => logger.write_string("KeyDown(\{k})")
  }
}

///|
/// Backend-agnostic capability table implemented by macOS AppKit, Linux GTK4, JS/Web, or MockNativeHost.
pub struct HostOps[Node] {
  root_node : () -> Node
  create_node : (@UiNative.NativeKind) -> Node
  insert_before : (Node, Node, Node?) -> Unit
  detach_node : (Node) -> Unit
  destroy_node : (Node) -> Unit
  set_prop : (Node, NativeProp) -> Unit
  set_listener : (Node, ((NativeEvent) -> Unit)?) -> Unit
  run_host_effect : (String, Node?, String) -> String
  set_window_title : (String) -> Unit
  schedule_flush : ((() -> Unit) -> Unit)?
  commit : () -> Unit
}

///|
/// Construct a `HostOps[Node]` capability table with optional defaults for effects, title, scheduling, and commit.
pub fn[Node] HostOps::make(
  root_node~ : () -> Node,
  create_node~ : (@UiNative.NativeKind) -> Node,
  insert_before~ : (Node, Node, Node?) -> Unit,
  detach_node~ : (Node) -> Unit,
  destroy_node~ : (Node) -> Unit,
  set_prop~ : (Node, NativeProp) -> Unit,
  set_listener~ : (Node, ((NativeEvent) -> Unit)?) -> Unit,
  run_host_effect? : (String, Node?, String) -> String,
  set_window_title? : (String) -> Unit,
  schedule_flush? : (() -> Unit) -> Unit,
  commit? : () -> Unit,
) -> HostOps[Node] {
  {
    root_node,
    create_node,
    insert_before,
    detach_node,
    destroy_node,
    set_prop,
    set_listener,
    run_host_effect: run_host_effect.unwrap_or(fn(_kind, _node, _arg) { "" }),
    set_window_title: set_window_title.unwrap_or(fn(_title) { () }),
    schedule_flush,
    commit: commit.unwrap_or(fn() { () }),
  }
}

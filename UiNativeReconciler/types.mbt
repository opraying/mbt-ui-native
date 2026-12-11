/// - **Overlay**: data-only — Typed property/event/host-ops bridge between `@Ui.ViewNode` and `@UiHostCore` (`NativeProp`, `NativeEvent`, `MotionOps`, `CustomViewSpec`, `HostOps`, and lossless converters).

///|
pub type NativeEvent = @UiHostCore.HostEvent

///|
pub type MotionOps[Node] = @UiHostCore.HostMotionOps[Node]

///|
pub using @UiHostCore {
  TRACKED_STATE_HOVERED,
  TRACKED_STATE_PRESSED,
  TRACKED_STATE_FOCUSED,
  dyn_prop_key,
}

///|
/// Strongly-typed host property dispatched across `ReconcilerHost::set_prop`.
#derive(Eq, Debug)
pub(all) enum NativeProp {
  Padding(@UiNative.Insets)
  Spacing(Double)
  Grow(Bool)
  FlexGrow(Double)
  FlexShrink(Double)
  FillCross(Bool)
  Align(@UiNative.Align)
  Justify(@UiNative.Justify)
  Wrap(@UiNative.WrapMode)
  Width(Double)
  Height(Double)
  MinWidth(Double)
  MaxWidth(Double)
  MinHeight(Double)
  MaxHeight(Double)
  GridColumns(Array[@UiNative.GridTrack])
  GridRows(Array[@UiNative.GridTrack])
  RowGap(Double)
  ColumnGap(Double)
  TitlebarSafeArea(Bool)
  Vertical(Bool)
  Horizontal(Bool)
  Sticky(Bool)
  ScrollOffsetX(Double)
  ScrollOffsetY(Double)
  ClassName(String)
  Chrome(@FabricStyle.ChromeMode)
  Surface(@UiNative.SurfaceToken)
  CornerRadius(Double)
  Border(Bool)
  Variant(String)
  Opacity(Double)
  TranslateX(Double)
  TranslateY(Double)
  ScaleX(Double)
  ScaleY(Double)
  TextRole(@UiNative.TextRole)
  FontSize(Double)
  FontWeight(@UiNative.FontWeight)
  Color(@UiNative.ColorToken)
  Selectable(Bool)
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
  ImageSource(@UiNative.ImageSource)
  ImageFit(@UiNative.ImageFit)
  Items(Array[(String, String)])
  Open(Bool)
  AnchorWidth(Double)
  PanEnabled(Bool)
  PanThreshold(Double)
  PanAxis(@UiNative.PanAxis)
  PanCapture(Bool)
  PanCancelable(Bool)
  HoverEnabled(Bool)
  PressedSurface(@UiNative.SurfaceToken)
  HoverSurface(@UiNative.SurfaceToken)
  PressedOpacity(Double)
  Disabled(Bool)
  TestId(String)
  Tooltip(String)
  CustomProp(String, @Ui.PropValue)
}

///|
/// Convert `@Ui.PropValue` to `@UiHostCore.HostPropValue`.
pub fn to_host_prop_value(v : @Ui.PropValue) -> @UiHostCore.HostPropValue {
  match v {
    Str(s) => Str(s)
    Num(n) => Num(n)
    Bool(b) => Bool(b)
    Bytes(bs) => Bytes(bs)
  }
}

///|
/// Convert `@UiHostCore.HostPropValue` to `@Ui.PropValue`.
pub fn from_host_prop_value(v : @UiHostCore.HostPropValue) -> @Ui.PropValue {
  match v {
    Str(s) => Str(s)
    Num(n) => Num(n)
    Bool(b) => Bool(b)
    Bytes(bs) => Bytes(bs)
  }
}

///|
/// Convert `NativeProp` into `@UiHostCore.HostProp`.
pub fn to_host_prop(prop : NativeProp) -> @UiHostCore.HostProp {
  match prop {
    Padding(i) => Padding(i)
    Spacing(v) => Spacing(v)
    Grow(v) => Grow(v)
    FlexGrow(v) => FlexGrow(v)
    FlexShrink(v) => FlexShrink(v)
    FillCross(v) => FillCross(v)
    Align(v) => Align(v)
    Justify(v) => Justify(v)
    Wrap(v) => Wrap(v)
    Width(v) => Width(v)
    Height(v) => Height(v)
    MinWidth(v) => MinWidth(v)
    MaxWidth(v) => MaxWidth(v)
    MinHeight(v) => MinHeight(v)
    MaxHeight(v) => MaxHeight(v)
    GridColumns(v) => GridColumns(v)
    GridRows(v) => GridRows(v)
    RowGap(v) => RowGap(v)
    ColumnGap(v) => ColumnGap(v)
    TitlebarSafeArea(v) => TitlebarSafeArea(v)
    Vertical(v) => Vertical(v)
    Horizontal(v) => Horizontal(v)
    Sticky(v) => Sticky(v)
    ScrollOffsetX(v) => ScrollOffsetX(v)
    ScrollOffsetY(v) => ScrollOffsetY(v)
    ClassName(v) => ClassName(v)
    Chrome(v) => Chrome(v)
    Surface(v) => Surface(v)
    CornerRadius(v) => CornerRadius(v)
    Border(v) => Border(v)
    Variant(v) => Variant(v)
    Opacity(v) => Opacity(v)
    TranslateX(v) => TranslateX(v)
    TranslateY(v) => TranslateY(v)
    ScaleX(v) => ScaleX(v)
    ScaleY(v) => ScaleY(v)
    TextRole(v) => TextRole(v)
    FontSize(v) => FontSize(v)
    FontWeight(v) => FontWeight(v)
    Color(v) => Color(v)
    Selectable(v) => Selectable(v)
    Text(v) => Text(v)
    Title(v) => Title(v)
    Value(v) => Value(v)
    NumValue(v) => NumValue(v)
    Checked(v) => Checked(v)
    Selected(v) => Selected(v)
    Min(v) => Min(v)
    Max(v) => Max(v)
    Step(v) => Step(v)
    Indeterminate(v) => Indeterminate(v)
    Placeholder(v) => Placeholder(v)
    Symbol(v) => Symbol(v)
    ImageSource(v) => ImageSource(v)
    ImageFit(v) => ImageFit(v)
    Items(v) => Items(v)
    Open(v) => Open(v)
    AnchorWidth(v) => AnchorWidth(v)
    PanEnabled(v) => PanEnabled(v)
    PanThreshold(v) => PanThreshold(v)
    PanAxis(v) => PanAxis(v)
    PanCapture(v) => PanCapture(v)
    PanCancelable(v) => PanCancelable(v)
    HoverEnabled(v) => HoverEnabled(v)
    PressedSurface(v) => PressedSurface(v)
    HoverSurface(v) => HoverSurface(v)
    PressedOpacity(v) => PressedOpacity(v)
    Disabled(v) => Disabled(v)
    TestId(v) => TestId(v)
    Tooltip(v) => Tooltip(v)
    CustomProp(k, v) => CustomProp(k, to_host_prop_value(v))
  }
}

///|
/// Convert `@UiHostCore.HostProp` into `NativeProp`.
pub fn from_host_prop(prop : @UiHostCore.HostProp) -> NativeProp {
  match prop {
    Padding(i) => Padding(i)
    Spacing(v) => Spacing(v)
    Grow(v) => Grow(v)
    FlexGrow(v) => FlexGrow(v)
    FlexShrink(v) => FlexShrink(v)
    FillCross(v) => FillCross(v)
    Align(v) => Align(v)
    Justify(v) => Justify(v)
    Wrap(v) => Wrap(v)
    Width(v) => Width(v)
    Height(v) => Height(v)
    MinWidth(v) => MinWidth(v)
    MaxWidth(v) => MaxWidth(v)
    MinHeight(v) => MinHeight(v)
    MaxHeight(v) => MaxHeight(v)
    GridColumns(v) => GridColumns(v)
    GridRows(v) => GridRows(v)
    RowGap(v) => RowGap(v)
    ColumnGap(v) => ColumnGap(v)
    TitlebarSafeArea(v) => TitlebarSafeArea(v)
    Vertical(v) => Vertical(v)
    Horizontal(v) => Horizontal(v)
    Sticky(v) => Sticky(v)
    ScrollOffsetX(v) => ScrollOffsetX(v)
    ScrollOffsetY(v) => ScrollOffsetY(v)
    ClassName(v) => ClassName(v)
    Chrome(v) => Chrome(v)
    Surface(v) => Surface(v)
    CornerRadius(v) => CornerRadius(v)
    Border(v) => Border(v)
    Variant(v) => Variant(v)
    Opacity(v) => Opacity(v)
    TranslateX(v) => TranslateX(v)
    TranslateY(v) => TranslateY(v)
    ScaleX(v) => ScaleX(v)
    ScaleY(v) => ScaleY(v)
    TextRole(v) => TextRole(v)
    FontSize(v) => FontSize(v)
    FontWeight(v) => FontWeight(v)
    Color(v) => Color(v)
    Selectable(v) => Selectable(v)
    Text(v) => Text(v)
    Title(v) => Title(v)
    Value(v) => Value(v)
    NumValue(v) => NumValue(v)
    Checked(v) => Checked(v)
    Selected(v) => Selected(v)
    Min(v) => Min(v)
    Max(v) => Max(v)
    Step(v) => Step(v)
    Indeterminate(v) => Indeterminate(v)
    Placeholder(v) => Placeholder(v)
    Symbol(v) => Symbol(v)
    ImageSource(v) => ImageSource(v)
    ImageFit(v) => ImageFit(v)
    Items(v) => Items(v)
    Open(v) => Open(v)
    AnchorWidth(v) => AnchorWidth(v)
    PanEnabled(v) => PanEnabled(v)
    PanThreshold(v) => PanThreshold(v)
    PanAxis(v) => PanAxis(v)
    PanCapture(v) => PanCapture(v)
    PanCancelable(v) => PanCancelable(v)
    HoverEnabled(v) => HoverEnabled(v)
    PressedSurface(v) => PressedSurface(v)
    HoverSurface(v) => HoverSurface(v)
    PressedOpacity(v) => PressedOpacity(v)
    Disabled(v) => Disabled(v)
    TestId(v) => TestId(v)
    Tooltip(v) => Tooltip(v)
    CustomProp(k, v) => CustomProp(k, from_host_prop_value(v))
  }
}

///|
pub impl Show for NativeProp with fn output(self, logger) {
  Show::output(to_host_prop(self), logger)
}

///|
/// Canonical property identifier for diffing/removal inside `@Reconciler.LiveTree`.
pub fn NativeProp::key(self : NativeProp) -> String {
  match self {
    Padding(_) => "padding"
    Spacing(_) => "spacing"
    Grow(_) => "grow"
    FlexGrow(_) => "flex_grow"
    FlexShrink(_) => "flex_shrink"
    FillCross(_) => "fill_cross"
    Align(_) => "align"
    Justify(_) => "justify"
    Wrap(_) => "wrap"
    Width(_) => "width"
    Height(_) => "height"
    MinWidth(_) => "min_width"
    MaxWidth(_) => "max_width"
    MinHeight(_) => "min_height"
    MaxHeight(_) => "max_height"
    GridColumns(_) => "grid_columns"
    GridRows(_) => "grid_rows"
    RowGap(_) => "row_gap"
    ColumnGap(_) => "column_gap"
    TitlebarSafeArea(_) => "titlebar_safe_area"
    Vertical(_) => "vertical"
    Horizontal(_) => "horizontal"
    Sticky(_) => "sticky"
    ScrollOffsetX(_) => "scroll_offset_x"
    ScrollOffsetY(_) => "scroll_offset_y"
    ClassName(_) => "class"
    Chrome(_) => "chrome"
    Surface(_) => "surface"
    CornerRadius(_) => "corner_radius"
    Border(_) => "border"
    Variant(_) => "variant"
    Opacity(_) => "opacity"
    TranslateX(_) => "translate_x"
    TranslateY(_) => "translate_y"
    ScaleX(_) => "scale_x"
    ScaleY(_) => "scale_y"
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
    ImageSource(_) => "image_source"
    ImageFit(_) => "image_fit"
    Items(_) => "items"
    Open(_) => "open"
    AnchorWidth(_) => "anchor_width"
    PanEnabled(_) => "pan_enabled"
    PanThreshold(_) => "pan_threshold"
    PanAxis(_) => "pan_axis"
    PanCapture(_) => "pan_capture"
    PanCancelable(_) => "pan_cancelable"
    HoverEnabled(_) => "hover_enabled"
    PressedSurface(_) => "pressed_surface"
    HoverSurface(_) => "hover_surface"
    PressedOpacity(_) => "pressed_opacity"
    Disabled(_) => "disabled"
    TestId(_) => "testid"
    Tooltip(_) => "tooltip"
    CustomProp(k, _) => "custom:" + k
  }
}

///|
fn decode_native_prop(key : String, raw : @Ui.PropValue) -> NativeProp? {
  @UiHostCore.decode_host_prop(key, to_host_prop_value(raw)).map(from_host_prop)
}

///|
fn decode_native_dyn_prop(attr_key : String, raw : String) -> NativeProp? {
  @UiHostCore.decode_host_dyn_prop(attr_key, raw).map(from_host_prop)
}

///|
/// Host registration descriptor for user-defined native widgets (`@effect/ui-native/Native.defineView`).
pub struct CustomViewSpec[Node] {
  create : () -> Node
  attach : ((Node, (@UiHostCore.HostEvent) -> Unit) -> Unit)?
  set_prop : (Node, NativeProp) -> Unit
  unset_prop : ((Node, String) -> Unit)?
  measure_leaf : (Node, Double?, Double?) -> (Double, Double)
  set_frame : (Node, Double, Double, Double, Double) -> Unit
  on_event : ((Node, NativeEvent) -> Unit)?
  run_command : ((Node, String, @UiHostCore.HostPropValue) -> Result[
    @UiHostCore.HostPropValue,
    String,
  ])?
  destroy : (Node) -> Unit
}

///|
/// Construct a `CustomViewSpec[Node]` with optional defaults for props, sizing, frame placement, events, and disposal.
pub fn[Node] CustomViewSpec::make(
  create~ : () -> Node,
  attach? : (Node, (@UiHostCore.HostEvent) -> Unit) -> Unit,
  set_prop? : (Node, NativeProp) -> Unit,
  unset_prop? : (Node, String) -> Unit,
  measure_leaf? : (Node, Double?, Double?) -> (Double, Double),
  set_frame? : (Node, Double, Double, Double, Double) -> Unit,
  on_event? : (Node, NativeEvent) -> Unit,
  run_command? : (Node, String, @UiHostCore.HostPropValue) -> Result[
    @UiHostCore.HostPropValue,
    String,
  ],
  destroy? : (Node) -> Unit,
) -> CustomViewSpec[Node] {
  {
    create,
    attach,
    set_prop: set_prop.unwrap_or(fn(_n, _p) { () }),
    unset_prop,
    measure_leaf: measure_leaf.unwrap_or(fn(_n, _w, _h) { (0.0, 0.0) }),
    set_frame: set_frame.unwrap_or(fn(_n, _x, _y, _w, _h) { () }),
    on_event,
    run_command,
    destroy: destroy.unwrap_or(fn(_n) { () }),
  }
}

///|
/// Convert `CustomViewSpec[Node]` to `@UiHostCore.HostCustomViewSpec[Node]`.
pub fn[Node] to_host_custom_view(
  spec : CustomViewSpec[Node],
) -> @UiHostCore.HostCustomViewSpec[Node] {
  @UiHostCore.HostCustomViewSpec::make(
    create=spec.create,
    attach?=spec.attach,
    set_prop=fn(n, p) { (spec.set_prop)(n, from_host_prop(p)) },
    unset_prop?=spec.unset_prop,
    measure_leaf=spec.measure_leaf,
    set_frame=spec.set_frame,
    on_event?=spec.on_event,
    run_command?=spec.run_command,
    destroy=spec.destroy,
  )
}

///|
/// Convert `@UiHostCore.HostCustomViewSpec[Node]` to `CustomViewSpec[Node]`.
pub fn[Node] from_host_custom_view(
  spec : @UiHostCore.HostCustomViewSpec[Node],
) -> CustomViewSpec[Node] {
  CustomViewSpec::make(
    create=spec.create,
    attach?=spec.attach,
    set_prop=fn(n, p) { (spec.set_prop)(n, to_host_prop(p)) },
    unset_prop?=spec.unset_prop,
    measure_leaf=spec.measure_leaf,
    set_frame=spec.set_frame,
    on_event?=spec.on_event,
    run_command?=spec.run_command,
    destroy=spec.destroy,
  )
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
  schedule_frame : (((Double) -> Unit) -> Unit)?
  commit : () -> Unit
  engine_layout : Bool
  viewport_size : () -> (Double, Double, Double)
  titlebar_safe_insets : () -> @UiNative.Insets
  measure_leaf : (Node, Double?, Double?) -> (Double, Double)
  /// First text baseline of a measured leaf, as an offset from the top of its
  /// border box (CSS `align-items: baseline`). `None` = synthesize from the box.
  leaf_baseline : (Node) -> Double?
  set_frame : (Node, Double, Double, Double, Double) -> Unit
  set_scroll_content_size : (Node, Double, Double) -> Unit
  set_scroll_offset : (Node, Double, Double) -> Unit
  bring_to_front : (Node, Node) -> Unit
  set_popover_frame : (Node, Double, Double) -> Unit
  apply_visuals : (Node, @FabricStyle.NodeVisuals, @FabricStyle.VisualPatch) -> Unit
  apply_layout : (Node, @Taffy.LayoutStyle?) -> Unit
  set_tracked_states : (Node, UInt32) -> Unit
  custom_views : Map[String, CustomViewSpec[Node]]
  motion : MotionOps[Node]?
}

///|
/// Construct a `HostOps[Node]` capability table with optional defaults for effects, title, scheduling, layout engine, frame ticker, custom views, and commit.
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
  schedule_frame? : ((Double) -> Unit) -> Unit,
  commit? : () -> Unit,
  engine_layout~ : Bool = false,
  viewport_size? : () -> (Double, Double, Double),
  titlebar_safe_insets? : () -> @UiNative.Insets,
  measure_leaf? : (Node, Double?, Double?) -> (Double, Double),
  leaf_baseline? : (Node) -> Double?,
  set_frame? : (Node, Double, Double, Double, Double) -> Unit,
  set_scroll_content_size? : (Node, Double, Double) -> Unit,
  set_scroll_offset? : (Node, Double, Double) -> Unit,
  bring_to_front? : (Node, Node) -> Unit,
  set_popover_frame? : (Node, Double, Double) -> Unit,
  apply_visuals? : (Node, @FabricStyle.NodeVisuals, @FabricStyle.VisualPatch) -> Unit,
  apply_layout? : (Node, @Taffy.LayoutStyle?) -> Unit,
  set_tracked_states? : (Node, UInt32) -> Unit,
  custom_views? : Map[String, CustomViewSpec[Node]],
  motion? : MotionOps[Node],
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
    schedule_frame,
    commit: commit.unwrap_or(fn() { () }),
    engine_layout,
    viewport_size: viewport_size.unwrap_or(fn() { (1280.0, 820.0, 1.0) }),
    titlebar_safe_insets: titlebar_safe_insets.unwrap_or(fn() {
      @UiNative.Insets::zero()
    }),
    measure_leaf: measure_leaf.unwrap_or(fn(_node, _w, _h) { (0.0, 0.0) }),
    leaf_baseline: leaf_baseline.unwrap_or(fn(_node) { None }),
    set_frame: set_frame.unwrap_or(fn(_node, _x, _y, _w, _h) { () }),
    set_scroll_content_size: set_scroll_content_size.unwrap_or(fn(
      _node,
      _w,
      _h,
    ) {
      ()
    }),
    set_scroll_offset: set_scroll_offset.unwrap_or(fn(_node, _x, _y) { () }),
    bring_to_front: bring_to_front.unwrap_or(fn(_parent, _child) { () }),
    set_popover_frame: set_popover_frame.unwrap_or(fn(_node, _w, _h) { () }),
    apply_visuals: apply_visuals.unwrap_or(fn(_node, _vis, _patch) { () }),
    apply_layout: apply_layout.unwrap_or(fn(_node, _layout) { () }),
    set_tracked_states: set_tracked_states.unwrap_or(fn(_node, _mask) { () }),
    custom_views: custom_views.unwrap_or(Map([])),
    motion,
  }
}

///|
/// Register a custom native widget implementation for `NativeKind::Custom(name)` directly on `HostOps`.
pub fn[Node] HostOps::define_view(
  self : HostOps[Node],
  name : String,
  spec : CustomViewSpec[Node],
) -> Unit {
  self.custom_views[name] = spec
}

///|
/// Convert `HostOps[Node]` to `@UiHostCore.HostOps[Node]`.
pub fn[Node] to_host_ops(host : HostOps[Node]) -> @UiHostCore.HostOps[Node] {
  let cv : Map[String, @UiHostCore.HostCustomViewSpec[Node]] = Map([])
  host.custom_views.each(fn(k, spec) { cv[k] = to_host_custom_view(spec) })
  @UiHostCore.HostOps::make(
    root_node=host.root_node,
    create_node=host.create_node,
    insert_before=host.insert_before,
    detach_node=host.detach_node,
    destroy_node=host.destroy_node,
    set_prop=fn(n, p) { (host.set_prop)(n, from_host_prop(p)) },
    set_listener=host.set_listener,
    run_host_effect=host.run_host_effect,
    set_window_title=host.set_window_title,
    schedule_flush?=host.schedule_flush,
    schedule_frame?=host.schedule_frame,
    commit=host.commit,
    engine_layout=host.engine_layout,
    viewport_size=host.viewport_size,
    titlebar_safe_insets=host.titlebar_safe_insets,
    measure_leaf=host.measure_leaf,
    leaf_baseline=host.leaf_baseline,
    set_frame=host.set_frame,
    set_scroll_content_size=host.set_scroll_content_size,
    set_scroll_offset=host.set_scroll_offset,
    bring_to_front=host.bring_to_front,
    set_popover_frame=host.set_popover_frame,
    apply_visuals=host.apply_visuals,
    apply_layout=host.apply_layout,
    set_tracked_states=host.set_tracked_states,
    custom_views=cv,
    motion?=host.motion,
  )
}

///|
/// Wrap `@UiHostCore.HostOps[Node]` as `HostOps[Node]`.
pub fn[Node] from_host_ops(host : @UiHostCore.HostOps[Node]) -> HostOps[Node] {
  let cv : Map[String, CustomViewSpec[Node]] = Map([])
  host.custom_views.each(fn(k, spec) { cv[k] = from_host_custom_view(spec) })
  HostOps::make(
    root_node=host.root_node,
    create_node=host.create_node,
    insert_before=host.insert_before,
    detach_node=host.detach_node,
    destroy_node=host.destroy_node,
    set_prop=fn(n, p) { (host.set_prop)(n, to_host_prop(p)) },
    set_listener=host.set_listener,
    run_host_effect=host.run_host_effect,
    set_window_title=host.set_window_title,
    schedule_flush?=host.schedule_flush,
    schedule_frame?=host.schedule_frame,
    commit=host.commit,
    engine_layout=host.engine_layout,
    viewport_size=host.viewport_size,
    titlebar_safe_insets=host.titlebar_safe_insets,
    measure_leaf=host.measure_leaf,
    leaf_baseline=host.leaf_baseline,
    set_frame=host.set_frame,
    set_scroll_content_size=host.set_scroll_content_size,
    set_scroll_offset=host.set_scroll_offset,
    bring_to_front=host.bring_to_front,
    set_popover_frame=host.set_popover_frame,
    apply_visuals=host.apply_visuals,
    apply_layout=host.apply_layout,
    set_tracked_states=host.set_tracked_states,
    custom_views=cv,
    motion?=host.motion,
  )
}

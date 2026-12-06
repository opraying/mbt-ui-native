///|
/// Typed property applied to a native host widget by `UiNativeReconciler`.
#derive(Eq, Debug)
pub(all) enum NativeProp {
  // Layout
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
  // Surface, chrome & animation transforms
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
  // Typography & color
  TextRole(@UiNative.TextRole)
  FontSize(Double)
  FontWeight(@UiNative.FontWeight)
  Color(@UiNative.ColorToken)
  Selectable(Bool)
  // Content, image & controlled values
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
  // Popover
  Open(Bool)
  AnchorWidth(Double)
  // Gestures & Pressable states
  PanEnabled(Bool)
  PanThreshold(Double)
  PanAxis(@UiNative.PanAxis)
  PanCapture(Bool)
  PanCancelable(Bool)
  HoverEnabled(Bool)
  PressedSurface(@UiNative.SurfaceToken)
  HoverSurface(@UiNative.SurfaceToken)
  PressedOpacity(Double)
  // State, metadata & custom views
  Disabled(Bool)
  TestId(String)
  Tooltip(String)
  CustomProp(String, @Ui.PropValue)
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
    FlexGrow(v) => logger.write_string("FlexGrow(\{v})")
    FlexShrink(v) => logger.write_string("FlexShrink(\{v})")
    FillCross(v) => logger.write_string("FillCross(\{v})")
    Align(v) => {
      logger.write_string("Align(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    Justify(v) => {
      logger.write_string("Justify(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    Wrap(v) => {
      logger.write_string("Wrap(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    Width(v) => logger.write_string("Width(\{v})")
    Height(v) => logger.write_string("Height(\{v})")
    MinWidth(v) => logger.write_string("MinWidth(\{v})")
    MaxWidth(v) => logger.write_string("MaxWidth(\{v})")
    MinHeight(v) => logger.write_string("MinHeight(\{v})")
    MaxHeight(v) => logger.write_string("MaxHeight(\{v})")
    GridColumns(v) => logger.write_string("GridColumns(len=\{v.length()})")
    GridRows(v) => logger.write_string("GridRows(len=\{v.length()})")
    RowGap(v) => logger.write_string("RowGap(\{v})")
    ColumnGap(v) => logger.write_string("ColumnGap(\{v})")
    TitlebarSafeArea(v) => logger.write_string("TitlebarSafeArea(\{v})")
    Vertical(v) => logger.write_string("Vertical(\{v})")
    Horizontal(v) => logger.write_string("Horizontal(\{v})")
    Sticky(v) => logger.write_string("Sticky(\{v})")
    ScrollOffsetX(v) => logger.write_string("ScrollOffsetX(\{v})")
    ScrollOffsetY(v) => logger.write_string("ScrollOffsetY(\{v})")
    ClassName(v) => logger.write_string("ClassName(\{v})")
    Chrome(v) =>
      logger.write_string("Chrome(\{@UiNative.encode_chrome_mode(v)})")
    Surface(v) => {
      logger.write_string("Surface(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    CornerRadius(v) => logger.write_string("CornerRadius(\{v})")
    Border(v) => logger.write_string("Border(\{v})")
    Variant(v) => logger.write_string("Variant(\{v})")
    Opacity(v) => logger.write_string("Opacity(\{v})")
    TranslateX(v) => logger.write_string("TranslateX(\{v})")
    TranslateY(v) => logger.write_string("TranslateY(\{v})")
    ScaleX(v) => logger.write_string("ScaleX(\{v})")
    ScaleY(v) => logger.write_string("ScaleY(\{v})")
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
    ImageSource(v) => {
      logger.write_string("ImageSource(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    ImageFit(v) => {
      logger.write_string("ImageFit(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    Items(v) => logger.write_string("Items(len=\{v.length()})")
    Open(v) => logger.write_string("Open(\{v})")
    AnchorWidth(v) => logger.write_string("AnchorWidth(\{v})")
    PanEnabled(v) => logger.write_string("PanEnabled(\{v})")
    PanThreshold(v) => logger.write_string("PanThreshold(\{v})")
    PanAxis(v) => {
      logger.write_string("PanAxis(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    PanCapture(v) => logger.write_string("PanCapture(\{v})")
    PanCancelable(v) => logger.write_string("PanCancelable(\{v})")
    HoverEnabled(v) => logger.write_string("HoverEnabled(\{v})")
    PressedSurface(v) => {
      logger.write_string("PressedSurface(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    HoverSurface(v) => {
      logger.write_string("HoverSurface(")
      Show::output(v, logger)
      logger.write_string(")")
    }
    PressedOpacity(v) => logger.write_string("PressedOpacity(\{v})")
    Disabled(v) => logger.write_string("Disabled(\{v})")
    TestId(v) => logger.write_string("TestId(\{v})")
    Tooltip(v) => logger.write_string("Tooltip(\{v})")
    CustomProp(k, _) => logger.write_string("CustomProp(\{k})")
  }
}

///|
/// Canonical slot key identifying a `NativeProp` variant for diffing and inspection.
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
fn default_reset_prop(key : String) -> NativeProp? {
  match key {
    "padding" => Some(Padding(@UiNative.Insets::zero()))
    "spacing" => Some(Spacing(0.0))
    "grow" => Some(Grow(false))
    "flex_grow" => Some(FlexGrow(0.0))
    "flex_shrink" => Some(FlexShrink(0.0))
    "fill_cross" => Some(FillCross(false))
    "align" => Some(Align(@UiNative.Align::Start))
    "justify" => Some(Justify(@UiNative.Justify::Start))
    "wrap" => Some(Wrap(@UiNative.WrapMode::NoWrap))
    "width" => Some(Width(0.0))
    "height" => Some(Height(0.0))
    "min_width" => Some(MinWidth(0.0))
    "max_width" => Some(MaxWidth(0.0))
    "min_height" => Some(MinHeight(0.0))
    "max_height" => Some(MaxHeight(0.0))
    "grid_columns" => Some(GridColumns([]))
    "grid_rows" => Some(GridRows([]))
    "row_gap" => Some(RowGap(0.0))
    "column_gap" => Some(ColumnGap(0.0))
    "titlebar_safe_area" => Some(TitlebarSafeArea(false))
    "vertical" => Some(Vertical(false))
    "horizontal" => Some(Horizontal(false))
    "sticky" => Some(Sticky(false))
    "scroll_offset_x" => Some(ScrollOffsetX(0.0))
    "scroll_offset_y" => Some(ScrollOffsetY(0.0))
    "class" => Some(ClassName(""))
    "chrome" => Some(Chrome(@FabricStyle.ChromeMode::Styled))
    "surface" => Some(Surface(@UiNative.SurfaceToken::None))
    "corner_radius" => Some(CornerRadius(0.0))
    "border" => Some(Border(false))
    "variant" => Some(Variant(""))
    "opacity" => Some(Opacity(1.0))
    "translate_x" => Some(TranslateX(0.0))
    "translate_y" => Some(TranslateY(0.0))
    "scale_x" => Some(ScaleX(1.0))
    "scale_y" => Some(ScaleY(1.0))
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
    "image_source" => Some(ImageSource(@UiNative.ImageSource::FilePath("")))
    "image_fit" => Some(ImageFit(@UiNative.ImageFit::Contain))
    "items" => Some(Items([]))
    "open" => Some(Open(false))
    "anchor_width" => Some(AnchorWidth(0.0))
    "pan_enabled" => Some(PanEnabled(false))
    "pan_threshold" => Some(PanThreshold(10.0))
    "pan_axis" => Some(PanAxis(@UiNative.PanAxis::Any))
    "pan_capture" => Some(PanCapture(false))
    "pan_cancelable" => Some(PanCancelable(true))
    "hover_enabled" => Some(HoverEnabled(false))
    "pressed_surface" => Some(PressedSurface(@UiNative.SurfaceToken::None))
    "hover_surface" => Some(HoverSurface(@UiNative.SurfaceToken::None))
    "pressed_opacity" => Some(PressedOpacity(1.0))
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
    ("flex_grow", Num(n)) => Some(FlexGrow(n))
    ("flex_shrink", Num(n)) => Some(FlexShrink(n))
    ("fill_cross", Bool(b)) => Some(FillCross(b))
    ("align", Str(s)) =>
      match @UiNative.Align::from_token(s) {
        Some(a) => Some(Align(a))
        None => None
      }
    ("justify", Str(s)) =>
      match @UiNative.Justify::from_token(s) {
        Some(j) => Some(Justify(j))
        None => None
      }
    ("wrap", Str(s)) =>
      match @UiNative.WrapMode::from_token(s) {
        Some(w) => Some(Wrap(w))
        None => None
      }
    ("width", Num(n)) => Some(Width(n))
    ("height", Num(n)) => Some(Height(n))
    ("min_width", Num(n)) => Some(MinWidth(n))
    ("max_width", Num(n)) => Some(MaxWidth(n))
    ("min_height", Num(n)) => Some(MinHeight(n))
    ("max_height", Num(n)) => Some(MaxHeight(n))
    ("grid_columns", Str(s)) =>
      Some(GridColumns(@UiNative.decode_grid_tracks(s)))
    ("grid_rows", Str(s)) => Some(GridRows(@UiNative.decode_grid_tracks(s)))
    ("row_gap", Num(n)) => Some(RowGap(n))
    ("column_gap", Num(n)) => Some(ColumnGap(n))
    ("titlebar_safe_area", Bool(b)) => Some(TitlebarSafeArea(b))
    ("vertical", Bool(b)) => Some(Vertical(b))
    ("horizontal", Bool(b)) => Some(Horizontal(b))
    ("sticky", Bool(b)) => Some(Sticky(b))
    ("scroll_offset_x", Num(n)) => Some(ScrollOffsetX(n))
    ("scroll_offset_y", Num(n)) => Some(ScrollOffsetY(n))
    ("class", Str(s)) => Some(ClassName(s))
    ("chrome", Str(s)) =>
      match @UiNative.decode_chrome_mode(s) {
        Some(m) => Some(Chrome(m))
        None => None
      }
    ("surface", Str(s)) =>
      match @UiNative.SurfaceToken::from_token(s) {
        Some(tok) => Some(Surface(tok))
        None => None
      }
    ("corner_radius", Num(n)) => Some(CornerRadius(n))
    ("border", Bool(b)) => Some(Border(b))
    ("variant", Str(s)) => Some(Variant(s))
    ("opacity", Num(n)) => Some(Opacity(n))
    ("translate_x", Num(n)) => Some(TranslateX(n))
    ("translate_y", Num(n)) => Some(TranslateY(n))
    ("scale_x", Num(n)) => Some(ScaleX(n))
    ("scale_y", Num(n)) => Some(ScaleY(n))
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
    ("image_source", Str(s)) =>
      match @UiNative.ImageSource::from_wire(s) {
        Some(src) => Some(ImageSource(src))
        None => None
      }
    ("image_fit", Str(s)) =>
      match @UiNative.ImageFit::from_token(s) {
        Some(f) => Some(ImageFit(f))
        None => None
      }
    ("items", Str(s)) => Some(Items(@UiNative.decode_items(s)))
    ("open", Bool(b)) => Some(Open(b))
    ("anchor_width", Num(n)) => Some(AnchorWidth(n))
    ("pan_enabled", Bool(b)) => Some(PanEnabled(b))
    ("pan_threshold", Num(n)) => Some(PanThreshold(n))
    ("pan_axis", Str(s)) =>
      match @UiNative.PanAxis::from_token(s) {
        Some(a) => Some(PanAxis(a))
        None => None
      }
    ("pan_capture", Bool(b)) => Some(PanCapture(b))
    ("pan_cancelable", Bool(b)) => Some(PanCancelable(b))
    ("hover_enabled", Bool(b)) => Some(HoverEnabled(b))
    ("pressed_surface", Str(s)) =>
      match @UiNative.SurfaceToken::from_token(s) {
        Some(tok) => Some(PressedSurface(tok))
        None => None
      }
    ("hover_surface", Str(s)) =>
      match @UiNative.SurfaceToken::from_token(s) {
        Some(tok) => Some(HoverSurface(tok))
        None => None
      }
    ("pressed_opacity", Num(n)) => Some(PressedOpacity(n))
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
    "ui_prop:flex_grow" => Some("flex_grow")
    "ui_prop:flex_shrink" => Some("flex_shrink")
    "ui_prop:fill_cross" => Some("fill_cross")
    "ui_prop:align" => Some("align")
    "ui_prop:justify" => Some("justify")
    "ui_prop:wrap" => Some("wrap")
    "ui_prop:width" => Some("width")
    "ui_prop:height" => Some("height")
    "ui_prop:min_width" => Some("min_width")
    "ui_prop:max_width" => Some("max_width")
    "ui_prop:min_height" => Some("min_height")
    "ui_prop:max_height" => Some("max_height")
    "ui_prop:grid_columns" => Some("grid_columns")
    "ui_prop:grid_rows" => Some("grid_rows")
    "ui_prop:row_gap" => Some("row_gap")
    "ui_prop:column_gap" => Some("column_gap")
    "ui_prop:titlebar_safe_area" => Some("titlebar_safe_area")
    "ui_prop:vertical" => Some("vertical")
    "ui_prop:horizontal" => Some("horizontal")
    "ui_prop:sticky" => Some("sticky")
    "ui_prop:scroll_offset_x" => Some("scroll_offset_x")
    "ui_prop:scroll_offset_y" => Some("scroll_offset_y")
    "ui_prop:class" => Some("class")
    "ui_prop:chrome" => Some("chrome")
    "ui_prop:surface" => Some("surface")
    "ui_prop:corner_radius" => Some("corner_radius")
    "ui_prop:border" => Some("border")
    "ui_prop:variant" => Some("variant")
    "ui_prop:opacity" => Some("opacity")
    "ui_prop:translate_x" => Some("translate_x")
    "ui_prop:translate_y" => Some("translate_y")
    "ui_prop:scale_x" => Some("scale_x")
    "ui_prop:scale_y" => Some("scale_y")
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
    "ui_prop:image_source" => Some("image_source")
    "ui_prop:image_fit" => Some("image_fit")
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
    "ui_prop:flex_grow" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(FlexGrow(n))
        None => None
      }
    "ui_prop:flex_shrink" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(FlexShrink(n))
        None => None
      }
    "ui_prop:fill_cross" => Some(FillCross(raw == "true"))
    "ui_prop:align" =>
      match @UiNative.Align::from_token(raw) {
        Some(a) => Some(Align(a))
        None => None
      }
    "ui_prop:justify" =>
      match @UiNative.Justify::from_token(raw) {
        Some(j) => Some(Justify(j))
        None => None
      }
    "ui_prop:wrap" =>
      match @UiNative.WrapMode::from_token(raw) {
        Some(w) => Some(Wrap(w))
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
    "ui_prop:max_width" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(MaxWidth(n))
        None => None
      }
    "ui_prop:min_height" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(MinHeight(n))
        None => None
      }
    "ui_prop:max_height" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(MaxHeight(n))
        None => None
      }
    "ui_prop:grid_columns" =>
      Some(GridColumns(@UiNative.decode_grid_tracks(raw)))
    "ui_prop:grid_rows" => Some(GridRows(@UiNative.decode_grid_tracks(raw)))
    "ui_prop:row_gap" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(RowGap(n))
        None => None
      }
    "ui_prop:column_gap" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(ColumnGap(n))
        None => None
      }
    "ui_prop:titlebar_safe_area" => Some(TitlebarSafeArea(raw == "true"))
    "ui_prop:vertical" => Some(Vertical(raw == "true"))
    "ui_prop:horizontal" => Some(Horizontal(raw == "true"))
    "ui_prop:sticky" => Some(Sticky(raw == "true"))
    "ui_prop:scroll_offset_x" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(ScrollOffsetX(n))
        None => None
      }
    "ui_prop:scroll_offset_y" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(ScrollOffsetY(n))
        None => None
      }
    "ui_prop:class" => Some(ClassName(raw))
    "ui_prop:chrome" =>
      match @UiNative.decode_chrome_mode(raw) {
        Some(m) => Some(Chrome(m))
        None => None
      }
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
    "ui_prop:opacity" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(Opacity(n))
        None => None
      }
    "ui_prop:translate_x" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(TranslateX(n))
        None => None
      }
    "ui_prop:translate_y" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(TranslateY(n))
        None => None
      }
    "ui_prop:scale_x" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(ScaleX(n))
        None => None
      }
    "ui_prop:scale_y" =>
      match @UiNative.parse_double_wire(raw) {
        Some(n) => Some(ScaleY(n))
        None => None
      }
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
    "ui_prop:image_source" =>
      match @UiNative.ImageSource::from_wire(raw) {
        Some(src) => Some(ImageSource(src))
        None => None
      }
    "ui_prop:image_fit" =>
      match @UiNative.ImageFit::from_token(raw) {
        Some(f) => Some(ImageFit(f))
        None => None
      }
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
  PressIn
  PressOut
  Hover(Bool)
  Focus(Bool)
  Edit(String)
  ChangeBool(Bool)
  ChangeStr(String)
  ChangeNum(Double)
  Dismiss
  KeyDown(String)
  Scroll(Double, Double)
  Refresh
  PointerDown(Double, Double, Double)
  PointerMove(Double, Double, Double)
  PointerUp(Double, Double, Double)
  PointerCancel
  Pan(@UiNative.PanPhase, @UiNative.PanGesture)
}

///|
pub impl Show for NativeEvent with fn output(self, logger) {
  match self {
    Press => logger.write_string("Press")
    PressIn => logger.write_string("PressIn")
    PressOut => logger.write_string("PressOut")
    Hover(b) => logger.write_string("Hover(\{b})")
    Focus(b) => logger.write_string("Focus(\{b})")
    Edit(s) => logger.write_string("Edit(\{s})")
    ChangeBool(b) => logger.write_string("ChangeBool(\{b})")
    ChangeStr(s) => logger.write_string("ChangeStr(\{s})")
    ChangeNum(n) => logger.write_string("ChangeNum(\{n})")
    Dismiss => logger.write_string("Dismiss")
    KeyDown(k) => logger.write_string("KeyDown(\{k})")
    Scroll(x, y) => logger.write_string("Scroll(\{x}, \{y})")
    Refresh => logger.write_string("Refresh")
    PointerDown(x, y, t) => logger.write_string("PointerDown(\{x}, \{y}, \{t})")
    PointerMove(x, y, t) => logger.write_string("PointerMove(\{x}, \{y}, \{t})")
    PointerUp(x, y, t) => logger.write_string("PointerUp(\{x}, \{y}, \{t})")
    PointerCancel => logger.write_string("PointerCancel")
    Pan(phase, g) => logger.write_string("Pan(\{phase}, \{g})")
  }
}

///|
/// Custom native widget registration descriptor for `HostOps::define_view` (`@effect/ui-native/Native.defineView`).
pub struct CustomViewSpec[Node] {
  create : () -> Node
  set_prop : (Node, NativeProp) -> Unit
  measure_leaf : (Node, Double?, Double?) -> (Double, Double)
  set_frame : (Node, Double, Double, Double, Double) -> Unit
  on_event : ((Node, NativeEvent) -> Unit)?
  destroy : (Node) -> Unit
}

///|
/// Construct a `CustomViewSpec[Node]` for registering a custom native widget with `HostOps::define_view`.
pub fn[Node] CustomViewSpec::make(
  create~ : () -> Node,
  set_prop? : (Node, NativeProp) -> Unit,
  measure_leaf? : (Node, Double?, Double?) -> (Double, Double),
  set_frame? : (Node, Double, Double, Double, Double) -> Unit,
  on_event? : (Node, NativeEvent) -> Unit,
  destroy? : (Node) -> Unit,
) -> CustomViewSpec[Node] {
  {
    create,
    set_prop: set_prop.unwrap_or(fn(_n, _p) { () }),
    measure_leaf: measure_leaf.unwrap_or(fn(_n, _w, _h) { (0.0, 0.0) }),
    set_frame: set_frame.unwrap_or(fn(_n, _x, _y, _w, _h) { () }),
    on_event,
    destroy: destroy.unwrap_or(fn(_n) { () }),
  }
}

///|
/// Tracked pseudo-state bitmask constants re-exported for host surfaces.
pub const TRACKED_STATE_HOVERED : UInt32 = @Tailwind.TW_STATE_HOVERED

///|
pub const TRACKED_STATE_PRESSED : UInt32 = @Tailwind.TW_STATE_PRESSED

///|
pub const TRACKED_STATE_FOCUSED : UInt32 = @Tailwind.TW_STATE_FOCUSED |
  @Tailwind.TW_STATE_FOCUS_VISIBLE |
  @Tailwind.TW_STATE_FOCUS_WITHIN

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
  schedule_frame : ((() -> Unit) -> Unit)?
  commit : () -> Unit
  engine_layout : Bool
  viewport_size : () -> (Double, Double, Double)
  titlebar_safe_insets : () -> @UiNative.Insets
  measure_leaf : (Node, Double?, Double?) -> (Double, Double)
  set_frame : (Node, Double, Double, Double, Double) -> Unit
  set_scroll_content_size : (Node, Double, Double) -> Unit
  set_scroll_offset : (Node, Double, Double) -> Unit
  bring_to_front : (Node, Node) -> Unit
  set_popover_frame : (Node, Double, Double) -> Unit
  apply_visuals : (Node, @FabricStyle.NodeVisuals, @FabricStyle.VisualPatch) -> Unit
  apply_layout : (Node, @Taffy.LayoutStyle?) -> Unit
  set_tracked_states : (Node, UInt32) -> Unit
  custom_views : Map[String, CustomViewSpec[Node]]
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
  schedule_frame? : (() -> Unit) -> Unit,
  commit? : () -> Unit,
  engine_layout~ : Bool = false,
  viewport_size? : () -> (Double, Double, Double),
  titlebar_safe_insets? : () -> @UiNative.Insets,
  measure_leaf? : (Node, Double?, Double?) -> (Double, Double),
  set_frame? : (Node, Double, Double, Double, Double) -> Unit,
  set_scroll_content_size? : (Node, Double, Double) -> Unit,
  set_scroll_offset? : (Node, Double, Double) -> Unit,
  bring_to_front? : (Node, Node) -> Unit,
  set_popover_frame? : (Node, Double, Double) -> Unit,
  apply_visuals? : (Node, @FabricStyle.NodeVisuals, @FabricStyle.VisualPatch) -> Unit,
  apply_layout? : (Node, @Taffy.LayoutStyle?) -> Unit,
  set_tracked_states? : (Node, UInt32) -> Unit,
  custom_views? : Map[String, CustomViewSpec[Node]],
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

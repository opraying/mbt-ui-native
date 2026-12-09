/// - **Overlay**: raii-async — Fabric styling DSL helpers (`ChromeMode`, Tailwind utility classes, `DesignSystemSpec` re-exports, `box`, `styled_button`, `with_class`, `with_keep_alive`).

///|
pub using @FabricStyle {
  type ChromeMode,
  type SystemChromeSpec,
  type SystemWidgetKind,
  type SystemButtonBezel,
  type ControlSize,
  type NodeVisuals,
  type VisualPatch,
  type ViewVisuals,
  type TextVisuals,
  type SystemWidgetVisuals,
  type StylePatch,
  type PatchVal,
  type PropOverride,
  type Transform2D,
}

///|
pub using @TailwindTokens {
  type DesignSystemSpec,
  type RgbaColor,
  type StyleRecipe,
  type SurfaceStyle,
  type ThemeShape,
  default_design_system,
  shadcn_design_system,
  eightbit_design_system,
  joyful_tactile_design_system,
  vaporwave_pixel_design_system,
  material_tonal_design_system,
  cupertino_glass_design_system,
  fluent_mica_design_system,
  style_recipes,
}

///|
fn encode_control_size(sz : ControlSize) -> String {
  match sz {
    Mini => "mini"
    Small => "small"
    Regular => "regular"
    Large => "large"
  }
}

///|
fn decode_control_size(raw : StringView) -> ControlSize? {
  match raw.to_owned() {
    "mini" => Some(Mini)
    "small" => Some(Small)
    "regular" => Some(Regular)
    "large" => Some(Large)
    _ => Option::None
  }
}

///|
fn encode_button_bezel(bezel : SystemButtonBezel) -> String {
  match bezel {
    Push => "push"
    AccentPush => "accent"
    DestructivePush => "destructive"
    Glass => "glass"
    Capsule => "capsule"
    Toolbar => "toolbar"
    Borderless => "borderless"
  }
}

///|
fn decode_button_bezel(raw : StringView) -> SystemButtonBezel? {
  match raw.to_owned() {
    "push" => Some(Push)
    "accent" => Some(AccentPush)
    "destructive" => Some(DestructivePush)
    "glass" => Some(Glass)
    "capsule" => Some(Capsule)
    "toolbar" => Some(Toolbar)
    "borderless" => Some(Borderless)
    _ => Option::None
  }
}

///|
/// Encode a `ChromeMode` into a canonical wire string for `ViewBuilder` properties.
pub fn encode_chrome_mode(mode : ChromeMode) -> String {
  match mode {
    Styled => "styled"
    System(spec) => {
      let base = match spec.kind {
        Button(bezel) => "system:button:" + encode_button_bezel(bezel)
        Switch => "system:switch"
        Checkbox => "system:checkbox"
        Radio => "system:radio"
        PopUp => "system:popup"
        Segmented => "system:segmented"
        Slider => "system:slider"
        Stepper => "system:stepper"
        Progress => "system:progress"
        SearchField => "system:search"
        DatePicker => "system:datepicker"
        ColorWell => "system:colorwell"
        GlassSurface => "system:glass"
      }
      match spec.control_size {
        Some(sz) => base + "@" + encode_control_size(sz)
        Option::None => base
      }
    }
  }
}

///|
/// Decode a canonical wire string produced by `encode_chrome_mode` back into a `ChromeMode`.
pub fn decode_chrome_mode(raw : String) -> ChromeMode? {
  if raw == "styled" {
    return Some(Styled)
  }
  if !raw.has_prefix("system:") {
    return Option::None
  }
  let mut body : StringView = raw[:]
  let mut size : ControlSize? = Option::None
  let parts : Array[StringView] = []
  for part in raw.split("@") {
    parts.push(part)
  }
  if parts.length() == 2 {
    body = parts[0]
    size = decode_control_size(parts[1])
  } else if parts.length() > 2 {
    return Option::None
  }
  let kind : SystemWidgetKind? = match body.to_owned() {
    "system:switch" => Some(Switch)
    "system:checkbox" => Some(Checkbox)
    "system:radio" => Some(Radio)
    "system:popup" => Some(PopUp)
    "system:segmented" => Some(Segmented)
    "system:slider" => Some(Slider)
    "system:stepper" => Some(Stepper)
    "system:progress" => Some(Progress)
    "system:search" => Some(SearchField)
    "system:datepicker" => Some(DatePicker)
    "system:colorwell" => Some(ColorWell)
    "system:glass" => Some(GlassSurface)
    _ =>
      if body.has_prefix("system:button:") {
        let segs : Array[StringView] = []
        for s in body.split(":") {
          segs.push(s)
        }
        if segs.length() == 3 {
          match decode_button_bezel(segs[2]) {
            Some(bezel) => Some(Button(bezel))
            Option::None => Option::None
          }
        } else {
          Option::None
        }
      } else {
        Option::None
      }
  }
  match kind {
    Some(k) => Some(System(SystemChromeSpec::new(k, control_size?=size)))
    Option::None => Option::None
  }
}

///|
/// Attach or replace a Tailwind utility `class` string on any native `ViewNode`.
pub fn[Msg, R] with_class(
  node : @Ui.ViewNode[Msg, R],
  class_name : String,
) -> @Ui.ViewNode[Msg, R] {
  with_props_and_events(node, [("class", Str(class_name))], [])
}

///|
/// Attach or replace a `testid` on any native or UiKit `ViewNode`.
pub fn[Msg, R] with_testid(
  node : @Ui.ViewNode[Msg, R],
  testid : String,
) -> @Ui.ViewNode[Msg, R] {
  with_props_and_events(node, [("testid", Str(testid))], [])
}

///|
/// Attach or replace `data_state` (`"checked"|"selected"|"open"|"disabled"|"idle"`) on any `ViewNode`.
pub fn[Msg, R] with_data_state(
  node : @Ui.ViewNode[Msg, R],
  state : String,
) -> @Ui.ViewNode[Msg, R] {
  with_props_and_events(node, [("data_state", Str(state))], [])
}

///|
/// Mark a keyed native `ViewNode` with `keep_alive` so `UiNativeReconciler` parks
/// its physical widget instead of destroying it when temporarily unmounted.
pub fn[Msg, R] with_keep_alive(
  node : @Ui.ViewNode[Msg, R],
  enabled~ : Bool = true,
) -> @Ui.ViewNode[Msg, R] {
  with_props_and_events(node, [("keep_alive", Bool(enabled))], [])
}

///|
/// Styled native container (`ui:vstack` with `chrome = Styled`) driven by Tailwind utility classes.
pub fn[Msg, R] box(
  class? : String,
  on_press? : Msg,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  let tag = match on_press {
    Some(_) => RowButton.tag()
    Option::None => VStack.tag()
  }
  let mut b = apply_style_props(
    apply_identity(
      @Ui.ViewBuilder::make(tag),
      key,
      testid,
      ref_,
      tooltip,
      Option::None,
    ),
    class?,
  ).prop_str("chrome", encode_chrome_mode(Styled))
  match on_press {
    Some(msg) =>
      b = b.attr("role", "button").prop_str("__box_col", "1").on_click(msg)
    Option::None => ()
  }
  b.children(children)
}

///|
/// Custom-styled native button (`ui:button` with `chrome = Styled`) driven by Tailwind utility classes.
pub fn[Msg, R] styled_button(
  title : String,
  on_press~ : Msg,
  class? : String,
  disabled? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  button(title, on_press~, class?, disabled?, key?, testid?, ref_?, tooltip?)
}

///|
/// Scoped theme container (`ui:vstack` with `theme_scope = scope`).
/// Subtree nodes inside this container resolve styles against the scoped
/// `DesignSystemSpec` (and optional dark-mode override) registered via
/// `DeviceHub::set_scoped_design` or `MountedNativeRoot::set_scoped_design_system`.
pub fn[Msg, R] theme_scope(
  scope : String,
  class? : String,
  key? : String,
  testid? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  let b = apply_style_props(
      apply_identity(
        @Ui.ViewBuilder::make(VStack.tag()),
        key,
        testid,
        Option::None,
        Option::None,
        Option::None,
      ),
      class?,
    )
    .prop_str("chrome", encode_chrome_mode(Styled))
    .prop_str("theme_scope", scope)
  b.children(children)
}

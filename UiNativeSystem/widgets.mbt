///|
/// Portable standalone OS-native system controls (`opraying/ui-native/UiNativeSystem`).
/// Scheduled by `UiNativeReconciler` + Taffy layout with intrinsic OS sizing and
/// zero Tailwind box styling.

///|
fn[Msg, R] apply_system_identity(
  builder : @Ui.ViewBuilder[Msg, R],
  key : String?,
  testid : String?,
  ref_ : @Ui.ElemRef[Unit]?,
  tooltip : String?,
  disabled : Bool?,
) -> @Ui.ViewBuilder[Msg, R] {
  let mut b = builder
  match key {
    Some(k) if !k.is_empty() => b = b.key(k)
    _ => ()
  }
  match testid {
    Some(id) if !id.is_empty() =>
      b = b.attr("data-testid", id).prop_str("testid", id)
    _ => ()
  }
  match ref_ {
    Some(r) => b = b.ref_(r)
    None => ()
  }
  match tooltip {
    Some(t) => b = b.attr("title", t).prop_str("tooltip", t)
    None => ()
  }
  match disabled {
    Some(d) => b = b.bool_attr("disabled", d).prop_bool("disabled", d)
    None => ()
  }
  b
}

///|
fn[Msg, R] apply_system_layout(
  builder : @Ui.ViewBuilder[Msg, R],
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  min_height? : Double,
  max_height? : Double,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
) -> @Ui.ViewBuilder[Msg, R] {
  let mut b = builder
  match width {
    Some(v) => b = b.prop_num("width", v)
    None => ()
  }
  match height {
    Some(v) => b = b.prop_num("height", v)
    None => ()
  }
  match min_width {
    Some(v) => b = b.prop_num("min_width", v)
    None => ()
  }
  match max_width {
    Some(v) => b = b.prop_num("max_width", v)
    None => ()
  }
  match min_height {
    Some(v) => b = b.prop_num("min_height", v)
    None => ()
  }
  match max_height {
    Some(v) => b = b.prop_num("max_height", v)
    None => ()
  }
  match grow {
    Some(g) => b = b.prop_bool("grow", g)
    None => ()
  }
  match flex_grow {
    Some(v) => b = b.prop_num("flex_grow", v)
    None => ()
  }
  match flex_shrink {
    Some(v) => b = b.prop_num("flex_shrink", v)
    None => ()
  }
  b
}

///|
/// Standalone OS-native push / glass / toolbar / accent button (`NSButton` / `UIButton` / Android `Button` / `GtkButton` / Win32 `BUTTON`).
pub fn[Msg, R] button(
  title : String,
  on_press~ : Msg,
  bezel~ : SystemBezel = Automatic,
  control_size? : SystemControlSize,
  symbol? : String,
  tint? : @UiNative.ColorToken,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  min_height? : Double,
  max_height? : Double,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(@UiNative.NativeKind::Button.tag())
    .attr("role", "button")
    .attr("aria-label", title)
    .prop_str("title", title)
    .prop_str(
      "chrome",
      system_chrome_wire(Button(bezel.to_fabric()), control_size),
    )
    .on_click(on_press)
  match bezel.to_variant_token() {
    Some(v) => b = b.prop_str("variant", v)
    None => ()
  }
  match symbol {
    Some(s) => b = b.prop_str("symbol", s)
    None => ()
  }
  match tint {
    Some(c) => b = b.prop_str("color", c.to_token())
    None => ()
  }
  b = apply_system_identity(
    apply_system_layout(
      b,
      width?,
      height?,
      min_width?,
      max_width?,
      min_height?,
      max_height?,
      grow?,
      flex_grow?,
      flex_shrink?,
    ),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  b.text_child(title)
}

///|
/// Standalone OS-native checkbox (`NSButton(switch)` / `CheckBox` / `GtkCheckButton` / Win32 `BS_AUTOCHECKBOX`).
pub fn[Msg, R] checkbox(
  title : String,
  checked~ : Bool,
  on_change~ : (Bool) -> Msg,
  control_size? : SystemControlSize,
  tint? : @UiNative.ColorToken,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(@UiNative.NativeKind::Checkbox.tag())
    .attr("role", "checkbox")
    .attr("aria-label", title)
    .attr("aria-checked", if checked { "true" } else { "false" })
    .prop_str("title", title)
    .prop_bool("checked", checked)
    .prop_str("chrome", system_chrome_wire(Checkbox, control_size))
    .on_checked(on_change)
  match tint {
    Some(c) => b = b.prop_str("color", c.to_token())
    None => ()
  }
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  b.text_child(title)
}

///|
/// Standalone OS-native toggle switch (`NSSwitch` / `UISwitch` / Android `Switch` / `GtkSwitch`).
pub fn[Msg, R] switch(
  checked~ : Bool,
  on_change~ : (Bool) -> Msg,
  title? : String,
  control_size? : SystemControlSize,
  tint? : @UiNative.ColorToken,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(@UiNative.NativeKind::Switch.tag())
    .attr("role", "switch")
    .attr("aria-checked", if checked { "true" } else { "false" })
    .prop_bool("checked", checked)
    .prop_str("chrome", system_chrome_wire(Switch, control_size))
    .on_checked(on_change)
  match title {
    Some(t) => b = b.attr("aria-label", t).prop_str("title", t)
    None => ()
  }
  match tint {
    Some(c) => b = b.prop_str("color", c.to_token())
    None => ()
  }
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  match title {
    Some(t) => b.text_child(t)
    None => b.to_node()
  }
}

///|
/// Standalone OS-native segmented control (`NSSegmentedControl` / `UISegmentedControl`).
pub fn[Msg, R] segmented(
  items : ArrayView[(String, String)],
  selected~ : String,
  on_change~ : (String) -> Msg,
  control_size? : SystemControlSize,
  tint? : @UiNative.ColorToken,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(@UiNative.NativeKind::Segmented.tag())
    .attr("role", "radiogroup")
    .prop_str("items", @UiNative.encode_items(items))
    .prop_str("selected", selected)
    .prop_str("chrome", system_chrome_wire(Segmented, control_size))
    .on_with("change", fn(p) { Some(on_change(p.value())) })
  match tint {
    Some(c) => b = b.prop_str("color", c.to_token())
    None => ()
  }
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, min_width?, max_width?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  b.to_node()
}

///|
/// Standalone OS-native range slider (`NSSlider` / `UISlider` / Android `SeekBar` / `GtkScale` / Win32 `TRACKBAR`).
pub fn[Msg, R] slider(
  value~ : Double,
  on_change~ : (Double) -> Msg,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  step? : Double,
  control_size? : SystemControlSize,
  tint? : @UiNative.ColorToken,
  disabled? : Bool,
  width? : Double,
  min_width? : Double,
  max_width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(@UiNative.NativeKind::Slider.tag())
    .attr("role", "slider")
    .prop_num("num_value", value)
    .prop_num("min", min)
    .prop_num("max", max)
    .prop_str("chrome", system_chrome_wire(Slider, control_size))
    .on_with("change", fn(p) {
      match @UiNative.parse_double_wire(p.value()) {
        Some(v) => Some(on_change(v))
        None => None
      }
    })
  match step {
    Some(s) => b = b.prop_num("step", s)
    None => ()
  }
  match tint {
    Some(c) => b = b.prop_str("color", c.to_token())
    None => ()
  }
  b = apply_system_identity(
    apply_system_layout(b, width?, min_width?, max_width?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  b.to_node()
}

///|
/// Standalone OS-native progress bar (`NSProgressIndicator` / `UIProgressView` / Android `ProgressBar` / `GtkProgressBar`).
pub fn[Msg, R] progress(
  value? : Double,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  indeterminate~ : Bool = false,
  control_size? : SystemControlSize,
  tint? : @UiNative.ColorToken,
  width? : Double,
  height? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(@UiNative.NativeKind::Progress.tag())
    .attr("role", "progressbar")
    .prop_num("min", min)
    .prop_num("max", max)
    .prop_bool("indeterminate", indeterminate)
    .prop_str("chrome", system_chrome_wire(Progress, control_size))
  match value {
    Some(v) => b = b.prop_num("num_value", v)
    None => ()
  }
  match tint {
    Some(c) => b = b.prop_str("color", c.to_token())
    None => ()
  }
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    None,
  )
  b.to_node()
}

///|
/// Standalone reactive OS-native progress bar updating in O(1) via signal binding.
pub fn[Msg, R] dyn_progress(
  value : () -> Double,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  indeterminate? : () -> Bool,
  control_size? : SystemControlSize,
  width? : Double,
  height? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(@UiNative.NativeKind::Progress.tag())
    .attr("role", "progressbar")
    .prop_num("min", min)
    .prop_num("max", max)
    .prop_str("chrome", system_chrome_wire(Progress, control_size))
    .dyn_attr("ui_prop:num_value", fn() { value().to_string() })
  match indeterminate {
    Some(ind) =>
      b = b.dyn_attr("ui_prop:indeterminate", fn() {
        if ind() {
          "true"
        } else {
          "false"
        }
      })
    None => b = b.prop_bool("indeterminate", false)
  }
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    None,
  )
  b.to_node()
}

///|
/// Standalone OS-native spinner / activity indicator.
pub fn[Msg, R] activity_indicator(
  animating~ : Bool = true,
  control_size? : SystemControlSize,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  progress(indeterminate=animating, control_size?, key?, testid?)
}

///|
/// Standalone OS-native single-line text field (`NSTextField` / `UITextField` / `EditText` / `GtkEntry` / Win32 `EDIT`).
pub fn[Msg, R] text_field(
  value~ : String,
  on_edit~ : (String) -> Msg,
  placeholder? : String,
  on_submit? : (String) -> Msg,
  on_key_down? : (String) -> Msg?,
  control_size? : SystemControlSize,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(@UiNative.NativeKind::TextField.tag())
    .attr("role", "textbox")
    .prop_str("value", value)
    .prop_str("chrome", system_chrome_wire(SearchField, control_size))
    .on_input(on_edit)
  match placeholder {
    Some(ph) => b = b.attr("placeholder", ph).prop_str("placeholder", ph)
    None => ()
  }
  match on_submit {
    Some(f) => b = b.on_with("submit", fn(p) { Some(f(p.value())) })
    None => ()
  }
  match on_key_down {
    Some(f) => b = b.on_key_down(f)
    None => ()
  }
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, min_width?, max_width?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  b.to_node()
}

///|
/// Standalone OS-native search field (`NSSearchField` / `UISearchBar` / `SearchView` / `GtkSearchEntry`).
pub fn[Msg, R] search_field(
  value~ : String,
  on_edit~ : (String) -> Msg,
  placeholder? : String,
  on_submit? : (String) -> Msg,
  on_key_down? : (String) -> Msg?,
  control_size? : SystemControlSize,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(@UiNative.NativeKind::SearchField.tag())
    .attr("role", "searchbox")
    .prop_str("value", value)
    .prop_str("chrome", system_chrome_wire(SearchField, control_size))
    .on_input(on_edit)
  match placeholder {
    Some(ph) => b = b.attr("placeholder", ph).prop_str("placeholder", ph)
    None => ()
  }
  match on_submit {
    Some(f) => b = b.on_with("submit", fn(p) { Some(f(p.value())) })
    None => ()
  }
  match on_key_down {
    Some(f) => b = b.on_key_down(f)
    None => ()
  }
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, min_width?, max_width?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  b.to_node()
}

///|
/// Standalone OS-native popup / dropdown menu button (`NSPopUpButton` / Android `Spinner` / `GtkDropDown` / Win32 `COMBOBOX`).
pub fn[Msg, R] menu_button(
  title : String,
  items : ArrayView[(String, String)],
  on_select~ : (String) -> Msg,
  bezel~ : SystemBezel = Automatic,
  control_size? : SystemControlSize,
  symbol? : String,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(@UiNative.NativeKind::MenuButton.tag())
    .attr("role", "button")
    .attr("aria-label", title)
    .prop_str("title", title)
    .prop_str("items", @UiNative.encode_items(items))
    .prop_str("chrome", system_chrome_wire(PopUp, control_size))
    .on_with("select", fn(p) { Some(on_select(p.value())) })
  match bezel.to_variant_token() {
    Some(v) => b = b.prop_str("variant", v)
    None => ()
  }
  match symbol {
    Some(s) => b = b.prop_str("symbol", s)
    None => ()
  }
  b = apply_system_identity(
    apply_system_layout(b, width?, height?, grow?),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  b.text_child(title)
}

///|
/// Standalone OS-native anchored popover (`NSPopover` / `UIPopoverPresentationController` / `GtkPopover`).
pub fn[Msg, R] popover(
  open~ : Bool,
  on_toggle~ : Msg,
  on_dismiss~ : Msg,
  title? : String,
  symbol? : String,
  bezel~ : SystemBezel = Automatic,
  anchor_width? : Double,
  width? : Double,
  height? : Double,
  surface? : @UiNative.SurfaceToken,
  corner_radius? : Double,
  disabled? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  @UiNative.popover(
    open~,
    on_toggle~,
    on_dismiss~,
    title?,
    symbol?,
    variant?=bezel.to_variant_token(),
    anchor_width?,
    width?,
    height?,
    surface?,
    corner_radius?,
    disabled?,
    key?,
    testid?,
    ref_?,
    tooltip?,
    children,
  )
}

///|
/// Standalone OS-native pull-to-refresh control (`UIRefreshControl` / `SwipeRefreshLayout`).
pub fn[Msg, R] refresh_control(
  refreshing~ : Bool,
  on_refresh~ : Msg,
  title? : String,
  tint? : @UiNative.ColorToken,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiNative.refresh_control(
    refreshing~,
    on_refresh~,
    title?,
    tint?,
    key?,
    testid?,
  )
}

///|
/// Standalone OS-native hairline divider.
pub fn[Msg, R] divider(
  vertical? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiNative.divider(vertical?, key?, testid?)
}

///|
/// Standalone OS-native hyperlink button.
pub fn[Msg, R] link(
  title : String,
  href~ : String,
  on_navigate~ : (String) -> Msg,
  disabled? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiNative.link(title, href~, on_navigate~, disabled?, key?, testid?)
}

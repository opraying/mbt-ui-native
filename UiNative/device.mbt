/// - **Overlay**: raii-async — Device environment hub wrapping `@UiHostCore.HostDeviceHub` + `@Ui.SubItem` subscriptions and `link`/`safe_area`/`modal`/`activity_indicator`.

///|
pub struct DeviceHub {
  priv raw : @UiHostCore.HostDeviceHub
}

///|
pub fn DeviceHub::new(
  initial~ : DeviceState = DeviceState::default(),
  design? : DesignSystemSpec,
  window_active~ : Bool = true,
) -> DeviceHub {
  { raw: @UiHostCore.HostDeviceHub::new(initial~, design?, window_active~), }
}

///|
pub fn DeviceHub::raw(self : DeviceHub) -> @UiHostCore.HostDeviceHub {
  self.raw
}

///|
pub fn DeviceHub::from_raw(raw : @UiHostCore.HostDeviceHub) -> DeviceHub {
  { raw, }
}

///|
pub fn DeviceHub::state(self : DeviceHub) -> DeviceState {
  self.raw.state()
}

///|
pub fn DeviceHub::is_rtl(self : DeviceHub) -> Bool {
  self.raw.is_rtl()
}

///|
pub fn DeviceHub::resolve_color(
  self : DeviceHub,
  color : PlatformColor,
) -> ColorToken {
  self.raw.resolve_color(color)
}

///|
pub fn DeviceHub::set_color_scheme(
  self : DeviceHub,
  scheme : ColorScheme,
) -> Unit {
  self.raw.set_color_scheme(scheme)
}

///|
pub fn DeviceHub::set_dimensions(
  self : DeviceHub,
  dims : WindowDimensions,
) -> Unit {
  self.raw.set_dimensions(dims)
}

///|
pub fn DeviceHub::set_app_state(
  self : DeviceHub,
  app_state : AppLifecycleState,
) -> Unit {
  self.raw.set_app_state(app_state)
}

///|
pub fn DeviceHub::set_keyboard(self : DeviceHub, kb : KeyboardState) -> Unit {
  self.raw.set_keyboard(kb)
}

///|
pub fn DeviceHub::set_accessibility(
  self : DeviceHub,
  acc : AccessibilityState,
) -> Unit {
  self.raw.set_accessibility(acc)
}

///|
pub fn DeviceHub::set_layout_direction(
  self : DeviceHub,
  dir : LayoutDirection,
) -> Unit {
  self.raw.set_layout_direction(dir)
}

///|
pub fn DeviceHub::set_status_bar_style(
  self : DeviceHub,
  style : StatusBarStyle,
) -> Unit {
  self.raw.set_status_bar_style(style)
}

///|
pub fn DeviceHub::set_safe_area(self : DeviceHub, insets : Insets) -> Unit {
  self.raw.set_safe_area(insets)
}

///|
pub fn DeviceHub::emit_deep_link(self : DeviceHub, url : String) -> Unit {
  self.raw.emit_deep_link(url)
}

///|
pub fn DeviceHub::register_back_handler(
  self : DeviceHub,
  handler : () -> Bool,
  bottom~ : Bool = false,
) -> () -> Unit {
  self.raw.register_back_handler(handler, bottom~)
}

///|
pub fn DeviceHub::trigger_back(self : DeviceHub) -> Bool {
  self.raw.trigger_back()
}

///|
pub fn DeviceHub::window_active(self : DeviceHub) -> Bool {
  self.raw.window_active()
}

///|
pub fn DeviceHub::set_window_active(self : DeviceHub, active : Bool) -> Unit {
  self.raw.set_window_active(active)
}

///|
pub fn DeviceHub::design_system(self : DeviceHub) -> DesignSystemSpec {
  self.raw.design_system()
}

///|
pub fn DeviceHub::set_design_system(
  self : DeviceHub,
  design : DesignSystemSpec,
) -> Unit {
  self.raw.set_design_system(design)
}

///|
pub fn DeviceHub::scoped_design(
  self : DeviceHub,
  scope : String,
) -> (DesignSystemSpec, Bool?)? {
  self.raw.scoped_design(scope)
}

///|
pub fn DeviceHub::scoped_designs_snapshot(
  self : DeviceHub,
) -> Array[(String, DesignSystemSpec, Bool?)] {
  self.raw.scoped_designs_snapshot()
}

///|
pub fn DeviceHub::set_scoped_design(
  self : DeviceHub,
  scope : String,
  design : DesignSystemSpec,
  dark? : Bool,
) -> Unit {
  self.raw.set_scoped_design(scope, design, dark?)
}

///|
pub fn DeviceHub::on_scoped_design(
  self : DeviceHub,
  cb : (String, DesignSystemSpec, Bool?) -> Unit,
) -> () -> Unit {
  self.raw.on_scoped_design(cb)
}

///|
pub fn DeviceHub::on_color_scheme(
  self : DeviceHub,
  cb : (ColorScheme) -> Unit,
) -> () -> Unit {
  self.raw.on_color_scheme(cb)
}

///|
pub fn DeviceHub::on_window_active(
  self : DeviceHub,
  cb : (Bool) -> Unit,
) -> () -> Unit {
  self.raw.on_window_active(cb)
}

///|
pub fn DeviceHub::on_design_system(
  self : DeviceHub,
  cb : (DesignSystemSpec) -> Unit,
) -> () -> Unit {
  self.raw.on_design_system(cb)
}

///|
pub fn DeviceHub::on_accessibility(
  self : DeviceHub,
  cb : (AccessibilityState) -> Unit,
) -> () -> Unit {
  self.raw.on_accessibility(cb)
}

///|
pub fn DeviceHub::on_direction(
  self : DeviceHub,
  cb : (LayoutDirection) -> Unit,
) -> () -> Unit {
  self.raw.on_direction(cb)
}

///|
pub fn DeviceHub::on_safe_area(
  self : DeviceHub,
  cb : (Insets) -> Unit,
) -> () -> Unit {
  self.raw.on_safe_area(cb)
}

///|
/// Subscribe to `ColorScheme` changes on `hub`.
pub fn[Msg, R] DeviceHub::appearance_sub(
  self : DeviceHub,
  to_msg : (ColorScheme) -> Msg,
  key~ : String = "device:appearance",
) -> @Ui.SubItem[Msg, R] {
  @Ui.SubItem::make_sync(key, fn(emit) {
    self.raw.on_color_scheme(fn(s) { emit(to_msg(s)) })
  })
}

///|
/// Subscribe to `WindowDimensions` changes on `hub`.
pub fn[Msg, R] DeviceHub::dimensions_sub(
  self : DeviceHub,
  to_msg : (WindowDimensions) -> Msg,
  key~ : String = "device:dimensions",
) -> @Ui.SubItem[Msg, R] {
  @Ui.SubItem::make_sync(key, fn(emit) {
    self.raw.on_dimensions(fn(d) { emit(to_msg(d)) })
  })
}

///|
/// Subscribe to `AppLifecycleState` changes on `hub`.
pub fn[Msg, R] DeviceHub::app_state_sub(
  self : DeviceHub,
  to_msg : (AppLifecycleState) -> Msg,
  key~ : String = "device:app_state",
) -> @Ui.SubItem[Msg, R] {
  @Ui.SubItem::make_sync(key, fn(emit) {
    self.raw.on_app_state(fn(st) { emit(to_msg(st)) })
  })
}

///|
/// Subscribe to incoming OS deep link URLs on `hub`.
pub fn[Msg, R] DeviceHub::linking_sub(
  self : DeviceHub,
  to_msg : (String) -> Msg,
  key~ : String = "device:linking",
) -> @Ui.SubItem[Msg, R] {
  @Ui.SubItem::make_sync(key, fn(emit) {
    self.raw.on_deep_link(fn(url) { emit(to_msg(url)) })
  })
}

///|
/// Subscribe to on-screen `KeyboardState` changes on `hub`.
pub fn[Msg, R] DeviceHub::keyboard_sub(
  self : DeviceHub,
  to_msg : (KeyboardState) -> Msg,
  key~ : String = "device:keyboard",
) -> @Ui.SubItem[Msg, R] {
  @Ui.SubItem::make_sync(key, fn(emit) {
    self.raw.on_keyboard(fn(kb) { emit(to_msg(kb)) })
  })
}

///|
/// Subscribe to `AccessibilityState` changes on `hub`.
pub fn[Msg, R] DeviceHub::accessibility_sub(
  self : DeviceHub,
  to_msg : (AccessibilityState) -> Msg,
  key~ : String = "device:accessibility",
) -> @Ui.SubItem[Msg, R] {
  @Ui.SubItem::make_sync(key, fn(emit) {
    self.raw.on_accessibility(fn(acc) { emit(to_msg(acc)) })
  })
}

///|
/// Subscribe to host window active/key changes on `hub`.
pub fn[Msg, R] DeviceHub::window_active_sub(
  self : DeviceHub,
  to_msg : (Bool) -> Msg,
  key~ : String = "device:window_active",
) -> @Ui.SubItem[Msg, R] {
  @Ui.SubItem::make_sync(key, fn(emit) {
    self.raw.on_window_active(fn(a) { emit(to_msg(a)) })
  })
}

///|
/// Subscribe to `DesignSystemSpec` changes on `hub`.
pub fn[Msg, R] DeviceHub::design_system_sub(
  self : DeviceHub,
  to_msg : (DesignSystemSpec) -> Msg,
  key~ : String = "device:design_system",
) -> @Ui.SubItem[Msg, R] {
  @Ui.SubItem::make_sync(key, fn(emit) {
    self.raw.on_design_system(fn(d) { emit(to_msg(d)) })
  })
}

///|
/// Subscribe to `LayoutDirection` (`Ltr`/`Rtl`) changes on `hub`.
pub fn[Msg, R] DeviceHub::direction_sub(
  self : DeviceHub,
  to_msg : (LayoutDirection) -> Msg,
  key~ : String = "device:direction",
) -> @Ui.SubItem[Msg, R] {
  @Ui.SubItem::make_sync(key, fn(emit) {
    self.raw.on_direction(fn(dir) { emit(to_msg(dir)) })
  })
}

///|
/// Subscribe to safe-area `Insets` changes on `hub`.
pub fn[Msg, R] DeviceHub::safe_area_sub(
  self : DeviceHub,
  to_msg : (Insets) -> Msg,
  key~ : String = "device:safe_area",
) -> @Ui.SubItem[Msg, R] {
  @Ui.SubItem::make_sync(key, fn(emit) {
    self.raw.on_safe_area(fn(ins) { emit(to_msg(ins)) })
  })
}

///|
/// Subscribe to platform Back presses in LIFO priority order (`@effect/ui-native/kit/BackHandler`).
/// Return `Some(msg)` from `on_back` to consume the press and emit `msg`, or `None` to pass it down the chain.
pub fn[Msg, R] DeviceHub::back_handler_sub(
  self : DeviceHub,
  on_back : () -> Msg?,
  key~ : String = "device:back_handler",
  bottom~ : Bool = false,
) -> @Ui.SubItem[Msg, R] {
  @Ui.SubItem::make_sync(key, fn(emit) {
    self.register_back_handler(
      fn() {
        match on_back() {
          Some(m) => {
            emit(m)
            true
          }
          Option::None => false
        }
      },
      bottom~,
    )
  })
}

///|
/// Render a navigation link button (`@effect/ui-native/kit/Link`) that emits `on_navigate(href)` on press.
pub fn[Msg, R] link(
  label : String,
  href~ : String,
  on_navigate~ : (String) -> Msg,
  disabled~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  button(label, on_press=on_navigate(href), disabled~, key?, testid?)
}

///|
/// Render a safe-area inset container (`@effect/ui-native/kit/SafeArea`).
pub fn[Msg, R] safe_area(
  insets~ : Insets = Insets::zero(),
  surface? : SurfaceToken,
  key? : String,
  testid? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  vstack(padding=insets, surface?, key?, testid?, children)
}

///|
/// Render a native modal overlay (`@effect/ui-native/kit/Modal`) when `open == true`.
pub fn[Msg, R] modal(
  open~ : Bool,
  on_dismiss~ : Msg,
  key? : String,
  testid? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  if !open {
    return @Ui.ViewNode::empty()
  }
  popover(open=true, on_toggle=on_dismiss, on_dismiss~, key?, testid?, children)
}

///|
/// Render a native activity indicator (`@effect/ui-native/kit/ActivityIndicator`) using indeterminate `progress`.
pub fn[Msg, R] activity_indicator(
  animating~ : Bool = true,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  if !animating {
    return @Ui.ViewNode::empty()
  }
  progress(indeterminate=true, key?, testid?)
}

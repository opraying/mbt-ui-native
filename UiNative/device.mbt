/// - **Overlay**: raii-async — Reactive native `DeviceHub` services (`Appearance`, `Dimensions`, `AppState`, `Linking`, `Keyboard`, `AccessibilityInfo`, `I18nManager` `LayoutDirection`, `StatusBarStyle`, `PlatformColor`, `HapticStyle`, and `BackHandler`).

///|
/// OS color scheme (`@effect/ui-native/kit/Appearance`).
#derive(Eq, Debug)
pub(all) enum ColorScheme {
  Light
  Dark
}

///|
pub impl Show for ColorScheme with fn output(self, logger) {
  logger.write_string(
    match self {
      Light => "Light"
      Dark => "Dark"
    },
  )
}

///|
/// Application foreground/background lifecycle state (`@effect/ui-native/kit/AppState`).
#derive(Eq, Debug)
pub(all) enum AppLifecycleState {
  Active
  Inactive
  Background
}

///|
pub impl Show for AppLifecycleState with fn output(self, logger) {
  logger.write_string(
    match self {
      Active => "Active"
      Inactive => "Inactive"
      Background => "Background"
    },
  )
}

///|
/// Logical window dimensions and display scale (`@effect/ui-native/kit/Dimensions`).
#derive(Eq, Debug)
pub(all) struct WindowDimensions {
  width : Double
  height : Double
  scale : Double
}

///|
/// On-screen keyboard visibility and frame height metrics (`@effect/ui-native/kit/Keyboard`).
#derive(Eq, Debug)
pub(all) struct KeyboardState {
  visible : Bool
  height : Double
  animation_duration_ms : Double
}

///|
/// Default hidden `KeyboardState`.
pub fn KeyboardState::default() -> KeyboardState {
  { visible: false, height: 0.0, animation_duration_ms: 250.0, }
}

///|
/// OS accessibility preferences (`@effect/ui-native/kit/AccessibilityInfo`).
#derive(Eq, Debug)
pub(all) struct AccessibilityState {
  reduce_motion : Bool
  screen_reader : Bool
  bold_text : Bool
  high_contrast : Bool
}

///|
/// Default `AccessibilityState` (all accessibility flags disabled).
pub fn AccessibilityState::default() -> AccessibilityState {
  {
    reduce_motion: false,
    screen_reader: false,
    bold_text: false,
    high_contrast: false,
  }
}

///|
/// Text and layout reading direction (`@effect/ui-native/kit/I18nManager`).
#derive(Eq, Debug)
pub(all) enum LayoutDirection {
  Ltr
  Rtl
}

///|
pub impl Show for LayoutDirection with fn output(self, logger) {
  logger.write_string(
    match self {
      Ltr => "Ltr"
      Rtl => "Rtl"
    },
  )
}

///|
/// Platform status bar / chrome foreground style (`@effect/ui-native/kit/StatusBar`).
#derive(Eq, Debug)
pub(all) enum StatusBarStyle {
  Default
  LightContent
  DarkContent
  Hidden
}

///|
pub impl Show for StatusBarStyle with fn output(self, logger) {
  logger.write_string(
    match self {
      Default => "Default"
      LightContent => "LightContent"
      DarkContent => "DarkContent"
      Hidden => "Hidden"
    },
  )
}

///|
/// Encode `StatusBarStyle` into a canonical token string.
pub fn StatusBarStyle::to_token(self : StatusBarStyle) -> String {
  match self {
    Default => "default"
    LightContent => "light_content"
    DarkContent => "dark_content"
    Hidden => "hidden"
  }
}

///|
/// Parse a canonical `StatusBarStyle` token string.
pub fn StatusBarStyle::from_token(raw : String) -> StatusBarStyle? {
  match raw {
    "default" => Some(Default)
    "light_content" => Some(LightContent)
    "dark_content" => Some(DarkContent)
    "hidden" => Some(Hidden)
    _ => Option::None
  }
}

///|
/// Native haptic feedback style (`NSHapticFeedbackPattern` / vibration presets).
#derive(Eq, Debug)
pub(all) enum HapticStyle {
  Generic
  Alignment
  LevelChange
  Selection
  Impact
}

///|
pub impl Show for HapticStyle with fn output(self, logger) {
  logger.write_string(
    match self {
      Generic => "Generic"
      Alignment => "Alignment"
      LevelChange => "LevelChange"
      Selection => "Selection"
      Impact => "Impact"
    },
  )
}

///|
/// Encode `HapticStyle` into a canonical wire token.
pub fn HapticStyle::to_token(self : HapticStyle) -> String {
  match self {
    Generic => "generic"
    Alignment => "alignment"
    LevelChange => "level"
    Selection => "selection"
    Impact => "impact"
  }
}

///|
/// Adaptive or system-named platform color (`@effect/ui-native/kit/PlatformColor`).
#derive(Eq, Debug)
pub(all) enum PlatformColor {
  Semantic(String)
  Adaptive(light~ : ColorToken, dark~ : ColorToken)
  Token(ColorToken)
}

///|
pub impl Show for PlatformColor with fn output(self, logger) {
  match self {
    Semantic(name) => logger.write_string("Semantic(\{name})")
    Adaptive(light~, dark~) =>
      logger.write_string("Adaptive(light=\{light}, dark=\{dark})")
    Token(tok) => logger.write_string("Token(\{tok})")
  }
}

///|
/// Resolve a `PlatformColor` to a portable `ColorToken` for the given `ColorScheme`.
pub fn resolve_platform_color(
  color : PlatformColor,
  scheme : ColorScheme,
) -> ColorToken {
  match color {
    Token(tok) => tok
    Adaptive(light~, dark~) =>
      match scheme {
        Light => light
        Dark => dark
      }
    Semantic(name) =>
      match name {
        "labelColor" | "label" | "primary" => Primary
        "secondaryLabelColor" | "secondaryLabel" | "secondary" => Secondary
        "tertiaryLabelColor" | "tertiaryLabel" | "tertiary" => Tertiary
        "controlAccentColor" | "tintColor" | "accent" => Accent
        "systemBlue" | "blue" => Blue
        "systemGreen" | "green" => Green
        "systemOrange" | "orange" => Orange
        "systemTeal" | "teal" => Teal
        "systemPurple" | "purple" => Purple
        "systemPink" | "pink" => Pink
        "systemRed" | "destructive" | "danger" => Danger
        _ => Primary
      }
  }
}

///|
/// Snapshot of device environment properties (`@effect/ui-native/Native.Device`).
#derive(Eq, Debug)
pub(all) struct DeviceState {
  color_scheme : ColorScheme
  dimensions : WindowDimensions
  app_state : AppLifecycleState
  safe_area : Insets
  keyboard : KeyboardState
  accessibility : AccessibilityState
  direction : LayoutDirection
  status_bar : StatusBarStyle
}

///|
/// Default `DeviceState` (light mode, 0x0 @ 1x scale, Active, zero safe-area, hidden keyboard, LTR).
pub fn DeviceState::default() -> DeviceState {
  {
    color_scheme: Light,
    dimensions: { width: 0.0, height: 0.0, scale: 1.0, },
    app_state: Active,
    safe_area: Insets::zero(),
    keyboard: KeyboardState::default(),
    accessibility: AccessibilityState::default(),
    direction: Ltr,
    status_bar: Default,
  }
}

///|
/// Reactive device environment hub backing `appearance_sub`, `dimensions_sub`, `app_state_sub`,
/// `linking_sub`, `keyboard_sub`, `accessibility_sub`, `direction_sub`, and LIFO `back_handler_sub`
/// (driven by OS hosts in production or `TestDevice` in tests).
pub struct DeviceHub {
  priv mut state : DeviceState
  priv mut window_active_flag : Bool
  priv mut active_design : DesignSystemSpec
  priv appearance_subs : Map[Int32, (ColorScheme) -> Unit]
  priv dimensions_subs : Map[Int32, (WindowDimensions) -> Unit]
  priv app_state_subs : Map[Int32, (AppLifecycleState) -> Unit]
  priv linking_subs : Map[Int32, (String) -> Unit]
  priv keyboard_subs : Map[Int32, (KeyboardState) -> Unit]
  priv accessibility_subs : Map[Int32, (AccessibilityState) -> Unit]
  priv direction_subs : Map[Int32, (LayoutDirection) -> Unit]
  priv safe_area_subs : Map[Int32, (Insets) -> Unit]
  priv window_active_subs : Map[Int32, (Bool) -> Unit]
  priv design_system_subs : Map[Int32, (DesignSystemSpec) -> Unit]
  priv scoped_designs : Map[String, (DesignSystemSpec, Bool?)]
  priv scoped_design_subs : Map[
    Int32,
    (String, DesignSystemSpec, Bool?) -> Unit,
  ]
  priv back_handlers : Array[(Int32, Bool, () -> Bool)]
}

///|
/// Create a `DeviceHub` initialized with `initial` (defaults to `DeviceState::default()`).
pub fn DeviceHub::new(
  initial~ : DeviceState = DeviceState::default(),
  design? : DesignSystemSpec,
  window_active~ : Bool = true,
) -> DeviceHub {
  {
    state: initial,
    window_active_flag: window_active,
    active_design: design.unwrap_or(default_design_system()),
    appearance_subs: Map([]),
    dimensions_subs: Map([]),
    app_state_subs: Map([]),
    linking_subs: Map([]),
    keyboard_subs: Map([]),
    accessibility_subs: Map([]),
    direction_subs: Map([]),
    safe_area_subs: Map([]),
    window_active_subs: Map([]),
    design_system_subs: Map([]),
    scoped_designs: Map([]),
    scoped_design_subs: Map([]),
    back_handlers: [],
  }
}

///|
/// Read the current `DeviceState` snapshot.
pub fn DeviceHub::state(self : DeviceHub) -> DeviceState {
  self.state
}

///|
/// Whether the current layout direction is right-to-left (`Rtl`).
pub fn DeviceHub::is_rtl(self : DeviceHub) -> Bool {
  self.state.direction == Rtl
}

///|
/// Resolve a `PlatformColor` against the hub's active `ColorScheme`.
pub fn DeviceHub::resolve_color(
  self : DeviceHub,
  color : PlatformColor,
) -> ColorToken {
  resolve_platform_color(color, self.state.color_scheme)
}

///|
/// Update the active `ColorScheme` and notify all `appearance_sub` listeners.
pub fn DeviceHub::set_color_scheme(
  self : DeviceHub,
  scheme : ColorScheme,
) -> Unit {
  if self.state.color_scheme == scheme {
    return
  }
  self.state = { ..self.state, color_scheme: scheme, }
  let snap : Array[(ColorScheme) -> Unit] = []
  for _, cb in self.appearance_subs {
    snap.push(cb)
  }
  for cb in snap {
    cb(scheme)
  }
}

///|
/// Update the active `WindowDimensions` and notify all `dimensions_sub` listeners.
pub fn DeviceHub::set_dimensions(
  self : DeviceHub,
  dims : WindowDimensions,
) -> Unit {
  if self.state.dimensions == dims {
    return
  }
  self.state = { ..self.state, dimensions: dims, }
  let snap : Array[(WindowDimensions) -> Unit] = []
  for _, cb in self.dimensions_subs {
    snap.push(cb)
  }
  for cb in snap {
    cb(dims)
  }
}

///|
/// Update the active `AppLifecycleState` and notify all `app_state_sub` listeners.
pub fn DeviceHub::set_app_state(
  self : DeviceHub,
  next : AppLifecycleState,
) -> Unit {
  if self.state.app_state == next {
    return
  }
  self.state = { ..self.state, app_state: next, }
  let snap : Array[(AppLifecycleState) -> Unit] = []
  for _, cb in self.app_state_subs {
    snap.push(cb)
  }
  for cb in snap {
    cb(next)
  }
}

///|
/// Update the active `KeyboardState` and notify all `keyboard_sub` listeners.
pub fn DeviceHub::set_keyboard(self : DeviceHub, kb : KeyboardState) -> Unit {
  if self.state.keyboard == kb {
    return
  }
  self.state = { ..self.state, keyboard: kb, }
  let snap : Array[(KeyboardState) -> Unit] = []
  for _, cb in self.keyboard_subs {
    snap.push(cb)
  }
  for cb in snap {
    cb(kb)
  }
}

///|
/// Update the active `AccessibilityState` and notify all `accessibility_sub` listeners.
pub fn DeviceHub::set_accessibility(
  self : DeviceHub,
  acc : AccessibilityState,
) -> Unit {
  if self.state.accessibility == acc {
    return
  }
  self.state = { ..self.state, accessibility: acc, }
  let snap : Array[(AccessibilityState) -> Unit] = []
  for _, cb in self.accessibility_subs {
    snap.push(cb)
  }
  for cb in snap {
    cb(acc)
  }
}

///|
/// Update the active `LayoutDirection` (`Ltr`/`Rtl`) and notify all `direction_sub` listeners.
pub fn DeviceHub::set_layout_direction(
  self : DeviceHub,
  dir : LayoutDirection,
) -> Unit {
  if self.state.direction == dir {
    return
  }
  self.state = { ..self.state, direction: dir, }
  let snap : Array[(LayoutDirection) -> Unit] = []
  for _, cb in self.direction_subs {
    snap.push(cb)
  }
  for cb in snap {
    cb(dir)
  }
}

///|
/// Update the recorded `StatusBarStyle` on `self`.
pub fn DeviceHub::set_status_bar_style(
  self : DeviceHub,
  style : StatusBarStyle,
) -> Unit {
  self.state = { ..self.state, status_bar: style, }
}

///|
/// Update the recorded safe-area `Insets` on `self` and notify all `safe_area_sub` listeners.
pub fn DeviceHub::set_safe_area(self : DeviceHub, insets : Insets) -> Unit {
  if self.state.safe_area == insets {
    return
  }
  self.state = { ..self.state, safe_area: insets, }
  let snap : Array[(Insets) -> Unit] = []
  for _, cb in self.safe_area_subs {
    snap.push(cb)
  }
  for cb in snap {
    cb(insets)
  }
}

///|
/// Deliver an incoming OS deep link URL to all `linking_sub` listeners.
pub fn DeviceHub::emit_deep_link(self : DeviceHub, url : String) -> Unit {
  let snap : Array[(String) -> Unit] = []
  for _, cb in self.linking_subs {
    snap.push(cb)
  }
  for cb in snap {
    cb(url)
  }
}

///|
/// Register a low-level back-press handler (`bottom=true` runs after normal screen handlers, e.g. for `NativeRouter`).
/// Returns an unsubscribe closure.
pub fn DeviceHub::register_back_handler(
  self : DeviceHub,
  handler : () -> Bool,
  bottom~ : Bool = false,
) -> () -> Unit {
  let id = @Ui.alloc_id()
  self.back_handlers.push((id, bottom, handler))
  fn() {
    for i = 0; i < self.back_handlers.length(); i = i + 1 {
      if self.back_handlers[i].0 == id {
        ignore(self.back_handlers.remove(i))
        break
      }
    }
  }
}

///|
/// Trigger a platform Back press, running normal handlers in LIFO order first and then bottom handlers (such as `NativeRouter`).
/// Returns `true` if any handler consumed the press, or `false` if the app should exit.
pub fn DeviceHub::trigger_back(self : DeviceHub) -> Bool {
  let normal : Array[() -> Bool] = []
  let bottom_list : Array[() -> Bool] = []
  for entry in self.back_handlers {
    if entry.1 {
      bottom_list.push(entry.2)
    } else {
      normal.push(entry.2)
    }
  }
  let mut i = normal.length() - 1
  while i >= 0 {
    if normal[i]() {
      return true
    }
    i -= 1
  }
  let mut j = bottom_list.length() - 1
  while j >= 0 {
    if bottom_list[j]() {
      return true
    }
    j -= 1
  }
  false
}

///|
/// Subscribe to `ColorScheme` changes on `hub`.
pub fn[Msg, R] DeviceHub::appearance_sub(
  self : DeviceHub,
  to_msg : (ColorScheme) -> Msg,
  key~ : String = "device:appearance",
) -> @Ui.SubItem[Msg, R] {
  @Ui.SubItem::make_sync(key, fn(emit) {
    let id = @Ui.alloc_id()
    self.appearance_subs[id] = fn(s) { emit(to_msg(s)) }
    () => self.appearance_subs.remove(id)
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
    let id = @Ui.alloc_id()
    self.dimensions_subs[id] = fn(d) { emit(to_msg(d)) }
    () => self.dimensions_subs.remove(id)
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
    let id = @Ui.alloc_id()
    self.app_state_subs[id] = fn(st) { emit(to_msg(st)) }
    () => self.app_state_subs.remove(id)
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
    let id = @Ui.alloc_id()
    self.linking_subs[id] = fn(url) { emit(to_msg(url)) }
    () => self.linking_subs.remove(id)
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
    let id = @Ui.alloc_id()
    self.keyboard_subs[id] = fn(kb) { emit(to_msg(kb)) }
    () => self.keyboard_subs.remove(id)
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
    let id = @Ui.alloc_id()
    self.accessibility_subs[id] = fn(acc) { emit(to_msg(acc)) }
    () => self.accessibility_subs.remove(id)
  })
}

///|
/// Read whether the host window is currently active/key (`true` by default).
pub fn DeviceHub::window_active(self : DeviceHub) -> Bool {
  self.window_active_flag
}

///|
/// Update whether the host window is currently active/key and notify all listeners.
pub fn DeviceHub::set_window_active(self : DeviceHub, active : Bool) -> Unit {
  if self.window_active_flag == active {
    return
  }
  self.window_active_flag = active
  let snap : Array[(Bool) -> Unit] = []
  for _, cb in self.window_active_subs {
    snap.push(cb)
  }
  for cb in snap {
    cb(active)
  }
}

///|
/// Read the active `DesignSystemSpec` (e.g. `default`, `shadcn`, `8bit`).
pub fn DeviceHub::design_system(self : DeviceHub) -> DesignSystemSpec {
  self.active_design
}

///|
/// Switch the active `DesignSystemSpec` and notify all listeners.
pub fn DeviceHub::set_design_system(
  self : DeviceHub,
  design : DesignSystemSpec,
) -> Unit {
  self.active_design = design
  let snap : Array[(DesignSystemSpec) -> Unit] = []
  for _, cb in self.design_system_subs {
    snap.push(cb)
  }
  for cb in snap {
    cb(design)
  }
}

///|
/// Read a named subtree theme override (`DesignSystemSpec` and optional forced dark mode).
pub fn DeviceHub::scoped_design(
  self : DeviceHub,
  scope : String,
) -> (DesignSystemSpec, Bool?)? {
  self.scoped_designs.get(scope)
}

///|
/// Snapshot all registered subtree theme overrides as `(scope, design, dark_opt)`.
pub fn DeviceHub::scoped_designs_snapshot(
  self : DeviceHub,
) -> Array[(String, DesignSystemSpec, Bool?)] {
  let out : Array[(String, DesignSystemSpec, Bool?)] = []
  self.scoped_designs.each(fn(scope, entry) {
    out.push((scope, entry.0, entry.1))
  })
  out
}

///|
/// Register or update a named subtree `DesignSystemSpec` override and notify listeners.
pub fn DeviceHub::set_scoped_design(
  self : DeviceHub,
  scope : String,
  design : DesignSystemSpec,
  dark? : Bool,
) -> Unit {
  self.scoped_designs[scope] = (design, dark)
  let snap : Array[(String, DesignSystemSpec, Bool?) -> Unit] = []
  for _, cb in self.scoped_design_subs {
    snap.push(cb)
  }
  for cb in snap {
    cb(scope, design, dark)
  }
}

///|
/// Subscribe to named subtree `DesignSystemSpec` changes on `hub`.
pub fn DeviceHub::on_scoped_design(
  self : DeviceHub,
  cb : (String, DesignSystemSpec, Bool?) -> Unit,
) -> () -> Unit {
  let id = @Ui.alloc_id()
  self.scoped_design_subs[id] = cb
  () => self.scoped_design_subs.remove(id)
}

///|
/// Register a low-level listener for `ColorScheme` changes. Returns an unsubscribe closure.
pub fn DeviceHub::on_color_scheme(
  self : DeviceHub,
  cb : (ColorScheme) -> Unit,
) -> () -> Unit {
  let id = @Ui.alloc_id()
  self.appearance_subs[id] = cb
  () => self.appearance_subs.remove(id)
}

///|
/// Register a low-level listener for window active/key changes. Returns an unsubscribe closure.
pub fn DeviceHub::on_window_active(
  self : DeviceHub,
  cb : (Bool) -> Unit,
) -> () -> Unit {
  let id = @Ui.alloc_id()
  self.window_active_subs[id] = cb
  () => self.window_active_subs.remove(id)
}

///|
/// Register a low-level listener for `DesignSystemSpec` changes. Returns an unsubscribe closure.
pub fn DeviceHub::on_design_system(
  self : DeviceHub,
  cb : (DesignSystemSpec) -> Unit,
) -> () -> Unit {
  let id = @Ui.alloc_id()
  self.design_system_subs[id] = cb
  () => self.design_system_subs.remove(id)
}

///|
/// Register a low-level listener for `AccessibilityState` changes. Returns an unsubscribe closure.
pub fn DeviceHub::on_accessibility(
  self : DeviceHub,
  cb : (AccessibilityState) -> Unit,
) -> () -> Unit {
  let id = @Ui.alloc_id()
  self.accessibility_subs[id] = cb
  () => self.accessibility_subs.remove(id)
}

///|
/// Register a low-level listener for `LayoutDirection` changes. Returns an unsubscribe closure.
pub fn DeviceHub::on_direction(
  self : DeviceHub,
  cb : (LayoutDirection) -> Unit,
) -> () -> Unit {
  let id = @Ui.alloc_id()
  self.direction_subs[id] = cb
  () => self.direction_subs.remove(id)
}

///|
/// Register a low-level listener for safe-area `Insets` changes. Returns an unsubscribe closure.
pub fn DeviceHub::on_safe_area(
  self : DeviceHub,
  cb : (Insets) -> Unit,
) -> () -> Unit {
  let id = @Ui.alloc_id()
  self.safe_area_subs[id] = cb
  () => self.safe_area_subs.remove(id)
}

///|
/// Subscribe to host window active/key changes on `hub`.
pub fn[Msg, R] DeviceHub::window_active_sub(
  self : DeviceHub,
  to_msg : (Bool) -> Msg,
  key~ : String = "device:window_active",
) -> @Ui.SubItem[Msg, R] {
  @Ui.SubItem::make_sync(key, fn(emit) {
    self.on_window_active(fn(a) { emit(to_msg(a)) })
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
    self.on_design_system(fn(d) { emit(to_msg(d)) })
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
    let id = @Ui.alloc_id()
    self.direction_subs[id] = fn(dir) { emit(to_msg(dir)) }
    () => self.direction_subs.remove(id)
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
    self.on_safe_area(fn(ins) { emit(to_msg(ins)) })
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

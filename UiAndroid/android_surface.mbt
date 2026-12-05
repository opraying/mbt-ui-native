///|
/// Native Android (`android.view` / `android.widget` JNI) host surface for
/// `opraying/ui-native`.
///
/// Maps all `@UiNative.NativeKind` widgets and all `NativeProp`s onto real
/// Android `View` / `Widget` objects positioned by `UiNativeReconciler`'s
/// `@Taffy.LayoutTree` engine (`engine_layout = true`) inside
/// `@AndroidWidget.FrameLayout` containers, wraps JNI passes in
/// `@JniRuntime.with_local_frame(512, ...)` so local references never overflow
/// on large flushes, and wires `WindowInsets`, `OnBackInvokedDispatcher`,
/// `AccessibilityManager`, `DisplayMetrics`, `Configuration`, and Activity
/// lifecycle transitions directly into `@UiNative.DeviceHub`.

///|
fn[T] with_jni_frame(body : () -> T) -> T {
  @JniRuntime.with_local_frame(512, body) catch {
    _ => body()
  }
}

///|
priv enum AndroidWidgetKind {
  AFrame(@AndroidWidget.FrameLayout)
  ADivider(@AndroidView.View)
  AScroll(
    @AndroidWidget.FrameLayout,
    @AndroidWidget.ScrollView,
    @AndroidWidget.HorizontalScrollView,
    @AndroidWidget.FrameLayout,
    @ref.Ref[Bool],
  )
  APopover(
    @AndroidWidget.Button,
    @AndroidWidget.PopupWindow,
    @AndroidWidget.FrameLayout,
    @ref.Ref[@AndroidApp.Dialog?],
  )
  AText(@AndroidWidget.TextView, Bool)
  AImage(
    @AndroidWidget.FrameLayout,
    @AndroidWidget.ImageView,
    @AndroidWidget.TextView,
  )
  AButton(@AndroidWidget.Button)
  ARowButton(@AndroidWidget.FrameLayout)
  ACheckbox(@AndroidWidget.CheckBox)
  ASwitch(@AndroidWidget.Switch)
  ASegmented(
    @AndroidWidget.LinearLayout,
    Array[(String, @AndroidWidget.Button)],
  )
  AMenuButton(@AndroidWidget.Button, Array[(String, String)])
  AEditText(@AndroidWidget.EditText, @ref.Ref[String])
  ASlider(@AndroidWidget.SeekBar)
  AProgress(@AndroidWidget.ProgressBar)
  ARefresh(@AndroidWidget.ProgressBar)
  ACustomView(@AndroidView.View)
}

///|
priv struct AndroidNode {
  widget : AndroidWidgetKind
  mut parent_id : Int32?
  children : Array[Int32]
  listener : @ref.Ref[((@UiNativeReconciler.NativeEvent) -> Unit)?]
  syncing : @ref.Ref[Bool]
  disposed : @ref.Ref[Bool]
  // Layout frame tracking (logical dp)
  mut frame_x : Double
  mut frame_y : Double
  mut frame_w : Double
  mut frame_h : Double
  mut leaf_pad_w : Double
  mut leaf_pad_h : Double
  // Visual style state for GradientDrawable
  mut surface : @UiNative.SurfaceToken
  mut corner_radius : Double
  mut has_border : Bool
  mut opacity : Double
  mut pressed : Bool
  mut pressed_surface : @UiNative.SurfaceToken?
  mut pressed_opacity : Double?
  // Typography & widget state
  mut text_role : @UiNative.TextRole
  mut font_size : Double?
  mut font_weight : @UiNative.FontWeight?
  mut color_token : @UiNative.ColorToken
  mut title : String
  mut symbol : String
  mut selected : String
  mut min_val : Double
  mut max_val : Double
  mut step_val : Double
  mut num_val : Double
  mut indeterminate : Bool
  mut is_open : Bool
  mut popover_w : Double
  mut popover_h : Double
  mut testid : String
  // Gesture state
  mut pan_enabled : Bool
  mut pan_threshold : Double
  mut pan_axis : @UiNative.PanAxis
  mut pan_capture : Bool
  mut pan_cancelable : Bool
  mut pan_recognizer : @UiNative.PanRecognizer?
  mut touch_bound : Bool
  mut hover_enabled : Bool
  mut tracked_states : UInt32
  mut hover_bound : Bool
  mut focus_bound : Bool
  mut pull_start_y : Double?
  mut pull_triggered : Bool
}

///|
/// Native Android host surface backing `@UiNativeReconciler.HostOps[Int32]`.
pub struct AndroidSurface {
  priv activity : @AndroidApp.Activity
  priv root_frame : @AndroidWidget.FrameLayout
  priv mut next_id : Int32
  priv nodes : Map[Int32, AndroidNode]
  priv testids : Map[String, Int32]
  priv custom_views : Map[String, @UiNativeReconciler.CustomViewSpec[Int32]]
  priv mut density : Double
  priv mut dark_mode : Bool
  priv mut safe_insets : @UiNative.Insets
  priv device_hub : @UiNative.DeviceHub?
  priv mut share_handler : ((String) -> Bool)?
  priv mut relayout_cb : (() -> Unit)?
  priv mut back_callback : @AndroidWindow.OnBackInvokedCallback?
  priv mut closed : Bool
}

///|
fn AndroidNode::outer_view(self : AndroidNode) -> @AndroidView.View {
  match self.widget {
    AFrame(fl) => fl.as_view()
    ADivider(v) => v
    AScroll(outer, _, _, _, _) => outer.as_view()
    APopover(btn, _, _, _) => btn.as_view()
    AText(tv, _) => tv.as_view()
    AImage(fl, _, _) => fl.as_view()
    AButton(btn) => btn.as_view()
    ARowButton(fl) => fl.as_view()
    ACheckbox(cb) => cb.as_view()
    ASwitch(sw) => sw.as_view()
    ASegmented(ll, _) => ll.as_view()
    AMenuButton(btn, _) => btn.as_view()
    AEditText(et, _) => et.as_view()
    ASlider(sb) => sb.as_view()
    AProgress(pb) => pb.as_view()
    ARefresh(pb) => pb.as_view()
    ACustomView(v) => v
  }
}

///|
fn AndroidNode::container_frame(
  self : AndroidNode,
) -> @AndroidWidget.FrameLayout? {
  match self.widget {
    AFrame(fl) => Some(fl)
    AScroll(_, _, _, inner, _) => Some(inner)
    APopover(_, _, inner, _) => Some(inner)
    ARowButton(fl) => Some(fl)
    _ => None
  }
}

///|
fn emit_node_event(
  disposed : @ref.Ref[Bool],
  syncing : @ref.Ref[Bool],
  listener : @ref.Ref[((@UiNativeReconciler.NativeEvent) -> Unit)?],
  ev : @UiNativeReconciler.NativeEvent,
) -> Unit {
  if disposed.val || syncing.val {
    return
  }
  match listener.val {
    Some(cb) => cb(ev)
    None => ()
  }
}

///|
fn new_android_node(widget : AndroidWidgetKind) -> AndroidNode {
  {
    widget,
    parent_id: None,
    children: [],
    listener: @ref.Ref(None),
    syncing: @ref.Ref(false),
    disposed: @ref.Ref(false),
    frame_x: 0.0,
    frame_y: 0.0,
    frame_w: 0.0,
    frame_h: 0.0,
    leaf_pad_w: 0.0,
    leaf_pad_h: 0.0,
    surface: @UiNative.SurfaceToken::None,
    corner_radius: 0.0,
    has_border: false,
    opacity: 1.0,
    pressed: false,
    pressed_surface: None,
    pressed_opacity: None,
    text_role: @UiNative.TextRole::Body,
    font_size: None,
    font_weight: None,
    color_token: @UiNative.ColorToken::Primary,
    title: "",
    symbol: "",
    selected: "",
    min_val: 0.0,
    max_val: 1.0,
    step_val: 0.01,
    num_val: 0.0,
    indeterminate: false,
    is_open: false,
    popover_w: 320.0,
    popover_h: 240.0,
    testid: "",
    pan_enabled: false,
    pan_threshold: 8.0,
    pan_axis: @UiNative.PanAxis::Any,
    pan_capture: false,
    pan_cancelable: true,
    pan_recognizer: None,
    touch_bound: false,
    hover_enabled: false,
    tracked_states: 0U,
    hover_bound: false,
    focus_bound: false,
    pull_start_y: None,
    pull_triggered: false,
  }
}

///|
fn read_activity_density_and_dark(
  activity : @AndroidApp.Activity,
) -> (Double, Bool, @UiNative.LayoutDirection, Double, Double) {
  let mut density = 1.0
  let mut vw = 412.0
  let mut vh = 915.0
  let mut dark = false
  let mut dir = @UiNative.LayoutDirection::Ltr
  let res = activity.resources()
  match res.display_metrics() {
    Some(dm) => {
      let d = dm.get_density().to_double()
      if d > 0.0 {
        density = d
      }
      let wp = dm.get_width_pixels()
      let hp = dm.get_height_pixels()
      if wp > 0 {
        vw = px_to_dp(wp, density)
      }
      if hp > 0 {
        vh = px_to_dp(hp, density)
      }
    }
    None => ()
  }
  match res.configuration() {
    Some(cfg) => {
      let night = cfg.get_ui_mode() &
        @AndroidContentRes.Configuration_UI_MODE_NIGHT_MASK
      dark = night == @AndroidContentRes.Configuration_UI_MODE_NIGHT_YES
      if cfg.layout_direction() == 1 {
        dir = @UiNative.LayoutDirection::Rtl
      }
    }
    None => ()
  }
  (density, dark, dir, vw, vh)
}

///|
fn read_accessibility_state(
  activity : @AndroidApp.Activity,
) -> @UiNative.AccessibilityState {
  let mut screen_reader = false
  match
    activity.get_system_service(@AndroidContent.Context_ACCESSIBILITY_SERVICE) {
    Some(obj) =>
      match @AndroidViewAccessibility.AccessibilityManager::cast(obj) {
        Some(am) =>
          screen_reader = am.is_enabled() && am.is_touch_exploration_enabled()
        None => ()
      }
    None => ()
  }
  {
    reduce_motion: false,
    screen_reader,
    bold_text: false,
    high_contrast: false,
  }
}

///|
/// Create a new `AndroidSurface` hosting a root `@AndroidWidget.FrameLayout`
/// attached to `activity`.
pub fn AndroidSurface::new(
  activity : @AndroidApp.Activity,
  device_hub? : @UiNative.DeviceHub,
) -> AndroidSurface {
  with_jni_frame(fn() {
    let (density, dark_mode, direction, vw, vh) = read_activity_density_and_dark(
      activity,
    )
    let root_frame = @AndroidWidget.FrameLayout::new(activity)
    let root_lp = @AndroidWidget.FrameLayout_LayoutParams::new(
      @AndroidView.ViewGroup_LayoutParams_MATCH_PARENT,
      @AndroidView.ViewGroup_LayoutParams_MATCH_PARENT,
    )
    root_frame.set_layout_params(root_lp)
    root_frame.set_background_color(surface_argb(Window, dark=dark_mode))
    activity.set_content_view(root_frame.as_view())

    let root_node = new_android_node(AFrame(root_frame))
    root_node.surface = @UiNative.SurfaceToken::Window
    let nodes : Map[Int32, AndroidNode] = Map([(0, root_node)])
    let surface : AndroidSurface = {
      activity,
      root_frame,
      next_id: 1,
      nodes,
      testids: Map([]),
      custom_views: Map([]),
      density,
      dark_mode,
      safe_insets: @UiNative.Insets::zero(),
      device_hub,
      share_handler: None,
      relayout_cb: None,
      back_callback: None,
      closed: false,
    }
    match device_hub {
      Some(hub) => {
        hub.set_color_scheme(if dark_mode { Dark } else { Light })
        hub.set_layout_direction(direction)
        hub.set_dimensions({ width: vw, height: vh, scale: density, })
        hub.set_accessibility(read_accessibility_state(activity))
        hub.set_app_state(Active)
      }
      None => ()
    }
    surface.attach_system_listeners()
    surface
  })
}

///|
fn AndroidSurface::attach_system_listeners(self : AndroidSurface) -> Unit {
  // 1. WindowInsets listener (systemBars + IME keyboard height -> DeviceHub + relayout)
  try {
    let insets_listener = @AndroidView.View_OnApplyWindowInsetsListener::implement(fn(
        _view,
        insets,
      ) {
        if self.closed {
          return insets
        }
        let (in_l, in_t, in_r, in_b, ime_b) = if @AndroidView.WindowInsets::get_insets_available() &&
          @AndroidView.WindowInsets_Type::system_bars_available() &&
          @AndroidView.WindowInsets_Type::ime_available() {
          try {
            let bars = insets.get_insets(
              @AndroidView.WindowInsets_Type::system_bars(),
            )
            let ime = insets.get_insets(@AndroidView.WindowInsets_Type::ime())
            (
              bars.get_left(),
              bars.get_top(),
              bars.get_right(),
              bars.get_bottom(),
              ime.get_bottom(),
            )
          } catch {
            _ =>
              (
                insets.system_window_inset_left(),
                insets.system_window_inset_top(),
                insets.system_window_inset_right(),
                insets.system_window_inset_bottom(),
                0,
              )
          }
        } else {
          (
            insets.system_window_inset_left(),
            insets.system_window_inset_top(),
            insets.system_window_inset_right(),
            insets.system_window_inset_bottom(),
            0,
          )
        }
        let d = self.density
        self.safe_insets = @UiNative.Insets::make(
          top=px_to_dp(in_t, d),
          right=px_to_dp(in_r, d),
          bottom=px_to_dp(in_b, d),
          left=px_to_dp(in_l, d),
        )
        let kb_px = if ime_b > in_b { ime_b - in_b } else { 0 }
        let kb_dp = px_to_dp(kb_px, d)
        match self.device_hub {
          Some(hub) =>
            hub.set_keyboard({
              visible: kb_dp > 0.0,
              height: kb_dp,
              animation_duration_ms: 250.0,
            })
          None => ()
        }
        match self.relayout_cb {
          Some(cb) => cb()
          None => ()
        }
        insets
      },
    )
    self.root_frame.set_on_apply_window_insets_listener(insets_listener)
    self.root_frame.request_apply_insets()
  } catch {
    _ => ()
  }

  // 2. Layout change listener (orientation / split-screen resize -> DeviceHub + relayout)
  try {
    let layout_listener = @AndroidView.View_OnLayoutChangeListener::implement(fn(
      _v,
      left,
      top,
      right,
      bottom,
      old_left,
      old_top,
      old_right,
      old_bottom,
    ) {
      if self.closed {
        return
      }
      let w_px = right - left
      let h_px = bottom - top
      let old_w = old_right - old_left
      let old_h = old_bottom - old_top
      if w_px > 0 && h_px > 0 && (w_px != old_w || h_px != old_h) {
        let vw = px_to_dp(w_px, self.density)
        let vh = px_to_dp(h_px, self.density)
        match self.device_hub {
          Some(hub) =>
            hub.set_dimensions({ width: vw, height: vh, scale: self.density, })
          None => ()
        }
        match self.relayout_cb {
          Some(cb) => cb()
          None => ()
        }
      }
    })
    self.root_frame.add_on_layout_change_listener(layout_listener)
  } catch {
    _ => ()
  }

  // 3. Predictive Back / BackHandler (Android 13+ OnBackInvokedDispatcher -> DeviceHub)
  if @AndroidApp.Activity::on_back_invoked_dispatcher_available() &&
    @AndroidWindow.OnBackInvokedDispatcher::register_on_back_invoked_callback_available() {
    try {
      let dispatcher = self.activity.on_back_invoked_dispatcher()
      let back_cb = @AndroidWindow.OnBackInvokedCallback::implement(fn() {
        ignore(self.handle_back_pressed())
      })
      dispatcher.register_on_back_invoked_callback(
        @AndroidWindow.OnBackInvokedDispatcher_PRIORITY_DEFAULT,
        back_cb,
      )
      self.back_callback = Some(back_cb)
    } catch {
      _ => ()
    }
  }
}

///|
/// Register a custom native view implementation (`define_view`) for
/// `NativeKind::Custom(name)`.
pub fn AndroidSurface::define_view(
  self : AndroidSurface,
  name : String,
  spec : @UiNativeReconciler.CustomViewSpec[Int32],
) -> Unit {
  self.custom_views[name] = spec
}

///|
/// Wrap an arbitrary `@AndroidView.View` into a managed `AndroidSurface` node
/// ID for use inside `CustomViewSpec::create`.
pub fn AndroidSurface::register_view(
  self : AndroidSurface,
  view : @AndroidView.View,
) -> Int32 {
  let id = self.next_id
  self.next_id += 1
  self.nodes[id] = new_android_node(ACustomView(view))
  id
}

///|
/// Register an optional custom share handler overriding Android's `ACTION_SEND`
/// chooser `Intent`.
pub fn AndroidSurface::set_share_handler(
  self : AndroidSurface,
  handler : ((String) -> Bool)?,
) -> Unit {
  self.share_handler = handler
}

///|
/// Return the root node identifier (`0`).
pub fn AndroidSurface::root_id(self : AndroidSurface) -> Int32 {
  ignore(self)
  0
}

///|
/// Return the display density multiplier read from `DisplayMetrics`.
pub fn AndroidSurface::density(self : AndroidSurface) -> Double {
  self.density
}

///|
/// Return `true` when Android dark mode (`UI_MODE_NIGHT_YES`) is active.
pub fn AndroidSurface::is_dark(self : AndroidSurface) -> Bool {
  self.dark_mode
}

///|
/// Look up the host node ID registered with `testid`, if present.
pub fn AndroidSurface::node_by_testid(
  self : AndroidSurface,
  testid : String,
) -> Int32? {
  self.testids.get(testid)
}

///|
/// Return the underlying `@AndroidView.View` for host node `id`, if present.
pub fn AndroidSurface::view_of(
  self : AndroidSurface,
  id : Int32,
) -> @AndroidView.View? {
  match self.nodes.get(id) {
    Some(node) => Some(node.outer_view())
    None => None
  }
}

///|
/// Dispatch a hardware/gesture Back press through `DeviceHub::trigger_back()`.
/// Finishes the `Activity` when no MoonBit handler consumes the event.
pub fn AndroidSurface::handle_back_pressed(self : AndroidSurface) -> Bool {
  if self.closed {
    return false
  }
  let handled = match self.device_hub {
    Some(hub) => hub.trigger_back()
    None => false
  }
  if !handled {
    with_jni_frame(fn() { self.activity.finish() })
  }
  handled
}

///|
/// Notify `DeviceHub` that the hosting `Activity` resumed into the foreground
/// and refresh accessibility / configuration state.
pub fn AndroidSurface::on_resume(self : AndroidSurface) -> Unit {
  if self.closed {
    return
  }
  with_jni_frame(fn() {
    let (density, dark, dir, vw, vh) = read_activity_density_and_dark(
      self.activity,
    )
    self.density = density
    self.dark_mode = dark
    match self.device_hub {
      Some(hub) => {
        hub.set_color_scheme(if dark { Dark } else { Light })
        hub.set_layout_direction(dir)
        hub.set_dimensions({ width: vw, height: vh, scale: density, })
        hub.set_accessibility(read_accessibility_state(self.activity))
        hub.set_app_state(Active)
      }
      None => ()
    }
  })
}

///|
/// Notify `DeviceHub` that the hosting `Activity` paused (`Inactive`).
pub fn AndroidSurface::on_pause(self : AndroidSurface) -> Unit {
  match self.device_hub {
    Some(hub) => hub.set_app_state(Inactive)
    None => ()
  }
}

///|
/// Notify `DeviceHub` that the hosting `Activity` moved to the background.
pub fn AndroidSurface::on_stop(self : AndroidSurface) -> Unit {
  match self.device_hub {
    Some(hub) => hub.set_app_state(Background)
    None => ()
  }
}

///|
/// Dispose listeners, dismiss any open popups/dialogs, and detach the surface.
pub fn AndroidSurface::close(self : AndroidSurface) -> Unit {
  if self.closed {
    return
  }
  self.closed = true
  self.relayout_cb = None
  with_jni_frame(fn() {
    for _id, node in self.nodes {
      node.disposed.val = true
      node.listener.val = None
      match node.widget {
        APopover(_, pop, _, dlg_ref) => {
          pop.dismiss()
          match dlg_ref.val {
            Some(dlg) => {
              dlg.dismiss()
              dlg_ref.val = None
            }
            None => ()
          }
        }
        _ => ()
      }
    }
    self.root_frame.remove_all_views()
    self.nodes.clear()
    self.testids.clear()
    match self.back_callback {
      Some(cb) => {
        if @AndroidApp.Activity::on_back_invoked_dispatcher_available() {
          try {
            let dispatcher = self.activity.on_back_invoked_dispatcher()
            dispatcher.unregister_on_back_invoked_callback(cb)
          } catch {
            _ => ()
          }
        }
        self.back_callback = None
      }
      None => ()
    }
  })
}

///|
fn AndroidSurface::px(self : AndroidSurface, dp : Double) -> Int32 {
  dp_to_px(dp, self.density)
}

///|
fn AndroidSurface::apply_background(
  self : AndroidSurface,
  node : AndroidNode,
) -> Unit {
  let effective_surface = if node.pressed {
    match node.pressed_surface {
      Some(ps) => ps
      None => node.surface
    }
  } else {
    node.surface
  }
  let bg_color = surface_argb(effective_surface, dark=self.dark_mode)
  let needs_drawable = effective_surface != None ||
    node.corner_radius > 0.0 ||
    node.has_border
  let outer = node.outer_view()
  if needs_drawable {
    let gd = @AndroidGraphicsDrawable.GradientDrawable::new()
    gd.set_shape(@AndroidGraphicsDrawable.GradientDrawable_RECTANGLE)
    gd.set_color(bg_color)
    if node.corner_radius > 0.0 {
      gd.set_corner_radius(
        Float::from_double(self.px(node.corner_radius).to_double()),
      )
    }
    if node.has_border {
      let stroke_px = self.px(1.0).max(1)
      gd.set_stroke(stroke_px, border_argb(dark=self.dark_mode))
    }
    outer.set_background(gd.as_drawable())
  } else {
    match node.widget {
      ADivider(v) => v.set_background_color(border_argb(dark=self.dark_mode))
      AFrame(_) | ARowButton(_) | AScroll(_, _, _, _, _) =>
        outer.set_background_color(0x00000000)
      _ => ()
    }
  }
}

///|
fn AndroidSurface::apply_opacity(node : AndroidNode) -> Unit {
  let eff = if node.pressed {
    match node.pressed_opacity {
      Some(po) => po
      None => node.opacity
    }
  } else {
    node.opacity
  }
  node.outer_view().set_alpha(Float::from_double(clamp_double(eff, 0.0, 1.0)))
}

///|
fn AndroidSurface::apply_text_style(
  self : AndroidSurface,
  tv : @AndroidWidget.TextView,
  node : AndroidNode,
) -> Unit {
  let size_sp = match node.font_size {
    Some(fs) if fs > 0.0 => fs
    _ => node.text_role.default_font_size()
  }
  tv.set_text_size_int_float(
    @AndroidUtil.TypedValue_COMPLEX_UNIT_SP,
    Float::from_double(size_sp),
  )
  let weight = match node.font_weight {
    Some(w) => w
    None => node.text_role.default_weight()
  }
  let style_bits = match weight {
    Bold | Semibold => @AndroidGraphics.Typeface_BOLD
    Regular | Medium => @AndroidGraphics.Typeface_NORMAL
  }
  let base_tf = match node.text_role {
    Mono => @AndroidGraphics.Typeface::get_monospace()
    _ => @AndroidGraphics.Typeface::get_sans_serif()
  }
  tv.set_typeface_int(base_tf, style_bits)
  tv.set_text_color(color_argb(node.color_token, dark=self.dark_mode))
}

///|
fn AndroidSurface::apply_button_label(node : AndroidNode) -> Unit {
  let text = if node.symbol.is_empty() {
    node.title
  } else {
    let glyph = sf_symbol_to_glyph(node.symbol)
    if node.title.is_empty() {
      glyph
    } else {
      glyph + " " + node.title
    }
  }
  match node.widget {
    AButton(btn) => btn.set_text(text)
    AMenuButton(btn, _) =>
      btn.set_text(if text.is_empty() { "▾" } else { text + " ▾" })
    APopover(btn, _, _, _) => {
      btn.set_text(text)
      btn.set_visibility(
        if text.is_empty() {
          @AndroidView.View_GONE
        } else {
          @AndroidView.View_VISIBLE
        },
      )
    }
    _ => ()
  }
}

///|
fn normalize_android_keycode(keycode : Int32) -> String? {
  if keycode == @AndroidView.KeyEvent_KEYCODE_ENTER {
    Some("Enter")
  } else if keycode == @AndroidView.KeyEvent_KEYCODE_ESCAPE {
    Some("Escape")
  } else if keycode == @AndroidView.KeyEvent_KEYCODE_TAB {
    Some("Tab")
  } else if keycode == @AndroidView.KeyEvent_KEYCODE_DEL {
    Some("Backspace")
  } else if keycode == @AndroidView.KeyEvent_KEYCODE_FORWARD_DEL {
    Some("Delete")
  } else if keycode == @AndroidView.KeyEvent_KEYCODE_DPAD_UP {
    Some("ArrowUp")
  } else if keycode == @AndroidView.KeyEvent_KEYCODE_DPAD_DOWN {
    Some("ArrowDown")
  } else if keycode == @AndroidView.KeyEvent_KEYCODE_DPAD_LEFT {
    Some("ArrowLeft")
  } else if keycode == @AndroidView.KeyEvent_KEYCODE_DPAD_RIGHT {
    Some("ArrowRight")
  } else if keycode == @AndroidView.KeyEvent_KEYCODE_MOVE_HOME {
    Some("Home")
  } else if keycode == @AndroidView.KeyEvent_KEYCODE_MOVE_END {
    Some("End")
  } else if keycode == @AndroidView.KeyEvent_KEYCODE_PAGE_UP {
    Some("PageUp")
  } else if keycode == @AndroidView.KeyEvent_KEYCODE_PAGE_DOWN {
    Some("PageDown")
  } else {
    None
  }
}

///|
fn AndroidSurface::ensure_touch_listener(
  self : AndroidSurface,
  id : Int32,
  node : AndroidNode,
) -> Unit {
  if node.touch_bound {
    return
  }
  node.touch_bound = true
  let outer = node.outer_view()
  try {
    let listener = @AndroidView.View_OnTouchListener::implement(fn(_v, ev_opt) {
      match (ev_opt, self.nodes.get(id)) {
        (Some(ev), Some(n)) => {
          if n.disposed.val {
            return false
          }
          let action = ev.action_masked()
          let x_dp = px_to_dp(
            ev.raw_x().to_double().round().to_int(),
            self.density,
          )
          let y_dp = px_to_dp(
            ev.raw_y().to_double().round().to_int(),
            self.density,
          )
          let t_ms = ev.event_time().to_double()
          let is_pressable = match n.widget {
            AButton(_) | ARowButton(_) => true
            _ => n.pressed_surface is Some(_) || n.pressed_opacity is Some(_)
          }
          if action == @AndroidView.MotionEvent_ACTION_DOWN {
            if is_pressable {
              n.pressed = true
              self.apply_background(n)
              AndroidSurface::apply_opacity(n)
              emit_node_event(n.disposed, n.syncing, n.listener, PressIn)
            }
            emit_node_event(
              n.disposed,
              n.syncing,
              n.listener,
              PointerDown(x_dp, y_dp, t_ms),
            )
            if n.pan_enabled {
              let rec = @UiNative.PanRecognizer::new(
                config=@UiNative.PanConfig::make(
                  threshold=n.pan_threshold,
                  axis=n.pan_axis,
                  capture=n.pan_capture,
                  cancelable=n.pan_cancelable,
                ),
              )
              n.pan_recognizer = Some(rec)
              match rec.on_down(x_dp, y_dp, t_ms) {
                Some((phase, g)) =>
                  emit_node_event(
                    n.disposed,
                    n.syncing,
                    n.listener,
                    Pan(phase, g),
                  )
                None => ()
              }
            }
            // Pull-to-refresh start tracking on Scroll containers
            match n.widget {
              AScroll(_, _, _, _, _) => {
                n.pull_start_y = Some(y_dp)
                n.pull_triggered = false
              }
              _ => ()
            }
          } else if action == @AndroidView.MotionEvent_ACTION_MOVE {
            emit_node_event(
              n.disposed,
              n.syncing,
              n.listener,
              PointerMove(x_dp, y_dp, t_ms),
            )
            match n.pan_recognizer {
              Some(rec) =>
                match rec.on_move(x_dp, y_dp, t_ms) {
                  Some((phase, g)) =>
                    emit_node_event(
                      n.disposed,
                      n.syncing,
                      n.listener,
                      Pan(phase, g),
                    )
                  None => ()
                }
              None => ()
            }
            match (n.widget, n.pull_start_y) {
              (AScroll(_, sv, _, _, is_h), Some(start_y)) =>
                if !is_h.val && !n.pull_triggered && y_dp - start_y >= 72.0 {
                  ignore(sv)
                  for cid in n.children {
                    match self.nodes.get(cid) {
                      Some(child) =>
                        match child.widget {
                          ARefresh(_) => {
                            n.pull_triggered = true
                            emit_node_event(
                              child.disposed,
                              child.syncing,
                              child.listener,
                              Refresh,
                            )
                          }
                          _ => ()
                        }
                      None => ()
                    }
                  }
                }
              _ => ()
            }
          } else if action == @AndroidView.MotionEvent_ACTION_UP {
            if is_pressable && n.pressed {
              n.pressed = false
              self.apply_background(n)
              AndroidSurface::apply_opacity(n)
              emit_node_event(n.disposed, n.syncing, n.listener, PressOut)
            }
            emit_node_event(
              n.disposed,
              n.syncing,
              n.listener,
              PointerUp(x_dp, y_dp, t_ms),
            )
            match n.pan_recognizer {
              Some(rec) => {
                match rec.on_up(x_dp, y_dp, t_ms) {
                  Some((phase, g)) =>
                    emit_node_event(
                      n.disposed,
                      n.syncing,
                      n.listener,
                      Pan(phase, g),
                    )
                  None => ()
                }
                n.pan_recognizer = None
              }
              None => ()
            }
            n.pull_start_y = None
            n.pull_triggered = false
          } else if action == @AndroidView.MotionEvent_ACTION_CANCEL {
            if is_pressable && n.pressed {
              n.pressed = false
              self.apply_background(n)
              AndroidSurface::apply_opacity(n)
              emit_node_event(n.disposed, n.syncing, n.listener, PressOut)
            }
            emit_node_event(n.disposed, n.syncing, n.listener, PointerCancel)
            match n.pan_recognizer {
              Some(rec) => {
                match rec.cancel() {
                  Some((phase, g)) =>
                    emit_node_event(
                      n.disposed,
                      n.syncing,
                      n.listener,
                      Pan(phase, g),
                    )
                  None => ()
                }
                n.pan_recognizer = None
              }
              None => ()
            }
            n.pull_start_y = None
            n.pull_triggered = false
          }
          // Return false so Android click/scroll/focus handling still proceeds
          // unless pan explicitly captured the gesture.
          match n.pan_recognizer {
            Some(rec) => n.pan_capture && rec.is_claimed()
            None => false
          }
        }
        _ => false
      }
    })
    outer.set_on_touch_listener(listener)
  } catch {
    _ => ()
  }
}

///|
fn AndroidSurface::create_node(
  self : AndroidSurface,
  kind : @UiNative.NativeKind,
) -> Int32 {
  with_jni_frame(fn() {
    let id = self.next_id
    self.next_id += 1
    let act = self.activity
    let node = match kind {
      Root | VStack | HStack | ZStack | Grid | Spacer | Custom(_) => {
        let fl = @AndroidWidget.FrameLayout::new(act)
        new_android_node(AFrame(fl))
      }
      Divider => {
        let v = @AndroidView.View::new(act)
        v.set_background_color(border_argb(dark=self.dark_mode))
        new_android_node(ADivider(v))
      }
      Scroll => {
        let outer = @AndroidWidget.FrameLayout::new(act)
        let sv = @AndroidWidget.ScrollView::new(act)
        sv.set_fill_viewport(true)
        let hsv = @AndroidWidget.HorizontalScrollView::new(act)
        hsv.set_fill_viewport(true)
        let inner = @AndroidWidget.FrameLayout::new(act)
        let inner_lp = @AndroidWidget.FrameLayout_LayoutParams::new(
          @AndroidView.ViewGroup_LayoutParams_MATCH_PARENT,
          @AndroidView.ViewGroup_LayoutParams_WRAP_CONTENT,
        )
        sv.add_view_layout_params(inner.as_view(), inner_lp)
        let sv_lp = @AndroidWidget.FrameLayout_LayoutParams::new(
          @AndroidView.ViewGroup_LayoutParams_MATCH_PARENT,
          @AndroidView.ViewGroup_LayoutParams_MATCH_PARENT,
        )
        outer.add_view_layout_params(sv.as_view(), sv_lp)
        let is_horiz = @ref.Ref(false)
        let n = new_android_node(AScroll(outer, sv, hsv, inner, is_horiz))
        let disp = n.disposed
        let sync = n.syncing
        let lis = n.listener
        try {
          let sv_scroll = @AndroidView.View_OnScrollChangeListener::implement(fn(
            _v,
            sx,
            sy,
            _osx,
            _osy,
          ) {
            emit_node_event(
              disp,
              sync,
              lis,
              Scroll(px_to_dp(sx, self.density), px_to_dp(sy, self.density)),
            )
          })
          sv.as_view().set_on_scroll_change_listener(sv_scroll)
          let hsv_scroll = @AndroidView.View_OnScrollChangeListener::implement(fn(
            _v,
            sx,
            sy,
            _osx,
            _osy,
          ) {
            emit_node_event(
              disp,
              sync,
              lis,
              Scroll(px_to_dp(sx, self.density), px_to_dp(sy, self.density)),
            )
          })
          hsv.as_view().set_on_scroll_change_listener(hsv_scroll)
        } catch {
          _ => ()
        }
        n
      }
      Popover => {
        let btn = @AndroidWidget.Button::new(act)
        let inner = @AndroidWidget.FrameLayout::new(act)
        let pop = @AndroidWidget.PopupWindow::new()
        pop.set_content_view(inner.as_view())
        pop.set_focusable(true)
        pop.set_outside_touchable(true)
        let dlg_ref : @ref.Ref[@AndroidApp.Dialog?] = @ref.Ref(None)
        let n = new_android_node(APopover(btn, pop, inner, dlg_ref))
        let disp = n.disposed
        let sync = n.syncing
        let lis = n.listener
        try {
          let click = @AndroidView.View_OnClickListener::implement(fn(_v) {
            emit_node_event(disp, sync, lis, Press)
          })
          btn.as_view().set_on_click_listener(Some(click))
          let on_dismiss = @AndroidWidget.PopupWindow_OnDismissListener::implement(fn() {
              emit_node_event(disp, sync, lis, Dismiss)
            },
          )
          pop.set_on_dismiss_listener(on_dismiss)
        } catch {
          _ => ()
        }
        n
      }
      Label | Paragraph | Icon => {
        let tv = @AndroidWidget.TextView::new(act)
        let is_icon = kind == Icon
        let n = new_android_node(AText(tv, is_icon))
        tv.set_single_line_bool(false)
        if is_icon {
          tv.set_gravity(@AndroidView.Gravity_CENTER)
        }
        self.apply_text_style(tv, n)
        n
      }
      Image => {
        let fl = @AndroidWidget.FrameLayout::new(act)
        let iv = @AndroidWidget.ImageView::new(act)
        let tv = @AndroidWidget.TextView::new(act)
        tv.set_gravity(@AndroidView.Gravity_CENTER)
        tv.set_visibility(@AndroidView.View_GONE)
        let lp1 = @AndroidWidget.FrameLayout_LayoutParams::new(
          @AndroidView.ViewGroup_LayoutParams_MATCH_PARENT,
          @AndroidView.ViewGroup_LayoutParams_MATCH_PARENT,
        )
        let lp2 = @AndroidWidget.FrameLayout_LayoutParams::new(
          @AndroidView.ViewGroup_LayoutParams_MATCH_PARENT,
          @AndroidView.ViewGroup_LayoutParams_MATCH_PARENT,
        )
        fl.add_view_layout_params(iv.as_view(), lp1)
        fl.add_view_layout_params(tv.as_view(), lp2)
        new_android_node(AImage(fl, iv, tv))
      }
      Button => {
        let btn = @AndroidWidget.Button::new(act)
        let n = new_android_node(AButton(btn))
        let disp = n.disposed
        let sync = n.syncing
        let lis = n.listener
        try {
          let click = @AndroidView.View_OnClickListener::implement(fn(_v) {
            emit_node_event(disp, sync, lis, Press)
          })
          btn.as_view().set_on_click_listener(Some(click))
        } catch {
          _ => ()
        }
        n
      }
      RowButton => {
        let fl = @AndroidWidget.FrameLayout::new(act)
        fl.as_view().set_clickable(true)
        let n = new_android_node(ARowButton(fl))
        let disp = n.disposed
        let sync = n.syncing
        let lis = n.listener
        try {
          let click = @AndroidView.View_OnClickListener::implement(fn(_v) {
            emit_node_event(disp, sync, lis, Press)
          })
          fl.as_view().set_on_click_listener(Some(click))
        } catch {
          _ => ()
        }
        n
      }
      Checkbox => {
        let cb = @AndroidWidget.CheckBox::new(act)
        cb.set_text_color(color_argb(Primary, dark=self.dark_mode))
        let n = new_android_node(ACheckbox(cb))
        let disp = n.disposed
        let sync = n.syncing
        let lis = n.listener
        try {
          let l = @AndroidWidget.CompoundButton_OnCheckedChangeListener::implement(fn(
              _b,
              checked,
            ) {
              emit_node_event(disp, sync, lis, ChangeBool(checked))
            },
          )
          cb.set_on_checked_change_listener(Some(l))
        } catch {
          _ => ()
        }
        n
      }
      Switch => {
        let sw = @AndroidWidget.Switch::new(act)
        sw.set_text_color(color_argb(Primary, dark=self.dark_mode))
        let n = new_android_node(ASwitch(sw))
        let disp = n.disposed
        let sync = n.syncing
        let lis = n.listener
        try {
          let l = @AndroidWidget.CompoundButton_OnCheckedChangeListener::implement(fn(
              _b,
              checked,
            ) {
              emit_node_event(disp, sync, lis, ChangeBool(checked))
            },
          )
          sw.set_on_checked_change_listener(Some(l))
        } catch {
          _ => ()
        }
        n
      }
      Segmented => {
        let ll = @AndroidWidget.LinearLayout::new(act)
        ll.set_orientation(@AndroidWidget.LinearLayout_HORIZONTAL)
        new_android_node(ASegmented(ll, []))
      }
      MenuButton => {
        let btn = @AndroidWidget.Button::new(act)
        let items : Array[(String, String)] = []
        let n = new_android_node(AMenuButton(btn, items))
        let disp = n.disposed
        let sync = n.syncing
        let lis = n.listener
        try {
          let click = @AndroidView.View_OnClickListener::implement(fn(_v) {
            if disp.val {
              return
            }
            let pm = @AndroidWidget.PopupMenu::new(act, btn.as_view())
            match pm.menu() {
              Some(menu) =>
                for i = 0; i < items.length(); i = i + 1 {
                  ignore(
                    menu.add_int_int_int_char_sequence(0, i, i, items[i].1),
                  )
                }
              None => ()
            }
            try {
              let item_click = @AndroidWidget.PopupMenu_OnMenuItemClickListener::implement(fn(
                  mi_opt,
                ) {
                  match mi_opt {
                    Some(mi) => {
                      let idx = mi.item_id()
                      if idx >= 0 && idx < items.length() {
                        emit_node_event(
                          disp,
                          sync,
                          lis,
                          ChangeStr(items[idx].0),
                        )
                        true
                      } else {
                        false
                      }
                    }
                    None => false
                  }
                },
              )
              pm.set_on_menu_item_click_listener(item_click)
            } catch {
              _ => ()
            }
            pm.show()
          })
          btn.as_view().set_on_click_listener(Some(click))
        } catch {
          _ => ()
        }
        n
      }
      TextField | SearchField => {
        let et = @AndroidWidget.EditText::new(act)
        et.set_single_line_bool(true)
        et.set_text_color(color_argb(Primary, dark=self.dark_mode))
        let shown = @ref.Ref("")
        let n = new_android_node(AEditText(et, shown))
        let disp = n.disposed
        let sync = n.syncing
        let lis = n.listener
        // Controlled-widget TextWatcher via @JniRuntime.implement with Ref[Bool] syncing guard
        try {
          let proxy = @JniRuntime.implement([b"android/text/TextWatcher"], fn(
            name,
            args,
          ) {
            if name == "afterTextChanged" && args.length() > 0 {
              match args[0] {
                Some(obj) => {
                  let text = @AndroidText.Editable::from_jobject(obj).to_string_()
                  shown.val = text
                  emit_node_event(disp, sync, lis, Edit(text))
                }
                None => ()
              }
            }
            None
          })
          let watcher = @AndroidText.TextWatcher::from_jobject(proxy)
          et.add_text_changed_listener(watcher)
        } catch {
          _ => ()
        }
        // KeyDown listener for Enter / Escape / Tab / arrows
        try {
          let key_listener = @AndroidView.View_OnKeyListener::implement(fn(
            _v,
            keycode,
            ev_opt,
          ) {
            match ev_opt {
              Some(ev) =>
                if ev.action() == @AndroidView.KeyEvent_ACTION_DOWN {
                  match normalize_android_keycode(keycode) {
                    Some(key_name) => {
                      emit_node_event(disp, sync, lis, KeyDown(key_name))
                      false
                    }
                    None => false
                  }
                } else {
                  false
                }
              None => false
            }
          })
          et.as_view().set_on_key_listener(key_listener)
          n.focus_bound = true
          let focus_listener = @AndroidView.View_OnFocusChangeListener::implement(fn(
              _v,
              has_focus,
            ) {
              emit_node_event(disp, sync, lis, Focus(has_focus))
            },
          )
          et.as_view().set_on_focus_change_listener(focus_listener)
        } catch {
          _ => ()
        }
        n
      }
      Slider => {
        let sb = @AndroidWidget.SeekBar::new(act)
        sb.set_max(1000)
        let n = new_android_node(ASlider(sb))
        let disp = n.disposed
        let sync = n.syncing
        let lis = n.listener
        try {
          let proxy = @JniRuntime.implement(
            [b"android/widget/SeekBar$OnSeekBarChangeListener"],
            fn(name, args) {
              if name == "onProgressChanged" && args.length() >= 3 {
                let prog = @JniRuntime.unbox_int(args[1])
                let from_user = @JniRuntime.unbox_bool(args[2])
                if from_user {
                  match self.nodes.get(id) {
                    Some(cur) => {
                      let span = cur.max_val - cur.min_val
                      let ratio = prog.to_double() / 1000.0
                      let raw = cur.min_val + span * ratio
                      let stepped = if cur.step_val > 0.0 {
                        let steps = ((raw - cur.min_val) / cur.step_val).round()
                        clamp_double(
                          cur.min_val + steps * cur.step_val,
                          cur.min_val,
                          cur.max_val,
                        )
                      } else {
                        clamp_double(raw, cur.min_val, cur.max_val)
                      }
                      cur.num_val = stepped
                      emit_node_event(disp, sync, lis, ChangeNum(stepped))
                    }
                    None => ()
                  }
                }
              }
              None
            },
          )
          sb.set_on_seek_bar_change_listener(
            @AndroidWidget.SeekBar_OnSeekBarChangeListener::from_jobject(proxy),
          )
        } catch {
          _ => ()
        }
        n
      }
      Progress => {
        let pb = @AndroidWidget.ProgressBar::new(act)
        pb.set_max(1000)
        new_android_node(AProgress(pb))
      }
      RefreshControl => {
        let pb = @AndroidWidget.ProgressBar::new(act)
        pb.set_indeterminate(true)
        pb.as_view().set_visibility(@AndroidView.View_GONE)
        new_android_node(ARefresh(pb))
      }
    }
    self.nodes[id] = node
    id
  })
}

///|
fn AndroidSurface::insert_before(
  self : AndroidSurface,
  parent_id : Int32,
  child_id : Int32,
  anchor : Int32?,
) -> Unit {
  with_jni_frame(fn() {
    match (self.nodes.get(parent_id), self.nodes.get(child_id)) {
      (Some(parent), Some(child)) =>
        match parent.container_frame() {
          Some(fl) => {
            // Detach from any previous parent first
            match child.parent_id {
              Some(old_pid) => self.detach_from_parent(old_pid, child_id, child)
              None => ()
            }
            let idx = match anchor {
              Some(aid) => {
                let mut found = parent.children.length()
                for i = 0; i < parent.children.length(); i = i + 1 {
                  if parent.children[i] == aid {
                    found = i
                    break
                  }
                }
                found
              }
              None => parent.children.length()
            }
            if idx >= parent.children.length() {
              parent.children.push(child_id)
            } else {
              parent.children.insert(idx, child_id)
            }
            child.parent_id = Some(parent_id)
            let w_px = self.px(child.frame_w).max(0)
            let h_px = self.px(child.frame_h).max(0)
            let lp = @AndroidWidget.FrameLayout_LayoutParams::new(w_px, h_px)
            lp.set_gravity(@AndroidView.Gravity_TOP | @AndroidView.Gravity_LEFT)
            lp.set_margins(self.px(child.frame_x), self.px(child.frame_y), 0, 0)
            fl.add_view_int_layout_params(child.outer_view(), idx, lp)
            // Ensure Scroll parent listens to touch gestures if a RefreshControl is added
            match (parent.widget, child.widget) {
              (AScroll(_, _, _, _, _), ARefresh(_)) =>
                self.ensure_touch_listener(parent_id, parent)
              _ => ()
            }
          }
          None => ()
        }
      _ => ()
    }
  })
}

///|
fn AndroidSurface::detach_from_parent(
  self : AndroidSurface,
  parent_id : Int32,
  child_id : Int32,
  child : AndroidNode,
) -> Unit {
  match self.nodes.get(parent_id) {
    Some(parent) => {
      let next_children : Array[Int32] = []
      for cid in parent.children {
        if cid != child_id {
          next_children.push(cid)
        }
      }
      parent.children.clear()
      for cid in next_children {
        parent.children.push(cid)
      }
      match parent.container_frame() {
        Some(fl) => fl.remove_view(child.outer_view())
        None => ()
      }
    }
    None => ()
  }
  child.parent_id = None
}

///|
fn AndroidSurface::detach_node(self : AndroidSurface, child_id : Int32) -> Unit {
  with_jni_frame(fn() {
    match self.nodes.get(child_id) {
      Some(child) =>
        match child.parent_id {
          Some(pid) => self.detach_from_parent(pid, child_id, child)
          None => ()
        }
      None => ()
    }
  })
}

///|
fn AndroidSurface::destroy_node(self : AndroidSurface, id : Int32) -> Unit {
  if id == 0 {
    return
  }
  with_jni_frame(fn() {
    match self.nodes.get(id) {
      Some(node) => {
        node.disposed.val = true
        node.listener.val = None
        if !node.testid.is_empty() {
          match self.testids.get(node.testid) {
            Some(existing) if existing == id => self.testids.remove(node.testid)
            _ => ()
          }
        }
        match node.parent_id {
          Some(pid) => self.detach_from_parent(pid, id, node)
          None => ()
        }
        match node.widget {
          APopover(_, pop, _, dlg_ref) => {
            pop.dismiss()
            match dlg_ref.val {
              Some(dlg) => {
                dlg.dismiss()
                dlg_ref.val = None
              }
              None => ()
            }
          }
          _ => ()
        }
        self.nodes.remove(id)
      }
      None => ()
    }
  })
}

///|
fn AndroidSurface::rebuild_segmented_items(
  self : AndroidSurface,
  node : AndroidNode,
  ll : @AndroidWidget.LinearLayout,
  buttons : Array[(String, @AndroidWidget.Button)],
  items : Array[(String, String)],
) -> Unit {
  ll.remove_all_views()
  buttons.clear()
  let disp = node.disposed
  let sync = node.syncing
  let lis = node.listener
  for item in items {
    let val = item.0
    let lbl = item.1
    let btn = @AndroidWidget.Button::new(self.activity)
    btn.set_text(lbl)
    let lp = @AndroidWidget.LinearLayout_LayoutParams::new_float(
      0,
      @AndroidView.ViewGroup_LayoutParams_MATCH_PARENT,
      1.0,
    )
    ll.add_view_layout_params(btn.as_view(), lp)
    try {
      let click = @AndroidView.View_OnClickListener::implement(fn(_v) {
        emit_node_event(disp, sync, lis, ChangeStr(val))
      })
      btn.as_view().set_on_click_listener(Some(click))
    } catch {
      _ => ()
    }
    buttons.push((val, btn))
  }
  self.sync_segmented_selection(node, buttons)
}

///|
fn AndroidSurface::sync_segmented_selection(
  self : AndroidSurface,
  node : AndroidNode,
  buttons : Array[(String, @AndroidWidget.Button)],
) -> Unit {
  for pair in buttons {
    let is_sel = pair.0 == node.selected
    let btn = pair.1
    let gd = @AndroidGraphicsDrawable.GradientDrawable::new()
    gd.set_shape(@AndroidGraphicsDrawable.GradientDrawable_RECTANGLE)
    gd.set_color(
      surface_argb(
        if is_sel {
          SelectedRow
        } else {
          SubtleCard
        },
        dark=self.dark_mode,
      ),
    )
    gd.set_corner_radius(Float::from_double(self.px(6.0).to_double()))
    btn.as_view().set_background(gd.as_drawable())
    btn.set_text_color(
      color_argb(if is_sel { Accent } else { Primary }, dark=self.dark_mode),
    )
  }
}

///|
fn AndroidSurface::sync_popover_visibility(
  self : AndroidSurface,
  node : AndroidNode,
  btn : @AndroidWidget.Button,
  pop : @AndroidWidget.PopupWindow,
  inner : @AndroidWidget.FrameLayout,
  dlg_ref : @ref.Ref[@AndroidApp.Dialog?],
) -> Unit {
  let prev = node.syncing.val
  node.syncing.val = true
  let is_modal = node.title.is_empty() && node.symbol.is_empty()
  let w_px = self.px(node.popover_w).max(self.px(160.0))
  let h_px = self.px(node.popover_h).max(self.px(120.0))
  if node.is_open {
    if is_modal {
      let dlg = match dlg_ref.val {
        Some(existing) => existing
        None => {
          let d = @AndroidApp.Dialog::new(self.activity)
          d.set_cancelable(true)
          d.set_content_view(inner.as_view())
          let disp = node.disposed
          let sync = node.syncing
          let lis = node.listener
          try {
            let dl = @AndroidContent.DialogInterface_OnDismissListener::implement(fn(
                _di,
              ) {
                emit_node_event(disp, sync, lis, Dismiss)
              },
            )
            d.set_on_dismiss_listener(Some(dl))
          } catch {
            _ => ()
          }
          dlg_ref.val = Some(d)
          d
        }
      }
      dlg.show()
    } else {
      pop.set_width(w_px)
      pop.set_height(h_px)
      pop.show_as_drop_down(btn.as_view())
    }
  } else {
    pop.dismiss()
    match dlg_ref.val {
      Some(d) => d.dismiss()
      None => ()
    }
  }
  node.syncing.val = prev
}

///|
fn AndroidSurface::sync_slider_value(
  node : AndroidNode,
  sb : @AndroidWidget.SeekBar,
) -> Unit {
  let span = node.max_val - node.min_val
  let ratio = if span > 0.0 {
    clamp_double((node.num_val - node.min_val) / span, 0.0, 1.0)
  } else {
    0.0
  }
  let prev = node.syncing.val
  node.syncing.val = true
  sb.set_progress((ratio * 1000.0).round().to_int())
  node.syncing.val = prev
}

///|
fn AndroidSurface::sync_progress_value(
  node : AndroidNode,
  pb : @AndroidWidget.ProgressBar,
) -> Unit {
  pb.set_indeterminate(node.indeterminate)
  if !node.indeterminate {
    let span = node.max_val - node.min_val
    let ratio = if span > 0.0 {
      clamp_double((node.num_val - node.min_val) / span, 0.0, 1.0)
    } else {
      0.0
    }
    pb.set_progress((ratio * 1000.0).round().to_int())
  }
}

///|
fn AndroidSurface::set_prop(
  self : AndroidSurface,
  id : Int32,
  prop : @UiNativeReconciler.NativeProp,
) -> Unit {
  with_jni_frame(fn() {
    let node = match self.nodes.get(id) {
      Some(n) => n
      None => return
    }
    let outer = node.outer_view()
    match prop {
      Padding(ins) =>
        match node.widget {
          AText(tv, _) => {
            node.leaf_pad_w = ins.left + ins.right
            node.leaf_pad_h = ins.top + ins.bottom
            tv
            .as_view()
            .set_padding(
              self.px(ins.left),
              self.px(ins.top),
              self.px(ins.right),
              self.px(ins.bottom),
            )
          }
          _ => ()
        }
      Horizontal(is_h) =>
        match node.widget {
          AScroll(outer_fl, sv, hsv, inner, horiz_ref) =>
            if horiz_ref.val != is_h {
              horiz_ref.val = is_h
              outer_fl.remove_all_views()
              sv.remove_all_views()
              hsv.remove_all_views()
              let lp = @AndroidWidget.FrameLayout_LayoutParams::new(
                @AndroidView.ViewGroup_LayoutParams_MATCH_PARENT,
                @AndroidView.ViewGroup_LayoutParams_MATCH_PARENT,
              )
              if is_h {
                let inner_lp = @AndroidWidget.FrameLayout_LayoutParams::new(
                  @AndroidView.ViewGroup_LayoutParams_WRAP_CONTENT,
                  @AndroidView.ViewGroup_LayoutParams_MATCH_PARENT,
                )
                hsv.add_view_layout_params_void(inner.as_view(), inner_lp)
                outer_fl.add_view_layout_params(hsv.as_view(), lp)
              } else {
                let inner_lp = @AndroidWidget.FrameLayout_LayoutParams::new(
                  @AndroidView.ViewGroup_LayoutParams_MATCH_PARENT,
                  @AndroidView.ViewGroup_LayoutParams_WRAP_CONTENT,
                )
                sv.add_view_layout_params(inner.as_view(), inner_lp)
                outer_fl.add_view_layout_params(sv.as_view(), lp)
              }
            }
          _ => ()
        }
      Surface(tok) => {
        node.surface = tok
        self.apply_background(node)
      }
      CornerRadius(r) => {
        node.corner_radius = r
        self.apply_background(node)
      }
      Border(b) => {
        node.has_border = b
        self.apply_background(node)
      }
      Opacity(op) => {
        node.opacity = clamp_double(op, 0.0, 1.0)
        AndroidSurface::apply_opacity(node)
      }
      TranslateX(tx) =>
        outer.set_translation_x(Float::from_double(self.px(tx).to_double()))
      TranslateY(ty) =>
        outer.set_translation_y(Float::from_double(self.px(ty).to_double()))
      ScaleX(sx) => outer.set_scale_x(Float::from_double(sx))
      ScaleY(sy) => outer.set_scale_y(Float::from_double(sy))
      TextRole(role) => {
        node.text_role = role
        match node.widget {
          AText(tv, _) => self.apply_text_style(tv, node)
          _ => ()
        }
      }
      FontSize(fs) => {
        node.font_size = Some(fs)
        match node.widget {
          AText(tv, _) => self.apply_text_style(tv, node)
          AImage(_, _, tv) =>
            tv.set_text_size_int_float(
              @AndroidUtil.TypedValue_COMPLEX_UNIT_SP,
              Float::from_double(fs),
            )
          ACheckbox(cb) =>
            cb.set_text_size_int_float(
              @AndroidUtil.TypedValue_COMPLEX_UNIT_SP,
              Float::from_double(fs),
            )
          AButton(btn) =>
            btn.set_text_size_int_float(
              @AndroidUtil.TypedValue_COMPLEX_UNIT_SP,
              Float::from_double(fs),
            )
          _ => ()
        }
      }
      FontWeight(fw) => {
        node.font_weight = Some(fw)
        match node.widget {
          AText(tv, _) => self.apply_text_style(tv, node)
          _ => ()
        }
      }
      Color(col) => {
        node.color_token = col
        let argb = color_argb(col, dark=self.dark_mode)
        match node.widget {
          AText(tv, _) => tv.set_text_color(argb)
          AImage(_, iv, tv) => {
            tv.set_text_color(argb)
            iv.set_color_filter_int(argb)
          }
          AButton(btn) => btn.set_text_color(argb)
          ACheckbox(cb) => cb.set_text_color(argb)
          ASwitch(sw) => sw.set_text_color(argb)
          _ => ()
        }
      }
      Wrap(mode) =>
        match node.widget {
          AText(tv, _) =>
            match mode {
              NoWrap => {
                tv.set_single_line_bool(true)
                tv.set_max_lines(1)
              }
              Wrap => {
                tv.set_single_line_bool(false)
                tv.set_max_lines(2147483647)
              }
            }
          _ => ()
        }
      Align(align) =>
        match node.widget {
          AText(tv, _) => {
            let g = match align {
              Start =>
                @AndroidView.Gravity_START |
                @AndroidView.Gravity_CENTER_VERTICAL
              Center => @AndroidView.Gravity_CENTER
              End =>
                @AndroidView.Gravity_END | @AndroidView.Gravity_CENTER_VERTICAL
              Stretch => @AndroidView.Gravity_FILL_HORIZONTAL
            }
            tv.set_gravity(g)
          }
          _ => ()
        }
      Selectable(sel) =>
        match node.widget {
          AText(tv, _) => tv.set_text_is_selectable(sel)
          _ => ()
        }
      Text(txt) =>
        match node.widget {
          AText(tv, false) => tv.set_text(txt)
          _ => ()
        }
      Title(t) => {
        node.title = t
        match node.widget {
          AButton(_) | AMenuButton(_, _) | APopover(_, _, _, _) =>
            AndroidSurface::apply_button_label(node)
          ACheckbox(cb) => cb.set_text(t)
          ASwitch(sw) => sw.set_text(t)
          _ => ()
        }
      }
      Symbol(sym) => {
        node.symbol = sym
        match node.widget {
          AText(tv, true) => tv.set_text(sf_symbol_to_glyph(sym))
          AButton(_) | AMenuButton(_, _) | APopover(_, _, _, _) =>
            AndroidSurface::apply_button_label(node)
          _ => ()
        }
      }
      Value(v) =>
        match node.widget {
          AEditText(et, shown) =>
            if shown.val != v {
              let prev = node.syncing.val
              node.syncing.val = true
              shown.val = v
              et.set_text(v)
              et.set_selection(v.length())
              node.syncing.val = prev
            }
          _ => ()
        }
      Placeholder(ph) =>
        match node.widget {
          AEditText(et, _) => et.set_hint(ph)
          _ => ()
        }
      Checked(b) =>
        match node.widget {
          ACheckbox(cb) => {
            let prev = node.syncing.val
            node.syncing.val = true
            cb.set_checked(b)
            node.syncing.val = prev
          }
          ASwitch(sw) => {
            let prev = node.syncing.val
            node.syncing.val = true
            sw.set_checked(b)
            node.syncing.val = prev
          }
          ARefresh(pb) =>
            pb
            .as_view()
            .set_visibility(
              if b {
                @AndroidView.View_VISIBLE
              } else {
                @AndroidView.View_GONE
              },
            )
          _ => ()
        }
      Selected(sel) => {
        node.selected = sel
        match node.widget {
          ASegmented(_, buttons) => self.sync_segmented_selection(node, buttons)
          _ => ()
        }
      }
      Items(items) =>
        match node.widget {
          ASegmented(ll, buttons) =>
            self.rebuild_segmented_items(node, ll, buttons, items)
          AMenuButton(_, store) => {
            store.clear()
            for item in items {
              store.push(item)
            }
          }
          _ => ()
        }
      NumValue(nv) => {
        node.num_val = nv
        match node.widget {
          ASlider(sb) => AndroidSurface::sync_slider_value(node, sb)
          AProgress(pb) => AndroidSurface::sync_progress_value(node, pb)
          _ => ()
        }
      }
      Min(mv) => {
        node.min_val = mv
        match node.widget {
          ASlider(sb) => AndroidSurface::sync_slider_value(node, sb)
          AProgress(pb) => AndroidSurface::sync_progress_value(node, pb)
          _ => ()
        }
      }
      Max(mv) => {
        node.max_val = mv
        match node.widget {
          ASlider(sb) => AndroidSurface::sync_slider_value(node, sb)
          AProgress(pb) => AndroidSurface::sync_progress_value(node, pb)
          _ => ()
        }
      }
      Step(sv) => node.step_val = sv
      Indeterminate(ind) => {
        node.indeterminate = ind
        match node.widget {
          AProgress(pb) => AndroidSurface::sync_progress_value(node, pb)
          ARefresh(pb) =>
            pb
            .as_view()
            .set_visibility(
              if ind {
                @AndroidView.View_VISIBLE
              } else {
                @AndroidView.View_GONE
              },
            )
          _ => ()
        }
      }
      ImageSource(src) =>
        match node.widget {
          AImage(_, iv, tv) =>
            match src {
              RawBytes(bytes) => {
                let bmp_opt = match @JniRuntime.JByteArray::from_bytes(bytes) {
                  Some(jbytes) =>
                    @AndroidGraphics.BitmapFactory::decode_byte_array(
                      jbytes,
                      0,
                      bytes.length(),
                    )
                  None => None
                }
                match bmp_opt {
                  Some(bmp) => {
                    iv.set_image_bitmap(bmp)
                    iv.as_view().set_visibility(@AndroidView.View_VISIBLE)
                    tv.as_view().set_visibility(@AndroidView.View_GONE)
                  }
                  None => ()
                }
              }
              FilePath(path) =>
                if !path.is_empty() {
                  match @AndroidGraphics.BitmapFactory::decode_file(path) {
                    Some(bmp) => {
                      iv.set_image_bitmap(bmp)
                      iv.as_view().set_visibility(@AndroidView.View_VISIBLE)
                      tv.as_view().set_visibility(@AndroidView.View_GONE)
                    }
                    None => ()
                  }
                }
              Symbol(sym) => {
                tv.set_text(sf_symbol_to_glyph(sym))
                tv.set_text_color(
                  color_argb(node.color_token, dark=self.dark_mode),
                )
                tv.as_view().set_visibility(@AndroidView.View_VISIBLE)
                iv.as_view().set_visibility(@AndroidView.View_GONE)
              }
            }
          _ => ()
        }
      ImageFit(fit) =>
        match node.widget {
          AImage(_, iv, _) => {
            let name = match fit {
              Contain => "FIT_CENTER"
              Cover => "CENTER_CROP"
              Fill => "FIT_XY"
              Center => "CENTER"
            }
            match @AndroidWidget.ImageView_ScaleType::value_of(name) {
              Some(st) => iv.set_scale_type(st)
              None => ()
            }
          }
          _ => ()
        }
      Open(is_open) => {
        node.is_open = is_open
        match node.widget {
          APopover(btn, pop, inner, dlg_ref) =>
            self.sync_popover_visibility(node, btn, pop, inner, dlg_ref)
          _ => ()
        }
      }
      Disabled(d) => outer.set_enabled(!d)
      TestId(tid) => {
        if !node.testid.is_empty() {
          match self.testids.get(node.testid) {
            Some(existing) if existing == id => self.testids.remove(node.testid)
            _ => ()
          }
        }
        node.testid = tid
        if !tid.is_empty() {
          self.testids[tid] = id
          outer.set_content_description(tid)
        }
      }
      Tooltip(tip) => if !tip.is_empty() { outer.set_tooltip_text(tip) }
      PanEnabled(en) => {
        node.pan_enabled = en
        if en {
          self.ensure_touch_listener(id, node)
        }
      }
      PanThreshold(th) => node.pan_threshold = th
      PanAxis(ax) => node.pan_axis = ax
      PanCapture(cap) => node.pan_capture = cap
      PanCancelable(can) => node.pan_cancelable = can
      PressedSurface(tok) => {
        node.pressed_surface = Some(tok)
        self.ensure_touch_listener(id, node)
      }
      HoverSurface(_) => ()
      PressedOpacity(po) => {
        node.pressed_opacity = Some(po)
        self.ensure_touch_listener(id, node)
      }
      Variant(v) =>
        if v == "accent" || v == "primary" {
          match node.widget {
            AButton(btn) => {
              let gd = @AndroidGraphicsDrawable.GradientDrawable::new()
              gd.set_shape(@AndroidGraphicsDrawable.GradientDrawable_RECTANGLE)
              gd.set_color(color_argb(Accent, dark=self.dark_mode))
              gd.set_corner_radius(Float::from_double(self.px(8.0).to_double()))
              btn.as_view().set_background(gd.as_drawable())
              btn.set_text_color((0xFFFFFFFF : UInt32).reinterpret_as_int())
            }
            _ => ()
          }
        } else if v == "destructive" || v == "danger" {
          match node.widget {
            AButton(btn) => {
              let gd = @AndroidGraphicsDrawable.GradientDrawable::new()
              gd.set_shape(@AndroidGraphicsDrawable.GradientDrawable_RECTANGLE)
              gd.set_color(color_argb(Danger, dark=self.dark_mode))
              gd.set_corner_radius(Float::from_double(self.px(8.0).to_double()))
              btn.as_view().set_background(gd.as_drawable())
              btn.set_text_color((0xFFFFFFFF : UInt32).reinterpret_as_int())
            }
            _ => ()
          }
        }
      HoverEnabled(en) => {
        node.hover_enabled = en
        self.sync_tracked_listeners(node)
      }
      // Layout props are owned by UiNativeReconciler's Taffy engine (`engine_layout = true`).
      Spacing(_)
      | Grow(_)
      | FlexGrow(_)
      | FlexShrink(_)
      | FillCross(_)
      | Justify(_)
      | Width(_)
      | Height(_)
      | MinWidth(_)
      | MaxWidth(_)
      | MinHeight(_)
      | MaxHeight(_)
      | GridColumns(_)
      | GridRows(_)
      | RowGap(_)
      | ColumnGap(_)
      | TitlebarSafeArea(_)
      | Vertical(_)
      | Sticky(_)
      | ScrollOffsetX(_)
      | ScrollOffsetY(_)
      | AnchorWidth(_)
      | ClassName(_)
      | Chrome(_)
      | CustomProp(_, _) => ()
    }
  })
}

///|
fn android_rgba_to_argb(c : @TailwindTokens.RgbaColor) -> Int32 {
  (c.a() << 24) | (c.r() << 16) | (c.g() << 8) | c.b()
}

///|
fn android_border_from_visuals(
  border_sides : @TailwindTokens.BorderSides?,
) -> (Double, @TailwindTokens.RgbaColor)? {
  match border_sides {
    Some(bs) => {
      let w = bs.top_width
        .max(bs.right_width)
        .max(bs.bottom_width)
        .max(bs.left_width)
      if w > 0.0 {
        let color_u32 = if bs.top_width > 0.0 {
          bs.top_color
        } else if bs.right_width > 0.0 {
          bs.right_color
        } else if bs.bottom_width > 0.0 {
          bs.bottom_color
        } else {
          bs.left_color
        }
        Some((w, @TailwindTokens.RgbaColor::from_u32(color_u32)))
      } else {
        None
      }
    }
    None => None
  }
}

///|
fn android_typeface_style(weight : Int32, italic : Bool) -> Int32 {
  let bold = weight >= 600
  if bold && italic {
    @AndroidGraphics.Typeface_BOLD_ITALIC
  } else if bold {
    @AndroidGraphics.Typeface_BOLD
  } else if italic {
    @AndroidGraphics.Typeface_ITALIC
  } else {
    @AndroidGraphics.Typeface_NORMAL
  }
}

///|
fn android_apply_text_visuals(
  node : AndroidNode,
  font_size : Double,
  font_weight : Int32,
  italic : Bool,
  text_color : @TailwindTokens.RgbaColor?,
) -> Unit {
  let base_tf = match node.text_role {
    Mono => @AndroidGraphics.Typeface::get_monospace()
    _ => @AndroidGraphics.Typeface::get_sans_serif()
  }
  let style_bits = android_typeface_style(font_weight, italic)
  match node.widget {
    AText(tv, _) => {
      if font_size > 0.0 {
        tv.set_text_size_int_float(
          @AndroidUtil.TypedValue_COMPLEX_UNIT_SP,
          Float::from_double(font_size),
        )
      }
      if font_weight > 0 || italic {
        tv.set_typeface_int(base_tf, style_bits)
      }
      match text_color {
        Some(tc) => tv.set_text_color(android_rgba_to_argb(tc))
        None => ()
      }
    }
    AButton(btn) | AMenuButton(btn, _) | APopover(btn, _, _, _) => {
      if font_size > 0.0 {
        btn.set_text_size_int_float(
          @AndroidUtil.TypedValue_COMPLEX_UNIT_SP,
          Float::from_double(font_size),
        )
      }
      if font_weight > 0 || italic {
        btn.set_typeface_int(base_tf, style_bits)
      }
      match text_color {
        Some(tc) => btn.set_text_color(android_rgba_to_argb(tc))
        None => ()
      }
    }
    ACheckbox(cb) => {
      if font_size > 0.0 {
        cb.set_text_size_int_float(
          @AndroidUtil.TypedValue_COMPLEX_UNIT_SP,
          Float::from_double(font_size),
        )
      }
      if font_weight > 0 || italic {
        cb.set_typeface_int(base_tf, style_bits)
      }
      match text_color {
        Some(tc) => cb.set_text_color(android_rgba_to_argb(tc))
        None => ()
      }
    }
    ASwitch(sw) => {
      if font_size > 0.0 {
        sw.set_text_size_int_float(
          @AndroidUtil.TypedValue_COMPLEX_UNIT_SP,
          Float::from_double(font_size),
        )
      }
      if font_weight > 0 || italic {
        sw.set_typeface_int(base_tf, style_bits)
      }
      match text_color {
        Some(tc) => sw.set_text_color(android_rgba_to_argb(tc))
        None => ()
      }
    }
    AEditText(et, _) => {
      if font_size > 0.0 {
        et.set_text_size_int_float(
          @AndroidUtil.TypedValue_COMPLEX_UNIT_SP,
          Float::from_double(font_size),
        )
      }
      if font_weight > 0 || italic {
        et.set_typeface_int(base_tf, style_bits)
      }
      match text_color {
        Some(tc) => et.set_text_color(android_rgba_to_argb(tc))
        None => ()
      }
    }
    AImage(_, iv, tv) => {
      if font_size > 0.0 {
        tv.set_text_size_int_float(
          @AndroidUtil.TypedValue_COMPLEX_UNIT_SP,
          Float::from_double(font_size),
        )
      }
      match text_color {
        Some(tc) => {
          let argb = android_rgba_to_argb(tc)
          tv.set_text_color(argb)
          iv.set_color_filter_int(argb)
        }
        None => ()
      }
    }
    _ => ()
  }
}

///|
fn AndroidSurface::apply_visuals(
  self : AndroidSurface,
  id : Int32,
  visuals : @FabricStyle.NodeVisuals,
  _patch : @FabricStyle.VisualPatch,
) -> Unit {
  guard self.nodes.get(id) is Some(node) else { return }
  with_jni_frame(fn() {
    let v = node.outer_view()
    v.set_visibility(
      if visuals.view.hidden {
        @AndroidView.View_GONE
      } else {
        @AndroidView.View_VISIBLE
      },
    )
    let op = clamp_double(visuals.view.opacity, 0.0, 1.0)
    node.opacity = op
    v.set_alpha(Float::from_double(op))
    let tr = visuals.view.transform
    v.set_translation_x(Float::from_double(self.px(tr.tx).to_double()))
    v.set_translation_y(Float::from_double(self.px(tr.ty).to_double()))
    v.set_scale_x(Float::from_double(tr.sx))
    v.set_scale_y(Float::from_double(tr.sy))
    match visuals.chrome_mode {
      Styled => {
        let bg = visuals.view.background
        let argb = android_rgba_to_argb(bg)
        let rad = match visuals.view.corner_radii {
          Some(cr) => cr.tl.max(0.0)
          None => 0.0
        }
        node.corner_radius = rad
        let border_info = android_border_from_visuals(visuals.view.border_sides)
        node.has_border = border_info is Some(_)
        let gd = @AndroidGraphicsDrawable.GradientDrawable::new()
        gd.set_shape(@AndroidGraphicsDrawable.GradientDrawable_RECTANGLE)
        gd.set_color(argb)
        if rad > 0.0 {
          gd.set_corner_radius(Float::from_double(rad * self.density))
        }
        match border_info {
          Some((bw, bc)) => {
            let stroke_px = self.px(bw).max(1)
            gd.set_stroke(stroke_px, android_rgba_to_argb(bc))
          }
          None => ()
        }
        v.set_background(gd.as_drawable())
        let text_col : @TailwindTokens.RgbaColor? = if visuals.text.color_explicit ||
          visuals.text.color.a() > 0 {
          Some(visuals.text.color)
        } else {
          None
        }
        android_apply_text_visuals(
          node,
          visuals.text.font_size,
          visuals.text.font_weight,
          visuals.text.italic,
          text_col,
        )
      }
      System(_) => {
        // Suppress conflicting styled container box fills/borders so native Material controls retain OS chrome.
        node.corner_radius = 0.0
        node.has_border = false
        match node.widget {
          AFrame(_) | ARowButton(_) | AScroll(_, _, _, _, _) =>
            v.set_background_color(0x00000000)
          _ => ()
        }
        match visuals.system {
          Some(sys) => {
            let eff_color = match sys.text_color {
              Some(tc) => Some(tc)
              None => sys.tint_color
            }
            android_apply_text_visuals(
              node,
              sys.font_size,
              sys.font_weight,
              false,
              eff_color,
            )
          }
          None => ()
        }
      }
    }
  })
}

///|
fn AndroidSurface::set_listener(
  self : AndroidSurface,
  id : Int32,
  listener : ((@UiNativeReconciler.NativeEvent) -> Unit)?,
) -> Unit {
  match self.nodes.get(id) {
    Some(node) => {
      node.listener.val = listener
      if listener is Some(_) {
        match node.widget {
          AButton(_) | ARowButton(_) =>
            with_jni_frame(fn() { self.ensure_touch_listener(id, node) })
          _ => ()
        }
      }
    }
    None => ()
  }
}

///|
fn AndroidSurface::set_window_title(
  self : AndroidSurface,
  title : String,
) -> Unit {
  with_jni_frame(fn() { self.activity.set_title(title) })
}

///|
fn AndroidSurface::run_host_effect(
  self : AndroidSurface,
  kind : String,
  target : Int32?,
  arg : String,
) -> String {
  with_jni_frame(fn() {
    match kind {
      "copy_clipboard" =>
        match
          self.activity.get_system_service(
            @AndroidContent.Context_CLIPBOARD_SERVICE,
          ) {
          Some(obj) =>
            match @AndroidContent.ClipboardManager::cast(obj) {
              Some(cm) =>
                match @AndroidContent.ClipData::new_plain_text("text", arg) {
                  Some(clip) => {
                    cm.set_primary_clip(clip)
                    "ok"
                  }
                  None => ""
                }
              None => ""
            }
          None => ""
        }
      "native_focus" =>
        match target {
          Some(id) =>
            match self.nodes.get(id) {
              Some(node) =>
                if node.outer_view().request_focus() {
                  "true"
                } else {
                  "false"
                }
              None => "false"
            }
          None => "false"
        }
      "native_blur" =>
        match target {
          Some(id) =>
            match self.nodes.get(id) {
              Some(node) => {
                node.outer_view().clear_focus()
                "true"
              }
              None => "false"
            }
          None => "false"
        }
      "set_selection" =>
        match (target, parse_selection_range(arg)) {
          (Some(id), Some((start, end))) =>
            match self.nodes.get(id) {
              Some(node) =>
                match node.widget {
                  AEditText(et, shown) => {
                    let max_len = shown.val.length()
                    let s = if start > max_len { max_len } else { start }
                    let e = if end > max_len { max_len } else { end }
                    et.set_selection_int(s, e)
                    "true"
                  }
                  _ => "false"
                }
              None => "false"
            }
          _ => "false"
        }
      "clear_text" =>
        match target {
          Some(id) =>
            match self.nodes.get(id) {
              Some(node) =>
                match node.widget {
                  AEditText(et, shown) => {
                    shown.val = ""
                    et.set_text("")
                    "true"
                  }
                  _ => "false"
                }
              None => "false"
            }
          None => "false"
        }
      "dismiss_keyboard" =>
        match self.activity.current_focus() {
          Some(focused) => {
            match
              self.activity.get_system_service(
                @AndroidContent.Context_INPUT_METHOD_SERVICE,
              ) {
              Some(obj) =>
                match @AndroidViewInputmethod.InputMethodManager::cast(obj) {
                  Some(imm) =>
                    match focused.window_token() {
                      Some(tok) =>
                        ignore(imm.hide_soft_input_from_window(tok, 0))
                      None => ()
                    }
                  None => ()
                }
              None => ()
            }
            focused.clear_focus()
            "true"
          }
          None =>
            match self.root_frame.as_view().window_token() {
              Some(tok) => {
                match
                  self.activity.get_system_service(
                    @AndroidContent.Context_INPUT_METHOD_SERVICE,
                  ) {
                  Some(obj) =>
                    match
                      @AndroidViewInputmethod.InputMethodManager::cast(obj) {
                      Some(imm) =>
                        ignore(imm.hide_soft_input_from_window(tok, 0))
                      None => ()
                    }
                  None => ()
                }
                "true"
              }
              None => "false"
            }
        }
      "open_url" =>
        if arg.is_empty() {
          "false"
        } else {
          let uri = @AndroidNet.Uri::parse(arg)
          let intent = @AndroidContent.Intent::new_string_uri(
            @AndroidContent.Intent_ACTION_VIEW,
            uri,
          )
          self.activity.start_activity(intent)
          "true"
        }
      "native_share" =>
        match self.share_handler {
          Some(cb) => if cb(arg) { "true" } else { "false" }
          None => {
            let (subject, body) = parse_share_payload(arg)
            let intent = @AndroidContent.Intent::new_string(
              @AndroidContent.Intent_ACTION_SEND,
            )
            ignore(intent.set_type(Some("text/plain")))
            ignore(
              intent.put_extra(@AndroidContent.Intent_EXTRA_TEXT, Some(body)),
            )
            if !subject.is_empty() {
              ignore(
                intent.put_extra(
                  @AndroidContent.Intent_EXTRA_SUBJECT,
                  Some(subject),
                ),
              )
            }
            let chooser_title = if subject.is_empty() {
              "Share"
            } else {
              subject
            }
            match
              @AndroidContent.Intent::create_chooser(intent, chooser_title) {
              Some(chooser) => {
                self.activity.start_activity(chooser)
                "true"
              }
              None => {
                self.activity.start_activity(intent)
                "true"
              }
            }
          }
        }
      "native_vibrate" => {
        let code = haptic_token_to_android_constant(arg)
        if self.root_frame.as_view().perform_haptic_feedback(code) {
          "true"
        } else {
          "false"
        }
      }
      "native_alert" => {
        let (title, msg) = parse_alert_payload(arg)
        let builder = @AndroidApp.AlertDialog_Builder::new(self.activity)
        ignore(builder.set_title(title))
        if !msg.is_empty() {
          ignore(builder.set_message(msg))
        }
        try {
          let ok = @AndroidContent.DialogInterface_OnClickListener::implement(fn(
            _d,
            _w,
          ) {
            ()
          })
          ignore(builder.set_positive_button("OK", ok))
        } catch {
          _ => ()
        }
        ignore(builder.show())
        "ok"
      }
      "accessibility_announce" => {
        self.root_frame.as_view().announce_for_accessibility(arg)
        "true"
      }
      "status_bar_style" => {
        let style = @UiNative.StatusBarStyle::from_token(arg).unwrap_or(
          @UiNative.StatusBarStyle::Default,
        )
        let color = match style {
          LightContent => (0xFF14161A : UInt32).reinterpret_as_int()
          DarkContent => (0xFFF6F7F9 : UInt32).reinterpret_as_int()
          Hidden | Default => surface_argb(Window, dark=self.dark_mode)
        }
        self.activity.window().set_status_bar_color(color)
        match self.device_hub {
          Some(hub) => hub.set_status_bar_style(style)
          None => ()
        }
        "true"
      }
      "back_exit" => {
        self.activity.finish()
        "true"
      }
      _ => ""
    }
  })
}

///|
fn AndroidSurface::viewport_size(
  self : AndroidSurface,
) -> (Double, Double, Double) {
  with_jni_frame(fn() {
    let rw = self.root_frame.as_view().width()
    let rh = self.root_frame.as_view().height()
    if rw > 0 && rh > 0 {
      return (
        px_to_dp(rw, self.density),
        px_to_dp(rh, self.density),
        self.density,
      )
    }
    let (d, _dark, _dir, vw, vh) = read_activity_density_and_dark(self.activity)
    self.density = d
    (vw, vh, d)
  })
}

///|
fn AndroidSurface::measure_leaf(
  self : AndroidSurface,
  id : Int32,
  avail_w : Double?,
  avail_h : Double?,
) -> (Double, Double) {
  with_jni_frame(fn() {
    let node = match self.nodes.get(id) {
      Some(n) => n
      None => return (0.0, 0.0)
    }
    let outer = node.outer_view()
    let w_spec = match avail_w {
      Some(aw) if aw > 0.0 =>
        measure_spec_make(self.px(aw), @AndroidView.View_MeasureSpec_AT_MOST)
      _ => measure_spec_make(0, @AndroidView.View_MeasureSpec_UNSPECIFIED)
    }
    let h_spec = match avail_h {
      Some(ah) if ah > 0.0 =>
        measure_spec_make(self.px(ah), @AndroidView.View_MeasureSpec_AT_MOST)
      _ => measure_spec_make(0, @AndroidView.View_MeasureSpec_UNSPECIFIED)
    }
    outer.measure(w_spec, h_spec)
    let raw_w = px_to_dp(outer.measured_width(), self.density) + node.leaf_pad_w
    let raw_h = px_to_dp(outer.measured_height(), self.density) +
      node.leaf_pad_h
    let w = match avail_w {
      Some(aw) if aw > 0.0 && raw_w > aw => aw
      _ => raw_w
    }
    (w.max(0.0), raw_h.max(0.0))
  })
}

///|
fn AndroidSurface::set_frame(
  self : AndroidSurface,
  id : Int32,
  x : Double,
  y : Double,
  w : Double,
  h : Double,
) -> Unit {
  with_jni_frame(fn() {
    let node = match self.nodes.get(id) {
      Some(n) => n
      None => return
    }
    node.frame_x = x
    node.frame_y = y
    node.frame_w = w
    node.frame_h = h
    if id == 0 {
      return
    }
    let w_px = self.px(w).max(0)
    let h_px = self.px(h).max(0)
    let lp = @AndroidWidget.FrameLayout_LayoutParams::new(w_px, h_px)
    lp.set_gravity(@AndroidView.Gravity_TOP | @AndroidView.Gravity_LEFT)
    lp.set_margins(self.px(x), self.px(y), 0, 0)
    node.outer_view().set_layout_params(lp)
  })
}

///|
fn AndroidSurface::set_scroll_content_size(
  self : AndroidSurface,
  id : Int32,
  w : Double,
  h : Double,
) -> Unit {
  with_jni_frame(fn() {
    match self.nodes.get(id) {
      Some(node) =>
        match node.widget {
          AScroll(_, _, _, inner, _) => {
            let lp = @AndroidWidget.FrameLayout_LayoutParams::new(
              self.px(w).max(0),
              self.px(h).max(0),
            )
            inner.as_view().set_layout_params(lp)
          }
          _ => ()
        }
      None => ()
    }
  })
}

///|
fn AndroidSurface::set_scroll_offset(
  self : AndroidSurface,
  id : Int32,
  x : Double,
  y : Double,
) -> Unit {
  with_jni_frame(fn() {
    match self.nodes.get(id) {
      Some(node) =>
        match node.widget {
          AScroll(_, sv, hsv, _, is_h) => {
            let prev = node.syncing.val
            node.syncing.val = true
            if is_h.val {
              hsv.scroll_to(self.px(x).max(0), self.px(y).max(0))
            } else {
              sv.scroll_to(self.px(x).max(0), self.px(y).max(0))
            }
            node.syncing.val = prev
          }
          _ => ()
        }
      None => ()
    }
  })
}

///|
fn AndroidSurface::bring_to_front(
  self : AndroidSurface,
  parent_id : Int32,
  child_id : Int32,
) -> Unit {
  with_jni_frame(fn() {
    match (self.nodes.get(parent_id), self.nodes.get(child_id)) {
      (Some(parent), Some(child)) => {
        child.outer_view().bring_to_front()
        let reordered : Array[Int32] = []
        for cid in parent.children {
          if cid != child_id {
            reordered.push(cid)
          }
        }
        reordered.push(child_id)
        parent.children.clear()
        for cid in reordered {
          parent.children.push(cid)
        }
      }
      _ => ()
    }
  })
}

///|
fn AndroidSurface::set_popover_frame(
  self : AndroidSurface,
  id : Int32,
  w : Double,
  h : Double,
) -> Unit {
  with_jni_frame(fn() {
    match self.nodes.get(id) {
      Some(node) => {
        node.popover_w = w
        node.popover_h = h
        match node.widget {
          APopover(_, pop, inner, _) => {
            let w_px = self.px(w).max(0)
            let h_px = self.px(h).max(0)
            let lp = @AndroidWidget.FrameLayout_LayoutParams::new(w_px, h_px)
            inner.as_view().set_layout_params(lp)
            pop.set_width(w_px)
            pop.set_height(h_px)
          }
          _ => ()
        }
      }
      None => ()
    }
  })
}

fn AndroidSurface::sync_tracked_listeners(
  self : AndroidSurface,
  node : AndroidNode,
) -> Unit {
  if self.closed || node.disposed.val {
    return
  }
  let want_hover = node.hover_enabled ||
    (node.tracked_states & @UiNativeReconciler.TRACKED_STATE_HOVERED) != 0U
  let want_focus = (
    node.tracked_states & @UiNativeReconciler.TRACKED_STATE_FOCUSED
  ) != 0U
  let disp = node.disposed
  let sync = node.syncing
  let lis = node.listener
  let outer = node.outer_view()
  if want_hover && !node.hover_bound {
    node.hover_bound = true
    try {
      let hl = @AndroidView.View_OnHoverListener::implement(fn(_v, ev_opt) {
        match ev_opt {
          Some(ev) => {
            let act = ev.action_masked()
            if act == @AndroidView.MotionEvent_ACTION_HOVER_ENTER {
              emit_node_event(disp, sync, lis, Hover(true))
              true
            } else if act == @AndroidView.MotionEvent_ACTION_HOVER_EXIT {
              emit_node_event(disp, sync, lis, Hover(false))
              true
            } else {
              false
            }
          }
          None => false
        }
      })
      outer.set_on_hover_listener(hl)
    } catch {
      _ => ()
    }
  }
  if want_focus && !node.focus_bound {
    node.focus_bound = true
    try {
      let fl = @AndroidView.View_OnFocusChangeListener::implement(fn(
          _v,
          has_focus,
        ) {
          emit_node_event(disp, sync, lis, Focus(has_focus))
        },
      )
      outer.set_on_focus_change_listener(fl)
    } catch {
      _ => ()
    }
  }
}

///|
fn AndroidSurface::set_tracked_states(
  self : AndroidSurface,
  id : Int32,
  mask : UInt32,
) -> Unit {
  match self.nodes.get(id) {
    Some(node) =>
      if node.tracked_states != mask {
        node.tracked_states = mask
        with_jni_frame(fn() { self.sync_tracked_listeners(node) })
      }
    None => ()
  }
}

///|
/// Build a `@UiNativeReconciler.HostOps[Int32]` capability table backed by this
/// Android surface.
pub fn AndroidSurface::host_ops(
  self : AndroidSurface,
) -> @UiNativeReconciler.HostOps[Int32] {
  @UiNativeReconciler.HostOps::make(
    root_node=fn() { 0 },
    create_node=fn(kind) { self.create_node(kind) },
    insert_before=fn(parent, child, anchor) {
      self.insert_before(parent, child, anchor)
    },
    detach_node=fn(child) { self.detach_node(child) },
    destroy_node=fn(id) { self.destroy_node(id) },
    set_prop=fn(id, prop) { self.set_prop(id, prop) },
    set_listener=fn(id, cb) { self.set_listener(id, cb) },
    run_host_effect=fn(kind, target, arg) {
      self.run_host_effect(kind, target, arg)
    },
    set_window_title=fn(title) { self.set_window_title(title) },
    apply_visuals=fn(id, vis, patch) { self.apply_visuals(id, vis, patch) },
    set_tracked_states=fn(id, mask) { self.set_tracked_states(id, mask) },
    schedule_flush=fn(flush_cb) {
      if self.closed {
        return
      }
      with_jni_frame(fn() {
        try {
          let r = @JavaLang.Runnable::implement(fn() {
            if !self.closed {
              with_jni_frame(fn() { flush_cb() })
            }
          })
          ignore(self.root_frame.as_view().post(r))
        } catch {
          _ => flush_cb()
        }
      })
    },
    schedule_frame=fn(frame_cb) {
      if self.closed {
        return
      }
      with_jni_frame(fn() {
        try {
          let r = @JavaLang.Runnable::implement(fn() {
            if !self.closed {
              with_jni_frame(fn() { frame_cb() })
            }
          })
          ignore(self.root_frame.as_view().post_delayed(r, 16L))
        } catch {
          _ => ()
        }
      })
    },
    commit=fn() {
      if !self.closed {
        with_jni_frame(fn() { self.root_frame.as_view().request_layout() })
      }
    },
    engine_layout=true,
    viewport_size=fn() { self.viewport_size() },
    titlebar_safe_insets=fn() { self.safe_insets },
    measure_leaf=fn(id, avail_w, avail_h) {
      self.measure_leaf(id, avail_w, avail_h)
    },
    set_frame=fn(id, x, y, w, h) { self.set_frame(id, x, y, w, h) },
    set_scroll_content_size=fn(id, w, h) {
      self.set_scroll_content_size(id, w, h)
    },
    set_scroll_offset=fn(id, x, y) { self.set_scroll_offset(id, x, y) },
    bring_to_front=fn(parent_id, child_id) {
      self.bring_to_front(parent_id, child_id)
    },
    set_popover_frame=fn(id, w, h) { self.set_popover_frame(id, w, h) },
    custom_views=self.custom_views,
  )
}

///|
/// Mount a requirement-free `@Ui.UiComp` directly onto an Android
/// `@AndroidApp.Activity`, wiring `WindowInsets`, `OnBackInvokedDispatcher`,
/// `AccessibilityManager`, and display metrics into `device_hub`.
pub fn[Props, Model, Msg] AndroidSurface::mount_activity(
  activity : @AndroidApp.Activity,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  device_hub? : @UiNative.DeviceHub,
  initial_url~ : String = "/",
  hydrated_state? : @json.Json,
  graph? : @Reactive.Graph,
) -> (AndroidSurface, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  let surface = AndroidSurface::new(activity, device_hub?)
  let mounted = @UiNativeReconciler.mount_root(
    surface.host_ops(),
    comp,
    props,
    initial_url~,
    hydrated_state?,
    graph?,
  )
  surface.relayout_cb = Some(fn() { mounted.relayout() })
  (surface, mounted)
}

///|
/// Convenience top-level alias for `AndroidSurface::mount_activity`.
pub fn[Props, Model, Msg] mount_activity(
  activity : @AndroidApp.Activity,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  device_hub? : @UiNative.DeviceHub,
  initial_url~ : String = "/",
  hydrated_state? : @json.Json,
  graph? : @Reactive.Graph,
) -> (AndroidSurface, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  AndroidSurface::mount_activity(
    activity,
    comp,
    props,
    device_hub?,
    initial_url~,
    hydrated_state?,
    graph?,
  )
}

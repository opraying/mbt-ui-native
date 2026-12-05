///|
/// Pure-MoonBit iOS / iPadOS / visionOS UIKit host backend (`UIKitSurface`)
/// implementing `@UiNativeReconciler.HostOps[Int32]` with pure frame-driven
/// `opraying/taffy` layout (`engine_layout = true`), Light/Dark `UIUserInterfaceStyle`
/// semantic tokens, SF Symbols, controlled `UITextField` IME guards, 60fps
/// animation frames, gestures, haptics, `DeviceHub` integration, E2E helpers,
/// and Retina PNG capture via `UIGraphicsImageRenderer`.

///|
/// Return `true` when the `UIKit` Objective-C runtime is loaded in the current
/// process (`true` on iOS / iPadOS / visionOS / tvOS / Simulator, `false` on
/// plain macOS host checks).
pub fn is_uikit_available() -> Bool {
  @UIKit.is_uikit_available()
}

///|
/// Resolve a `@UiNative.ColorToken` to a pure sRGB `(r, g, b, a)` fallback tuple
/// for Light or Dark mode (host-safe on all platforms).
pub fn resolve_color_rgba(
  color : @UiNative.ColorToken,
  dark~ : Bool = false,
) -> (Double, Double, Double, Double) {
  match color {
    Primary => if dark { (1.0, 1.0, 1.0, 1.0) } else { (0.0, 0.0, 0.0, 1.0) }
    Secondary =>
      if dark {
        (0.92, 0.92, 0.96, 0.6)
      } else {
        (0.24, 0.24, 0.26, 0.6)
      }
    Tertiary =>
      if dark {
        (0.92, 0.92, 0.96, 0.3)
      } else {
        (0.24, 0.24, 0.26, 0.3)
      }
    Accent | Blue =>
      if dark {
        (0.04, 0.52, 1.0, 1.0)
      } else {
        (0.0, 0.48, 1.0, 1.0)
      }
    Green =>
      if dark {
        (0.19, 0.82, 0.35, 1.0)
      } else {
        (0.20, 0.78, 0.35, 1.0)
      }
    Orange => if dark { (1.0, 0.62, 0.04, 1.0) } else { (1.0, 0.58, 0.0, 1.0) }
    Teal => if dark { (0.25, 0.78, 0.88, 1.0) } else { (0.19, 0.69, 0.78, 1.0) }
    Purple =>
      if dark {
        (0.75, 0.35, 0.95, 1.0)
      } else {
        (0.69, 0.32, 0.87, 1.0)
      }
    Pink => if dark { (1.0, 0.22, 0.37, 1.0) } else { (1.0, 0.18, 0.33, 1.0) }
    Danger => if dark { (1.0, 0.27, 0.23, 1.0) } else { (1.0, 0.23, 0.19, 1.0) }
  }
}

///|
/// Resolve a `@UiNative.SurfaceToken` to an sRGB `(r, g, b, a)` fallback tuple
/// for Light or Dark mode (host-safe on all platforms).
pub fn resolve_surface_rgba(
  surface : @UiNative.SurfaceToken,
  dark~ : Bool = false,
) -> (Double, Double, Double, Double)? {
  match surface {
    None => None
    Window =>
      Some(if dark { (0.09, 0.09, 0.10, 1.0) } else { (0.98, 0.98, 0.99, 1.0) })
    Sidebar =>
      Some(if dark { (0.13, 0.13, 0.14, 1.0) } else { (0.95, 0.95, 0.97, 1.0) })
    Toolbar =>
      Some(if dark { (0.14, 0.14, 0.15, 1.0) } else { (0.96, 0.96, 0.98, 1.0) })
    Card =>
      Some(if dark { (0.16, 0.16, 0.18, 1.0) } else { (1.0, 1.0, 1.0, 1.0) })
    SubtleCard =>
      Some(if dark { (0.20, 0.20, 0.22, 1.0) } else { (0.93, 0.93, 0.95, 1.0) })
    SelectedRow =>
      Some(if dark { (0.04, 0.52, 1.0, 0.24) } else { (0.0, 0.48, 1.0, 0.14) })
    Banner =>
      Some(
        if dark {
          (0.19, 0.82, 0.35, 0.22)
        } else {
          (0.20, 0.78, 0.35, 0.14)
        },
      )
    Popover =>
      Some(if dark { (0.17, 0.17, 0.19, 1.0) } else { (1.0, 1.0, 1.0, 1.0) })
  }
}

///|
/// Snap a numeric slider `value` to `[min_v, max_v]` and optional `step`.
pub fn snap_slider_value(
  value : Double,
  min_v : Double,
  max_v : Double,
  step : Double,
) -> Double {
  let clamped = if value < min_v {
    min_v
  } else if value > max_v {
    max_v
  } else {
    value
  }
  if step > 0.0 {
    let steps = ((clamped - min_v) / step).round()
    let snapped = min_v + steps * step
    if snapped < min_v {
      min_v
    } else if snapped > max_v {
      max_v
    } else {
      snapped
    }
  } else {
    clamped
  }
}

///|
/// Convert a `UIEdgeInsets` into a `@UiNative.Insets` struct.
pub fn insets_from_ui_edge_insets(
  edge : @UIKit.UIEdgeInsets,
) -> @UiNative.Insets {
  @UiNative.Insets::make(
    top=edge.top,
    right=edge.right,
    bottom=edge.bottom,
    left=edge.left,
  )
}

///|
/// Map a `@UiNative.FontWeight` to Apple's `UIFontWeight` scalar value.
pub fn font_weight_raw(weight : @UiNative.FontWeight) -> Double {
  match weight {
    Regular => 0.0
    Medium => 0.23
    Semibold => 0.30
    Bold => 0.40
  }
}

///|
fn resolve_uicolor(color : @UiNative.ColorToken) -> @UIKit.UIColor {
  match color {
    Primary => @UIKit.UIColor::label_color()
    Secondary => @UIKit.UIColor::secondary_label_color()
    Tertiary => @UIKit.UIColor::tertiary_label_color()
    Accent | Blue => @UIKit.UIColor::system_blue_color()
    Green => @UIKit.UIColor::system_green_color()
    Orange => @UIKit.UIColor::system_orange_color()
    Teal => @UIKit.UIColor::system_teal_color()
    Purple => @UIKit.UIColor::system_purple_color()
    Pink => @UIKit.UIColor::system_pink_color()
    Danger => @UIKit.UIColor::system_red_color()
  }
}

///|
fn resolve_surface_uicolor(surface : @UiNative.SurfaceToken) -> @UIKit.UIColor? {
  match surface {
    None => None
    Window => Some(@UIKit.UIColor::system_background_color())
    Sidebar => Some(@UIKit.UIColor::secondary_system_background_color())
    Toolbar => Some(@UIKit.UIColor::secondary_system_background_color())
    Card => Some(@UIKit.UIColor::secondary_system_grouped_background_color())
    SubtleCard => Some(@UIKit.UIColor::tertiary_system_fill_color())
    SelectedRow => @UIKit.UIColor::system_blue_color().with_alpha(0.16)
    Banner => @UIKit.UIColor::system_green_color().with_alpha(0.16)
    Popover => Some(@UIKit.UIColor::secondary_system_background_color())
  }
}

///|
fn resolve_uifont(
  role : @UiNative.TextRole,
  explicit_size : Double,
  explicit_weight : @UiNative.FontWeight?,
) -> @UIKit.UIFont {
  let sz = if explicit_size > 0.0 {
    explicit_size
  } else {
    role.default_font_size()
  }
  let weight = explicit_weight.unwrap_or(role.default_weight())
  let w = font_weight_raw(weight)
  if role == Mono {
    @UIKit.UIFont::monospaced_system_font_of_size(sz, weight=w)
  } else if w == 0.0 {
    @UIKit.UIFont::system_font_of_size(sz)
  } else {
    @UIKit.UIFont::system_font_of_size_weight(sz, w)
  }
}

///|
fn resolve_text_alignment(align : @UiNative.Align) -> @UIKit.NSTextAlignment {
  match align {
    Start => @UIKit.NSTextAlignment::from_raw(@UIKit.NS_TEXT_ALIGNMENT_LEFT)
    Center => @UIKit.NSTextAlignment::from_raw(@UIKit.NS_TEXT_ALIGNMENT_CENTER)
    End => @UIKit.NSTextAlignment::from_raw(@UIKit.NS_TEXT_ALIGNMENT_RIGHT)
    Stretch =>
      @UIKit.NSTextAlignment::from_raw(@UIKit.NS_TEXT_ALIGNMENT_JUSTIFIED)
  }
}

///|
fn system_symbol_image(
  name : String,
  point_size~ : Double = 0.0,
) -> @UIKit.UIImage? {
  if name.is_empty() {
    return None
  }
  @UIKit.UIImage::system_symbol(name, point_size~, always_template=true)
}

///|
fn is_filled_button_variant(variant : String) -> Bool {
  match variant {
    "accent" | "primary" | "danger" | "destructive" => true
    _ => false
  }
}

///|
fn has_active_ime_marked_text(tf : @UIKit.UITextField) -> Bool {
  guard is_uikit_available() else { return false }
  tf.as_uitextinput().marked_text_range() is Some(_)
}

///|
priv struct UIKitNode {
  id : Int32
  kind : @UiNative.NativeKind
  view : @UIKit.UIView
  content_view : @UIKit.UIView
  scroll_view : @UIKit.UIScrollView?
  label : @UIKit.UILabel?
  field : @UIKit.UITextField?
  button : @UIKit.UIButton?
  switch_ : @UIKit.UISwitch?
  image_view : @UIKit.UIImageView?
  segmented : @UIKit.UISegmentedControl?
  slider : @UIKit.UISlider?
  progress : @UIKit.UIProgressView?
  spinner : @UIKit.UIActivityIndicatorView?
  refresh : @UIKit.UIRefreshControl?
  mut popover_overlay : @UIKit.UIView?
  mut popover_backdrop : @UIKit.UIButton?
  mut pan_recognizer_gr : @UIKit.UIPanGestureRecognizer?
  mut pan_recognizer_sub : @Objc2Runtime.Subscription?
  mut pan_enabled : Bool
  mut pan_axis : @UiNative.PanAxis
  mut hover_enabled : Bool
  mut is_hovered : Bool
  mut tracked_states : UInt32
  mut hover_recognizer_gr : @UIKit.UIHoverGestureRecognizer?
  mut hover_recognizer_sub : @Objc2Runtime.Subscription?
  mut surface_token : @UiNative.SurfaceToken
  mut pressed_surface : @UiNative.SurfaceToken
  mut pressed_opacity : Double
  mut is_pressed : Bool
  mut corner_radius : Double
  mut has_border : Bool
  mut insets : @UiNative.Insets
  mut popover_width : Double
  mut popover_height : Double
  mut want_open : Bool
  mut popover_shown : Bool
  mut items : Array[(String, String)]
  mut selected_id : String
  mut text_role : @UiNative.TextRole
  mut font_size : Double
  mut font_weight : @UiNative.FontWeight?
  mut color : @UiNative.ColorToken
  mut button_variant : String
  mut button_title : String
  mut button_symbol : String
  mut checked : Bool
  mut disabled : Bool
  mut last_text_value : String
  mut slider_min : Double
  mut slider_max : Double
  mut slider_step : Double
  mut num_value : Double
  mut indeterminate : Bool
  mut last_frame : @Taffy.Rect
  mut opacity : Double
  mut translate_x : Double
  mut translate_y : Double
  mut scale_x : Double
  mut scale_y : Double
  mut image_intrinsic_w : Double
  mut image_intrinsic_h : Double
  mut parent_id : Int32
  children : Array[Int32]
  mut testid : String
  props : Map[String, @UiNativeReconciler.NativeProp]
  mut listener : ((@UiNativeReconciler.NativeEvent) -> Unit)?
  applying : Ref[Bool]
  subs : Array[@Objc2Runtime.Subscription]
}

///|
/// Live iOS / iPadOS / visionOS UIKit host surface driving a `UIWindow` for
/// `opraying/ui-native`.
pub struct UIKitSurface {
  priv window : @UIKit.UIWindow
  priv root_view : @UIKit.UIView
  priv nodes : Map[Int32, UIKitNode]
  priv by_testid : Map[String, Int32]
  priv next_node_id : Ref[Int32]
  priv mut window_title : String
  priv mut last_clipboard : String
  priv mut last_shared : String
  priv mut vibrate_count : Int32
  priv mut status_bar_style : @UiNative.StatusBarStyle
  priv mut appearance_override : Bool?
  priv mut focused_node : Int32?
  priv mut flush_timer : @Foundation.NSTimer?
  priv mut frame_timer : @Foundation.NSTimer?
  priv custom_views : Map[String, @UiNativeReconciler.CustomViewSpec[Int32]]
  priv mut share_handler : ((String) -> Bool)?
  priv mut device_hub : @UiNative.DeviceHub?
  priv window_subs : Array[@Objc2Runtime.Subscription]
  priv mut closed : Bool
}

///|
fn make_base_node(
  id : Int32,
  kind : @UiNative.NativeKind,
  view : @UIKit.UIView,
  content_view? : @UIKit.UIView,
) -> UIKitNode {
  {
    id,
    kind,
    view,
    content_view: content_view.unwrap_or(view),
    scroll_view: None,
    label: None,
    field: None,
    button: None,
    switch_: None,
    image_view: None,
    segmented: None,
    slider: None,
    progress: None,
    spinner: None,
    refresh: None,
    popover_overlay: None,
    popover_backdrop: None,
    pan_recognizer_gr: None,
    pan_recognizer_sub: None,
    pan_enabled: false,
    pan_axis: Any,
    hover_enabled: false,
    is_hovered: false,
    tracked_states: 0U,
    hover_recognizer_gr: None,
    hover_recognizer_sub: None,
    surface_token: None,
    pressed_surface: None,
    pressed_opacity: 1.0,
    is_pressed: false,
    corner_radius: 0.0,
    has_border: false,
    insets: @UiNative.Insets::zero(),
    popover_width: 290.0,
    popover_height: 200.0,
    want_open: false,
    popover_shown: false,
    items: [],
    selected_id: "",
    text_role: Body,
    font_size: 0.0,
    font_weight: None,
    color: Primary,
    button_variant: "",
    button_title: "",
    button_symbol: "",
    checked: false,
    disabled: false,
    last_text_value: "",
    slider_min: 0.0,
    slider_max: 1.0,
    slider_step: 0.0,
    num_value: 0.0,
    indeterminate: false,
    last_frame: @Taffy.Rect::new(x=0.0, y=0.0, w=0.0, h=0.0),
    opacity: 1.0,
    translate_x: 0.0,
    translate_y: 0.0,
    scale_x: 1.0,
    scale_y: 1.0,
    image_intrinsic_w: 0.0,
    image_intrinsic_h: 0.0,
    parent_id: -1,
    children: [],
    testid: "",
    props: Map([]),
    listener: None,
    applying: { val: false, },
    subs: [],
  }
}

///|
/// Create a `UIWindow` configured with a root `UIViewController` and semantic
/// `systemBackgroundColor` for hosting a `UIKitSurface`.
pub fn make_uikit_window(
  width~ : Double = 1024.0,
  height~ : Double = 768.0,
) -> @UIKit.UIWindow {
  let frame = @CoreFoundation.CGRect::new(0.0, 0.0, width, height)
  let win = @UIKit.UIWindow::new_with_frame(frame)
  let vc = @UIKit.UIViewController::new()
  let root_v = @UIKit.UIView::new_with_frame(frame)
  root_v.set_background_color(Some(@UIKit.UIColor::system_background_color()))
  vc.set_view(Some(root_v))
  win.set_root_view_controller(Some(vc))
  win
  .as_uiview()
  .set_background_color(Some(@UIKit.UIColor::system_background_color()))
  win
}

///|
/// Create a new `UIKitSurface` attached to `window`.
pub fn UIKitSurface::new(window : @UIKit.UIWindow) -> UIKitSurface {
  let win_view = window.as_uiview()
  let bounds = win_view.bounds()
  let host_view = match window.root_view_controller() {
    Some(vc) =>
      match vc.view() {
        Some(v) => v
        None => win_view
      }
    None => win_view
  }
  let root_view = @UIKit.UIView::new_with_frame(bounds)
  root_view.set_background_color(
    Some(@UIKit.UIColor::system_background_color()),
  )
  host_view.add_subview(root_view)
  root_view.fill_superview()

  let root_base = make_base_node(0, Root, root_view)
  let root_node : UIKitNode = {
    ..root_base,
    last_frame: @Taffy.Rect::new(
      x=bounds.origin.x,
      y=bounds.origin.y,
      w=bounds.size.width,
      h=bounds.size.height,
    ),
    testid: "root",
  }
  let nodes : Map[Int32, UIKitNode] = Map([])
  nodes[0] = root_node
  {
    window,
    root_view,
    nodes,
    by_testid: Map([]),
    next_node_id: { val: 1, },
    window_title: "",
    last_clipboard: "",
    last_shared: "",
    vibrate_count: 0,
    status_bar_style: Default,
    appearance_override: None,
    focused_node: None,
    flush_timer: None,
    frame_timer: None,
    custom_views: Map([]),
    share_handler: None,
    device_hub: None,
    window_subs: [],
    closed: false,
  }
}

///|
/// Register a custom native view implementation (`define_view`) for
/// `NativeKind::Custom(name)`.
pub fn UIKitSurface::define_view(
  self : UIKitSurface,
  name : String,
  spec : @UiNativeReconciler.CustomViewSpec[Int32],
) -> Unit {
  self.custom_views[name] = spec
}

///|
/// Register an externally constructed `UIView` with `self` and return its host
/// node id (for use inside `CustomViewSpec::create` with `define_view`).
pub fn UIKitSurface::register_view(
  self : UIKitSurface,
  view : @UIKit.UIView,
) -> Int32 {
  let id = self.next_node_id.val
  self.next_node_id.val = id + 1
  self.nodes[id] = make_base_node(id, Custom("external"), view)
  id
}

///|
/// Register an optional share callback for `share` host effects.
pub fn UIKitSurface::set_share_handler(
  self : UIKitSurface,
  handler : ((String) -> Bool)?,
) -> Unit {
  self.share_handler = handler
}

///|
/// Return the last payload passed to a `share` host effect.
pub fn UIKitSurface::last_shared(self : UIKitSurface) -> String {
  self.last_shared
}

///|
/// Return the number of `vibrate` haptic host effects executed.
pub fn UIKitSurface::vibrate_count(self : UIKitSurface) -> Int32 {
  self.vibrate_count
}

///|
/// Return the current logical window title recorded by `set_window_title`.
pub fn UIKitSurface::window_title(self : UIKitSurface) -> String {
  self.window_title
}

///|
/// Return the last clipboard string copied through `copy_clipboard`.
pub fn UIKitSurface::last_clipboard(self : UIKitSurface) -> String {
  self.last_clipboard
}

///|
/// Return the underlying `UIWindow` managed by `self`.
pub fn UIKitSurface::window(self : UIKitSurface) -> @UIKit.UIWindow {
  self.window
}

///|
/// Override the window's `UIUserInterfaceStyle` (`None` = Unspecified/System,
/// `Some(false)` = Light, `Some(true)` = Dark), refresh resolved `CALayer`
/// borders, and synchronize any attached `DeviceHub`.
pub fn UIKitSurface::set_appearance(self : UIKitSurface, dark : Bool?) -> Unit {
  self.appearance_override = dark
  let style = match dark {
    None => @UIKit.UIUserInterfaceStyle::unspecified()
    Some(false) => @UIKit.UIUserInterfaceStyle::light()
    Some(true) => @UIKit.UIUserInterfaceStyle::dark()
  }
  self.window.as_uiview().set_override_user_interface_style(style)
  self.root_view.set_override_user_interface_style(style)
  self.refresh_all_chrome()
  self.sync_device_hub()
}

///|
/// Attach a `@UiNative.DeviceHub` to `self` so appearance, safe-area insets,
/// viewport dimensions, accessibility reduce-motion, and iOS software keyboard
/// notifications stay synchronized automatically.
pub fn UIKitSurface::attach_device_hub(
  self : UIKitSurface,
  hub : @UiNative.DeviceHub,
) -> Unit {
  self.device_hub = Some(hub)
  self.sync_device_hub()
  if !is_uikit_available() {
    return
  }
  let style_sub = self.root_view.on_user_interface_style_change(fn(_v) {
    if !self.closed {
      self.refresh_all_chrome()
      self.sync_device_hub()
    }
  })
  self.window_subs.push(style_sub)

  let center = @Foundation.NSNotificationCenter::default_center()
  let show_name = @UIKit.ui_keyboard_will_show_notification().unwrap_or(
    "UIKeyboardWillShowNotification",
  )
  let hide_name = @UIKit.ui_keyboard_will_hide_notification().unwrap_or(
    "UIKeyboardWillHideNotification",
  )
  self.window_subs.push(
    center.on_notification(show_name, fn(_note) {
      if !self.closed {
        match self.device_hub {
          Some(h) =>
            h.set_keyboard({
              visible: true,
              height: 300.0,
              animation_duration_ms: 250.0,
            })
          None => ()
        }
      }
    }),
  )
  self.window_subs.push(
    center.on_notification(hide_name, fn(_note) {
      if !self.closed {
        match self.device_hub {
          Some(h) =>
            h.set_keyboard({
              visible: false,
              height: 0.0,
              animation_duration_ms: 250.0,
            })
          None => ()
        }
      }
    }),
  )
}

///|
fn UIKitSurface::current_trait_collection(
  self : UIKitSurface,
) -> @UIKit.UITraitCollection {
  match self.appearance_override {
    Some(true) =>
      @UIKit.UITraitCollection::trait_collection_with_user_interface_style(
        @UIKit.UIUserInterfaceStyle::dark(),
      )
    Some(false) =>
      @UIKit.UITraitCollection::trait_collection_with_user_interface_style(
        @UIKit.UIUserInterfaceStyle::light(),
      )
    None => self.root_view.as_uitraitenvironment().trait_collection()
  }
}

///|
fn UIKitSurface::is_dark_mode(self : UIKitSurface) -> Bool {
  match self.appearance_override {
    Some(d) => d
    None =>
      if is_uikit_available() {
        self.root_view
        .as_uitraitenvironment()
        .trait_collection()
        .user_interface_style() ==
        @UIKit.UIUserInterfaceStyle::dark()
      } else {
        false
      }
  }
}

///|
fn UIKitSurface::sync_device_hub(self : UIKitSurface) -> Unit {
  guard self.device_hub is Some(hub) else { return }
  let (w, h, scale) = self.viewport_size()
  hub.set_dimensions({ width: w, height: h, scale, })
  hub.set_color_scheme(if self.is_dark_mode() { Dark } else { Light })
  hub.set_status_bar_style(self.status_bar_style)
  hub.set_accessibility({
    ..hub.state().accessibility,
    reduce_motion: @UIKit.is_reduce_motion_enabled(),
  })
}

///|
fn UIKitSurface::sync_root_frame(self : UIKitSurface) -> Unit {
  let b = self.window.as_uiview().bounds()
  match self.window.root_view_controller() {
    Some(vc) =>
      match vc.view() {
        Some(v) => v.set_frame(b)
        None => ()
      }
    None => ()
  }
  self.root_view.set_frame(b)
  match self.nodes.get(0) {
    Some(root) =>
      root.last_frame = @Taffy.Rect::new(
        x=b.origin.x,
        y=b.origin.y,
        w=b.size.width,
        h=b.size.height,
      )
    None => ()
  }
}

///|
fn UIKitSurface::emit_event(
  self : UIKitSurface,
  node_id : Int32,
  ev : @UiNativeReconciler.NativeEvent,
) -> Unit {
  if self.closed {
    return
  }
  match self.nodes.get(node_id) {
    Some(node) =>
      match node.listener {
        Some(cb) => cb(ev)
        None => ()
      }
    None => ()
  }
}

///|
fn UIKitSurface::surface_target_view(node : UIKitNode) -> @UIKit.UIView {
  if node.kind == Popover {
    node.content_view
  } else {
    node.view
  }
}

///|
fn UIKitSurface::apply_node_chrome(
  self : UIKitSurface,
  node : UIKitNode,
) -> Unit {
  if node.kind == Spacer {
    return
  }
  let target = UIKitSurface::surface_target_view(node)
  let effective_surface = if node.is_pressed && node.pressed_surface != None {
    node.pressed_surface
  } else {
    node.surface_token
  }
  if node.kind == Button {
    if !is_filled_button_variant(node.button_variant) {
      match resolve_surface_uicolor(effective_surface) {
        Some(bg) => target.set_background_color(Some(bg))
        None =>
          if node.button_variant == "bezel" ||
            node.button_variant == "toolbar" ||
            node.button_variant == "capsule" ||
            node.button_variant == "pill" ||
            node.button_variant == "glass" ||
            node.button_variant.is_empty() {
            target.set_background_color(
              Some(@UIKit.UIColor::tertiary_system_fill_color()),
            )
          } else {
            target.set_background_color(Some(@UIKit.UIColor::clear_color()))
          }
      }
    }
  } else if node.kind == Divider {
    target.set_background_color(Some(@UIKit.UIColor::separator_color()))
  } else if node.kind == Popover {
    let bg = resolve_surface_uicolor(
      if effective_surface == None {
        Popover
      } else {
        effective_surface
      },
    )
    target.set_background_color(bg)
  } else if node.kind != TextField && node.kind != SearchField {
    match resolve_surface_uicolor(effective_surface) {
      Some(bg) => target.set_background_color(Some(bg))
      None => target.set_background_color(Some(@UIKit.UIColor::clear_color()))
    }
  }

  let layer = target.layer()
  let radius = if node.kind == Popover && node.corner_radius <= 0.0 {
    12.0
  } else if node.kind == Button &&
    node.corner_radius <= 0.0 &&
    node.button_variant != "plain" &&
    node.button_variant != "ghost" &&
    node.button_variant != "borderless" {
    7.0
  } else {
    node.corner_radius
  }
  layer.set_corner_radius(radius)
  target.set_clips_to_bounds(radius > 0.0 || node.kind == Image)

  let traits = self.current_trait_collection()
  let want_border = node.has_border || node.kind == Popover
  if want_border {
    let sep = @UIKit.UIColor::separator_color().resolved_color_with_trait_collection(
      traits,
    )
    layer.set_border_width(1.0)
    layer.set_border_color(Some(sep.cg_color()))
  } else {
    layer.set_border_width(0.0)
    layer.set_border_color(None)
  }
}

///|
fn UIKitSurface::refresh_all_chrome(self : UIKitSurface) -> Unit {
  for _, node in self.nodes {
    self.apply_node_chrome(node)
  }
  self.window.as_uiview().set_needs_display()
  self.root_view.set_needs_display()
}

///|
fn apply_node_transform(node : UIKitNode) -> Unit {
  let view = node.view
  let f = node.last_frame
  let sx = if node.scale_x > 0.0 { node.scale_x } else { 1.0 }
  let sy = if node.scale_y > 0.0 { node.scale_y } else { 1.0 }
  let has_transform = node.translate_x != 0.0 ||
    node.translate_y != 0.0 ||
    sx != 1.0 ||
    sy != 1.0
  view.set_transform(@CoreFoundation.CGAffineTransform::identity())
  view.set_frame(@CoreFoundation.CGRect::new(f.x, f.y, f.w, f.h))
  if has_transform {
    let t = @CoreGraphics.cg_affine_transform_make_translation(
      node.translate_x,
      node.translate_y,
    )
    let s = @CoreGraphics.cg_affine_transform_make_scale(sx, sy)
    view.set_transform(@CoreGraphics.cg_affine_transform_concat(s, t))
  }
}

///|
fn refresh_text_style(node : UIKitNode) -> Unit {
  let font = resolve_uifont(node.text_role, node.font_size, node.font_weight)
  let color = resolve_uicolor(node.color)
  match node.label {
    Some(lbl) => {
      lbl.set_font(font)
      lbl.set_text_color(color)
    }
    None => ()
  }
  match node.field {
    Some(tf) => {
      tf.set_font(Some(font))
      tf.set_text_color(Some(color))
    }
    None => ()
  }
}

///|
fn configure_uibutton_style(
  surface : UIKitSurface,
  node : UIKitNode,
  btn : @UIKit.UIButton,
) -> Unit {
  let normal = @UIKit.UIControlState::normal()
  let variant = node.button_variant
  let is_filled = is_filled_button_variant(variant)
  let fg = if is_filled {
    @UIKit.UIColor::white_color()
  } else if node.color != Primary {
    resolve_uicolor(node.color)
  } else if variant == "plain" || variant == "ghost" || variant == "borderless" {
    @UIKit.UIColor::label_color()
  } else {
    @UIKit.UIColor::system_blue_color()
  }
  btn.set_title_color(color=fg, for_state=normal)
  btn.set_tint_color(fg)
  if variant == "accent" || variant == "primary" {
    btn
    .as_uiview()
    .set_background_color(Some(@UIKit.UIColor::system_blue_color()))
  } else if variant == "danger" || variant == "destructive" {
    btn
    .as_uiview()
    .set_background_color(Some(@UIKit.UIColor::system_red_color()))
  } else {
    surface.apply_node_chrome(node)
  }
  let sz = if node.font_size > 0.0 { node.font_size } else { 13.0 }
  match btn.title_label() {
    Some(lbl) =>
      lbl.set_font(
        if is_filled {
          @UIKit.UIFont::system_font_of_size_weight(sz, 0.30)
        } else {
          @UIKit.UIFont::system_font_of_size(sz)
        },
      )
    None => ()
  }
  if !node.button_symbol.is_empty() {
    match system_symbol_image(node.button_symbol, point_size=sz) {
      Some(img) => btn.set_image(image=img, for_state=normal)
      None => ()
    }
  } else {
    btn.set_image(for_state=normal)
  }
  if !node.button_title.is_empty() && !node.button_symbol.is_empty() {
    btn.set_content_edge_insets(@UIKit.UIEdgeInsets::new(4.0, 10.0, 4.0, 15.0))
    btn.set_title_edge_insets(@UIKit.UIEdgeInsets::new(0.0, 5.0, 0.0, -5.0))
  } else if node.button_title.is_empty() && !node.button_symbol.is_empty() {
    btn.set_content_edge_insets(@UIKit.UIEdgeInsets::new(4.0, 4.0, 4.0, 4.0))
    btn.set_title_edge_insets(@UIKit.UIEdgeInsets::new(0.0, 0.0, 0.0, 0.0))
  } else if variant == "plain" || variant == "ghost" || variant == "borderless" {
    btn.set_content_edge_insets(@UIKit.UIEdgeInsets::new(3.0, 6.0, 3.0, 6.0))
    btn.set_title_edge_insets(@UIKit.UIEdgeInsets::new(0.0, 0.0, 0.0, 0.0))
  } else {
    btn.set_content_edge_insets(@UIKit.UIEdgeInsets::new(5.0, 11.0, 5.0, 11.0))
    btn.set_title_edge_insets(@UIKit.UIEdgeInsets::new(0.0, 0.0, 0.0, 0.0))
  }
}

///|
fn configure_checkbox_visual(node : UIKitNode, btn : @UIKit.UIButton) -> Unit {
  let normal = @UIKit.UIControlState::normal()
  let sym = if node.checked { "checkmark.square.fill" } else { "square" }
  let sz = if node.font_size > 0.0 { node.font_size } else { 15.0 }
  match system_symbol_image(sym, point_size=sz) {
    Some(img) => btn.set_image(image=img, for_state=normal)
    None => ()
  }
  let tint = if node.checked {
    @UIKit.UIColor::system_blue_color()
  } else {
    @UIKit.UIColor::secondary_label_color()
  }
  btn.set_tint_color(tint)
  btn.set_title_color(color=resolve_uicolor(node.color), for_state=normal)
  match btn.title_label() {
    Some(lbl) => lbl.set_font(@UIKit.UIFont::system_font_of_size(sz))
    None => ()
  }
  btn.set_content_edge_insets(@UIKit.UIEdgeInsets::new(2.0, 2.0, 2.0, 6.0))
  btn.set_title_edge_insets(@UIKit.UIEdgeInsets::new(0.0, 6.0, 0.0, -6.0))
}

///|
fn layout_text_child(node : UIKitNode, w : Double, h : Double) -> Unit {
  match node.label {
    Some(lbl) => {
      let lx = node.insets.left
      let ly = node.insets.top
      let lw = (w - node.insets.left - node.insets.right).max(0.0)
      let lh = (h - node.insets.top - node.insets.bottom).max(0.0)
      lbl.as_uiview().set_frame(@CoreFoundation.CGRect::new(lx, ly, lw, lh))
    }
    None => ()
  }
}

///|
fn layout_switch_children(node : UIKitNode, w : Double, h : Double) -> Unit {
  guard node.switch_ is Some(sw) else { return }
  let sw_sz = sw.as_uiview().size_that_fits(@CoreFoundation.CGSize::new(w, h))
  let sw_w = if sw_sz.width > 0.0 { sw_sz.width } else { 51.0 }
  let sw_h = if sw_sz.height > 0.0 { sw_sz.height } else { 31.0 }
  let sw_y = ((h - sw_h) * 0.5).max(0.0)
  sw.as_uiview().set_frame(@CoreFoundation.CGRect::new(0.0, sw_y, sw_w, sw_h))
  match node.label {
    Some(lbl) => {
      let lx = sw_w + 8.0
      let lw = (w - lx).max(0.0)
      lbl.as_uiview().set_frame(@CoreFoundation.CGRect::new(lx, 0.0, lw, h))
    }
    None => ()
  }
}

///|
fn layout_progress_children(node : UIKitNode, w : Double, h : Double) -> Unit {
  match node.progress {
    Some(prog) => {
      let ph = 4.0
      let py = ((h - ph) * 0.5).max(0.0)
      prog.as_uiview().set_frame(@CoreFoundation.CGRect::new(0.0, py, w, ph))
    }
    None => ()
  }
  match node.spinner {
    Some(sp) => {
      let sz = sp.as_uiview().size_that_fits(@CoreFoundation.CGSize::new(w, h))
      let sw = if sz.width > 0.0 { sz.width } else { 20.0 }
      let sh = if sz.height > 0.0 { sz.height } else { 20.0 }
      let sx = ((w - sw) * 0.5).max(0.0)
      let sy = ((h - sh) * 0.5).max(0.0)
      sp.as_uiview().set_frame(@CoreFoundation.CGRect::new(sx, sy, sw, sh))
    }
    None => ()
  }
}

///|
fn sync_segmented_selection(
  node : UIKitNode,
  seg : @UIKit.UISegmentedControl,
) -> Unit {
  let mut idx = -1L
  for i in 0..<node.items.length() {
    if node.items[i].0 == node.selected_id {
      idx = i.to_int64()
      break
    }
  }
  if seg.selected_segment_index() != idx {
    node.applying.val = true
    seg.set_selected_segment_index(idx)
    node.applying.val = false
  }
}

///|
fn rebuild_menu_button_menu(
  surface : UIKitSurface,
  node : UIKitNode,
  btn : @UIKit.UIButton,
) -> Unit {
  if !is_uikit_available() {
    return
  }
  let elems : Array[@UIKit.UIMenuElement] = []
  let node_id = node.id
  for pair in node.items {
    let item_id = pair.0
    let item_label = pair.1
    let action = @UIKit.UIAction::action_with_handler(fn(_act) {
      surface.emit_event(node_id, ChangeStr(item_id))
    })
    action.set_title(item_label)
    elems.push(action.as_uimenuelement())
  }
  let arr = @Foundation.NSArrayOf::from_array(elems)
  let menu = @UIKit.UIMenu::menu_with_children(arr)
  btn.set_menu(Some(menu))
  btn.as_uicontrol().set_shows_menu_as_primary_action(true)
}

///|
fn UIKitSurface::ensure_pan_gesture(
  self : UIKitSurface,
  node : UIKitNode,
) -> Unit {
  if !is_uikit_available() {
    return
  }
  if !node.pan_enabled {
    match node.pan_recognizer_sub {
      Some(sub) => {
        sub.cancel()
        node.pan_recognizer_sub = None
      }
      None => ()
    }
    match node.pan_recognizer_gr {
      Some(gr) => {
        node.view.remove_gesture_recognizer(gr.as_uigesturerecognizer())
        node.pan_recognizer_gr = None
      }
      None => ()
    }
    return
  }
  if node.pan_recognizer_gr is Some(_) {
    return
  }
  let node_id = node.id
  let pan = @UIKit.UIPanGestureRecognizer::new()
  let sub = pan.on_pan(fn(p) {
    let gr = p.as_uigesturerecognizer()
    let st = gr.state()
    let loc = gr.location_in_view(Some(self.root_view))
    let tr = p.translation_in_view(Some(self.root_view))
    let vel = p.velocity_in_view(Some(self.root_view))
    let touches = gr.number_of_touches().to_int()
    let (dx, dy) = match node.pan_axis {
      Horizontal => (tr.x, 0.0)
      Vertical => (0.0, tr.y)
      Any => (tr.x, tr.y)
    }
    let g : @UiNative.PanGesture = {
      x0: loc.x - dx,
      y0: loc.y - dy,
      move_x: loc.x,
      move_y: loc.y,
      dx,
      dy,
      vx: vel.x,
      vy: vel.y,
      active_touches: touches,
    }
    if st == @UIKit.UIGestureRecognizerState::began() {
      self.emit_event(node_id, Pan(Start, g))
    } else if st == @UIKit.UIGestureRecognizerState::changed() {
      self.emit_event(node_id, Pan(Move, g))
    } else if st == @UIKit.UIGestureRecognizerState::ended() {
      self.emit_event(node_id, Pan(End, g))
    } else if st == @UIKit.UIGestureRecognizerState::cancelled() ||
      st == @UIKit.UIGestureRecognizerState::failed() {
      self.emit_event(node_id, Pan(Cancel, g))
    }
  })
  node.view.add_gesture_recognizer(pan.as_uigesturerecognizer())
  node.pan_recognizer_gr = Some(pan)
  node.pan_recognizer_sub = Some(sub)
}

///|
fn UIKitSurface::position_popover_overlay(
  self : UIKitSurface,
  node : UIKitNode,
) -> Unit {
  guard node.popover_overlay is Some(overlay) else { return }
  let root_b = self.root_view.bounds()
  let pw = node.popover_width.max(120.0)
  let ph = node.popover_height.max(60.0)
  // Compute anchor origin relative to root_view by walking parent frames.
  let mut ax = node.last_frame.x
  let mut ay = node.last_frame.y
  let mut cur_parent = node.parent_id
  let mut guard_depth = 0
  while cur_parent > 0 && guard_depth < 64 {
    match self.nodes.get(cur_parent) {
      Some(p) => {
        ax += p.last_frame.x
        ay += p.last_frame.y
        cur_parent = p.parent_id
      }
      None => break
    }
    guard_depth += 1
  }
  let desired_x = ax
  let desired_y = ay + node.last_frame.h + 6.0
  let max_x = (root_b.size.width - pw - 12.0).max(12.0)
  let max_y = (root_b.size.height - ph - 12.0).max(12.0)
  let clamped_x = desired_x.max(12.0).min(max_x)
  let clamped_y = desired_y.max(12.0).min(max_y)
  overlay.set_frame(@CoreFoundation.CGRect::new(clamped_x, clamped_y, pw, ph))
  node.content_view.set_frame(@CoreFoundation.CGRect::new(0.0, 0.0, pw, ph))
  match node.popover_backdrop {
    Some(bd) => bd.as_uiview().set_frame(root_b)
    None => ()
  }
}

///|
fn UIKitSurface::open_popover_overlay(
  self : UIKitSurface,
  node : UIKitNode,
) -> Unit {
  if node.kind != Popover {
    return
  }
  let root_b = self.root_view.bounds()
  let backdrop = match node.popover_backdrop {
    Some(b) => b
    None => {
      let b = @UIKit.UIButton::button_with_type(@UIKit.UIButtonType::custom())
      b.as_uiview().set_frame(root_b)
      b
      .as_uiview()
      .set_background_color(@UIKit.UIColor::black_color().with_alpha(0.08))
      let node_id = node.id
      let sub = b.on_click(fn(_) {
        if !node.applying.val {
          self.close_popover_overlay(node)
          self.emit_event(node_id, Dismiss)
        }
      })
      node.subs.push(sub)
      node.popover_backdrop = Some(b)
      b
    }
  }
  let overlay = match node.popover_overlay {
    Some(o) => o
    None => {
      let o = @UIKit.UIView::new_with_frame(
        @CoreFoundation.CGRect::new(
          0.0,
          0.0,
          node.popover_width,
          node.popover_height,
        ),
      )
      o
      .layer()
      .set_shadow(
        r=0.0,
        g=0.0,
        b=0.0,
        a=1.0,
        opacity=0.2,
        offset_x=0.0,
        offset_y=6.0,
        radius=14.0,
      )
      o.add_subview(node.content_view)
      node.popover_overlay = Some(o)
      o
    }
  }
  self.apply_node_chrome(node)
  self.root_view.add_subview(backdrop.as_uiview())
  self.root_view.add_subview(overlay)
  self.root_view.bring_subview_to_front(backdrop.as_uiview())
  self.root_view.bring_subview_to_front(overlay)
  self.position_popover_overlay(node)
  node.popover_shown = true
}

///|
fn UIKitSurface::close_popover_overlay(
  _self : UIKitSurface,
  node : UIKitNode,
) -> Unit {
  match node.popover_overlay {
    Some(o) => o.remove_from_superview()
    None => ()
  }
  match node.popover_backdrop {
    Some(b) => b.as_uiview().remove_from_superview()
    None => ()
  }
  node.popover_shown = false
}

///|
fn UIKitSurface::create_node(
  self : UIKitSurface,
  kind : @UiNative.NativeKind,
) -> Int32 {
  let id = self.next_node_id.val
  self.next_node_id.val = id + 1

  match kind {
    Custom(name) =>
      match self.custom_views.get(name) {
        Some(spec) => {
          let custom_id = (spec.create)()
          if self.nodes.get(custom_id) is None {
            let v = @UIKit.UIView::new_with_frame(
              @CoreFoundation.CGRect::new(0.0, 0.0, 0.0, 0.0),
            )
            self.nodes[custom_id] = make_base_node(custom_id, kind, v)
          }
          return custom_id
        }
        None => ()
      }
    _ => ()
  }

  let zero_rect = @CoreFoundation.CGRect::new(0.0, 0.0, 0.0, 0.0)
  let node : UIKitNode = match kind {
    Root | VStack | HStack | ZStack | Grid | Spacer | Custom(_) => {
      let v = @UIKit.UIView::new_with_frame(zero_rect)
      make_base_node(id, kind, v)
    }
    Divider => {
      let v = @UIKit.UIView::new_with_frame(zero_rect)
      v.set_background_color(Some(@UIKit.UIColor::separator_color()))
      make_base_node(id, kind, v)
    }
    Scroll => {
      let sv = @UIKit.UIScrollView::new_with_frame(zero_rect)
      sv.set_shows_vertical_scroll_indicator(true)
      sv.set_shows_horizontal_scroll_indicator(false)
      sv.set_always_bounce_vertical(true)
      sv.set_always_bounce_horizontal(false)
      let doc = @UIKit.UIView::new_with_frame(zero_rect)
      sv.as_uiview().add_subview(doc)
      let base = make_base_node(id, kind, sv.as_uiview(), content_view=doc)
      let n : UIKitNode = { ..base, scroll_view: Some(sv), }
      if is_uikit_available() {
        n.subs.push(
          sv.on_did_scroll(fn(scroll_v) {
            if !n.applying.val {
              let off = scroll_v.content_offset()
              self.emit_event(id, Scroll(off.x, off.y))
            }
          }),
        )
      }
      n
    }
    Popover => {
      let anchor = @UIKit.UIButton::button_with_type(
        @UIKit.UIButtonType::system(),
      )
      anchor.as_uiview().set_frame(zero_rect)
      let content = @UIKit.UIView::new_with_frame(
        @CoreFoundation.CGRect::new(0.0, 0.0, 290.0, 200.0),
      )
      content.set_background_color(
        Some(@UIKit.UIColor::secondary_system_background_color()),
      )
      let base = make_base_node(
        id,
        kind,
        anchor.as_uiview(),
        content_view=content,
      )
      let n : UIKitNode = { ..base, button: Some(anchor), }
      let sub = anchor.on_click(fn(_) {
        if !n.applying.val {
          self.emit_event(id, Press)
        }
      })
      n.subs.push(sub)
      configure_uibutton_style(self, n, anchor)
      n
    }
    Label | Paragraph => {
      let container = @UIKit.UIView::new_with_frame(zero_rect)
      let lbl = @UIKit.UILabel::new_with_frame(zero_rect)
      lbl.set_font(resolve_uifont(Body, 0.0, None))
      lbl.set_text_color(@UIKit.UIColor::label_color())
      if kind == Paragraph {
        lbl.set_number_of_lines(0L)
        lbl.set_line_break_mode(@UIKit.NSLineBreakMode::by_word_wrapping())
      } else {
        lbl.set_number_of_lines(1L)
        lbl.set_line_break_mode(@UIKit.NSLineBreakMode::by_truncating_tail())
      }
      container.add_subview(lbl.as_uiview())
      let base = make_base_node(id, kind, container)
      { ..base, label: Some(lbl), }
    }
    Icon => {
      let iv = @UIKit.UIImageView::new_with_frame(zero_rect)
      iv
      .as_uiview()
      .set_content_mode(@UIKit.UIViewContentMode::scale_aspect_fit())
      iv.as_uiview().set_tint_color(@UIKit.UIColor::label_color())
      let base = make_base_node(id, kind, iv.as_uiview())
      { ..base, image_view: Some(iv), font_size: 16.0, }
    }
    Image => {
      let iv = @UIKit.UIImageView::new_with_frame(zero_rect)
      iv
      .as_uiview()
      .set_content_mode(@UIKit.UIViewContentMode::scale_aspect_fit())
      iv.as_uiview().set_clips_to_bounds(true)
      let base = make_base_node(id, kind, iv.as_uiview())
      { ..base, image_view: Some(iv), }
    }
    Button => {
      let btn = @UIKit.UIButton::button_with_type(@UIKit.UIButtonType::system())
      btn.as_uiview().set_frame(zero_rect)
      let base = make_base_node(id, kind, btn.as_uiview())
      let n : UIKitNode = { ..base, button: Some(btn), }
      n.subs.push(
        btn.on_click(fn(_) { if !n.applying.val { self.emit_event(id, Press) } }),
      )
      if is_uikit_available() {
        n.subs.push(
          btn
          .as_uicontrol()
          .on_event(@UIKit.UIControlEvents::touch_down(), fn(_) {
            if !n.applying.val {
              self.emit_event(id, PressIn)
            }
          }),
        )
        n.subs.push(
          btn
          .as_uicontrol()
          .on_event(
            @UIKit.UIControlEvents::touch_up_inside() |
            @UIKit.UIControlEvents::touch_up_outside() |
            @UIKit.UIControlEvents::touch_cancel(),
            fn(_) { if !n.applying.val { self.emit_event(id, PressOut) } },
          ),
        )
      }
      configure_uibutton_style(self, n, btn)
      n
    }
    RowButton => {
      let container = @UIKit.UIView::new_with_frame(zero_rect)
      let hit = @UIKit.UIButton::button_with_type(@UIKit.UIButtonType::custom())
      hit.as_uiview().set_frame(zero_rect)
      hit.as_uiview().set_background_color(Some(@UIKit.UIColor::clear_color()))
      container.add_subview(hit.as_uiview())
      let base = make_base_node(id, kind, container)
      let n : UIKitNode = { ..base, button: Some(hit), }
      n.subs.push(
        hit.on_click(fn(_) {
          if !n.applying.val && !n.disabled {
            self.emit_event(id, Press)
          }
        }),
      )
      if is_uikit_available() {
        n.subs.push(
          hit
          .as_uicontrol()
          .on_event(@UIKit.UIControlEvents::touch_down(), fn(_) {
            if !n.applying.val && !n.disabled {
              n.is_pressed = true
              self.apply_node_chrome(n)
              if n.pressed_opacity < 1.0 {
                n.view.set_alpha(n.pressed_opacity)
              }
              self.emit_event(id, PressIn)
            }
          }),
        )
        n.subs.push(
          hit
          .as_uicontrol()
          .on_event(
            @UIKit.UIControlEvents::touch_up_inside() |
            @UIKit.UIControlEvents::touch_up_outside() |
            @UIKit.UIControlEvents::touch_cancel(),
            fn(_) {
              if !n.applying.val {
                n.is_pressed = false
                self.apply_node_chrome(n)
                n.view.set_alpha(if n.disabled { 0.5 } else { n.opacity })
                self.emit_event(id, PressOut)
              }
            },
          ),
        )
      }
      n
    }
    Checkbox => {
      let btn = @UIKit.UIButton::button_with_type(@UIKit.UIButtonType::custom())
      btn.as_uiview().set_frame(zero_rect)
      let base = make_base_node(id, kind, btn.as_uiview())
      let n : UIKitNode = { ..base, button: Some(btn), }
      n.subs.push(
        btn.on_click(fn(_) {
          if !n.applying.val && !n.disabled {
            let next = !n.checked
            n.checked = next
            configure_checkbox_visual(n, btn)
            self.emit_event(id, ChangeBool(next))
          }
        }),
      )
      configure_checkbox_visual(n, btn)
      n
    }
    Switch => {
      let container = @UIKit.UIView::new_with_frame(zero_rect)
      let sw = @UIKit.UISwitch::new_with_frame(zero_rect)
      let lbl = @UIKit.UILabel::new_with_frame(zero_rect)
      lbl.set_font(resolve_uifont(Body, 0.0, None))
      lbl.set_text_color(@UIKit.UIColor::label_color())
      lbl.as_uiview().set_hidden_flag(true)
      container.add_subview(sw.as_uiview())
      container.add_subview(lbl.as_uiview())
      let base = make_base_node(id, kind, container)
      let n : UIKitNode = { ..base, switch_: Some(sw), label: Some(lbl), }
      if is_uikit_available() {
        n.subs.push(
          sw
          .as_uicontrol()
          .on_event(@UIKit.UIControlEvents::value_changed(), fn(_) {
            if !n.applying.val {
              let on = sw.is_on()
              n.checked = on
              self.emit_event(id, ChangeBool(on))
            }
          }),
        )
      }
      n
    }
    Segmented => {
      let seg = @UIKit.UISegmentedControl::new_with_frame(zero_rect)
      let base = make_base_node(id, kind, seg.as_uiview())
      let n : UIKitNode = { ..base, segmented: Some(seg), }
      if is_uikit_available() {
        n.subs.push(
          seg
          .as_uicontrol()
          .on_event(@UIKit.UIControlEvents::value_changed(), fn(_) {
            if !n.applying.val {
              let idx = seg.selected_segment_index().to_int()
              if idx >= 0 && idx < n.items.length() {
                let sel_id = n.items[idx].0
                n.selected_id = sel_id
                self.emit_event(id, ChangeStr(sel_id))
              }
            }
          }),
        )
      }
      n
    }
    MenuButton => {
      let btn = @UIKit.UIButton::button_with_type(@UIKit.UIButtonType::system())
      btn.as_uiview().set_frame(zero_rect)
      let base = make_base_node(id, kind, btn.as_uiview())
      let n : UIKitNode = { ..base, button: Some(btn), }
      configure_uibutton_style(self, n, btn)
      n
    }
    SearchField | TextField => {
      let tf = @UIKit.UITextField::new_with_frame(zero_rect)
      tf.set_border_style(@UIKit.UITextBorderStyle::rounded_rect())
      tf.set_font(Some(resolve_uifont(Body, 13.0, None)))
      tf.set_text_color(Some(@UIKit.UIColor::label_color()))
      if kind == SearchField {
        tf.set_clear_button_mode(@UIKit.UITextFieldViewMode::while_editing())
        match system_symbol_image("magnifyingglass", point_size=13.0) {
          Some(img) => {
            let icon_wrap = @UIKit.UIView::new_with_frame(
              @CoreFoundation.CGRect::new(0.0, 0.0, 26.0, 20.0),
            )
            let iv = @UIKit.UIImageView::new_with_frame(
              @CoreFoundation.CGRect::new(6.0, 2.0, 16.0, 16.0),
            )
            iv.set_image(Some(img))
            iv
            .as_uiview()
            .set_tint_color(@UIKit.UIColor::secondary_label_color())
            iv
            .as_uiview()
            .set_content_mode(@UIKit.UIViewContentMode::scale_aspect_fit())
            icon_wrap.add_subview(iv.as_uiview())
            tf.set_left_view(Some(icon_wrap))
            tf.set_left_view_mode(@UIKit.UITextFieldViewMode::always())
          }
          None => ()
        }
      }
      let base = make_base_node(id, kind, tf.as_uiview())
      let n : UIKitNode = { ..base, field: Some(tf), }
      n.subs.push(
        tf.on_text_changed(fn(_f, text) {
          if !n.applying.val && text != n.last_text_value {
            n.last_text_value = text
            self.emit_event(id, Edit(text))
          }
        }),
      )
      n.subs.push(
        tf.on_submit(fn(_text) {
          if !n.applying.val {
            self.emit_event(id, KeyDown("Enter"))
          }
        }),
      )
      if is_uikit_available() {
        n.subs.push(
          tf
          .as_uicontrol()
          .on_event(@UIKit.UIControlEvents::editing_did_begin(), fn(_) {
            if self.focused_node != Some(id) {
              match self.focused_node {
                Some(prev) => self.emit_event(prev, Focus(false))
                None => ()
              }
              self.focused_node = Some(id)
              self.emit_event(id, Focus(true))
            }
          }),
        )
        n.subs.push(
          tf
          .as_uicontrol()
          .on_event(@UIKit.UIControlEvents::editing_did_end(), fn(_) {
            if self.focused_node == Some(id) {
              self.focused_node = None
              self.emit_event(id, Focus(false))
            }
          }),
        )
      }
      n
    }
    Slider => {
      let sl = @UIKit.UISlider::new_with_frame(zero_rect)
      sl.set_minimum_value(0.0)
      sl.set_maximum_value(1.0)
      sl.set_value(0.0)
      let base = make_base_node(id, kind, sl.as_uiview())
      let n : UIKitNode = { ..base, slider: Some(sl), }
      if is_uikit_available() {
        n.subs.push(
          sl
          .as_uicontrol()
          .on_event(@UIKit.UIControlEvents::value_changed(), fn(_) {
            if !n.applying.val {
              let raw = sl.value()
              let snapped = snap_slider_value(
                raw,
                n.slider_min,
                n.slider_max,
                n.slider_step,
              )
              if snapped != raw {
                n.applying.val = true
                sl.set_value(snapped)
                n.applying.val = false
              }
              n.num_value = snapped
              self.emit_event(id, ChangeNum(snapped))
            }
          }),
        )
      }
      n
    }
    Progress => {
      let container = @UIKit.UIView::new_with_frame(zero_rect)
      let prog = @UIKit.UIProgressView::new_with_frame(zero_rect)
      let sp = @UIKit.UIActivityIndicatorView::new_with_activity_indicator_style(
        @UIKit.UIActivityIndicatorViewStyle::medium(),
      )
      sp.set_hides_when_stopped(true)
      sp.as_uiview().set_hidden_flag(true)
      container.add_subview(prog.as_uiview())
      container.add_subview(sp.as_uiview())
      let base = make_base_node(id, kind, container)
      { ..base, progress: Some(prog), spinner: Some(sp), }
    }
    RefreshControl => {
      let rc = @UIKit.UIRefreshControl::new_with_frame(zero_rect)
      let base = make_base_node(id, kind, rc.as_uiview())
      let n : UIKitNode = { ..base, refresh: Some(rc), }
      if is_uikit_available() {
        n.subs.push(
          rc
          .as_uicontrol()
          .on_event(@UIKit.UIControlEvents::value_changed(), fn(_) {
            if !n.applying.val {
              self.emit_event(id, Refresh)
            }
          }),
        )
      }
      n
    }
  }

  self.nodes[id] = node
  id
}

///|
fn remove_child_id(arr : Array[Int32], child_id : Int32) -> Unit {
  for i in 0..<arr.length() {
    if arr[i] == child_id {
      ignore(arr.remove(i))
      return
    }
  }
}

///|
fn UIKitSurface::detach_node(self : UIKitSurface, node_id : Int32) -> Unit {
  guard self.nodes.get(node_id) is Some(child) else { return }
  if child.parent_id >= 0 {
    match self.nodes.get(child.parent_id) {
      Some(parent) => {
        remove_child_id(parent.children, node_id)
        if child.kind == RefreshControl {
          match parent.scroll_view {
            Some(sv) => sv.set_refresh_control(None)
            None => ()
          }
        }
      }
      None => ()
    }
    child.parent_id = -1
  }
  child.view.remove_from_superview()
}

///|
fn UIKitSurface::insert_before(
  self : UIKitSurface,
  parent_id : Int32,
  child_id : Int32,
  before_id : Int32?,
) -> Unit {
  guard self.nodes.get(parent_id) is Some(parent) else { return }
  guard self.nodes.get(child_id) is Some(child) else { return }
  if child.parent_id >= 0 {
    self.detach_node(child_id)
  }
  child.parent_id = parent_id

  if child.kind == RefreshControl {
    match (parent.scroll_view, child.refresh) {
      (Some(sv), Some(rc)) => {
        parent.children.push(child_id)
        sv.set_refresh_control(Some(rc))
        return
      }
      _ => ()
    }
  }

  match before_id {
    Some(bid) => {
      let mut idx = -1
      for i in 0..<parent.children.length() {
        if parent.children[i] == bid {
          idx = i
          break
        }
      }
      if idx >= 0 {
        parent.children.insert(idx, child_id)
        match self.nodes.get(bid) {
          Some(before_node) =>
            parent.content_view.insert_subview_below_subview(
              child.view,
              before_node.view,
            )
          None => parent.content_view.add_subview(child.view)
        }
      } else {
        parent.children.push(child_id)
        parent.content_view.add_subview(child.view)
      }
    }
    None => {
      parent.children.push(child_id)
      parent.content_view.add_subview(child.view)
    }
  }
}

///|
fn UIKitSurface::destroy_node(self : UIKitSurface, node_id : Int32) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  match node.kind {
    Custom(name) =>
      match self.custom_views.get(name) {
        Some(spec) => (spec.destroy)(node_id)
        None => ()
      }
    _ => ()
  }
  self.detach_node(node_id)
  if node.kind == Popover {
    self.close_popover_overlay(node)
  }
  match node.scroll_view {
    Some(sv) => sv.set_delegate(None)
    None => ()
  }
  match node.pan_recognizer_sub {
    Some(sub) => {
      sub.cancel()
      node.pan_recognizer_sub = None
    }
    None => ()
  }
  match node.pan_recognizer_gr {
    Some(gr) => {
      node.view.remove_gesture_recognizer(gr.as_uigesturerecognizer())
      node.pan_recognizer_gr = None
    }
    None => ()
  }
  match node.hover_recognizer_sub {
    Some(sub) => {
      sub.cancel()
      node.hover_recognizer_sub = None
    }
    None => ()
  }
  match node.hover_recognizer_gr {
    Some(gr) => {
      node.view.remove_gesture_recognizer(gr.as_uigesturerecognizer())
      node.hover_recognizer_gr = None
    }
    None => ()
  }
  for sub in node.subs {
    sub.cancel()
  }
  node.subs.clear()
  node.listener = None
  if !node.testid.is_empty() {
    match self.by_testid.get(node.testid) {
      Some(existing) if existing == node_id =>
        self.by_testid.remove(node.testid)
      _ => ()
    }
  }
  if self.focused_node == Some(node_id) {
    self.focused_node = None
  }
  self.nodes.remove(node_id)
}

///|
fn UIKitSurface::set_prop(
  self : UIKitSurface,
  node_id : Int32,
  prop : @UiNativeReconciler.NativeProp,
) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  node.props[prop.key()] = prop

  match node.kind {
    Custom(name) =>
      match self.custom_views.get(name) {
        Some(spec) => (spec.set_prop)(node_id, prop)
        None => ()
      }
    _ => ()
  }

  match prop {
    TestId(id_str) => {
      if !node.testid.is_empty() {
        match self.by_testid.get(node.testid) {
          Some(existing) if existing == node_id =>
            self.by_testid.remove(node.testid)
          _ => ()
        }
      }
      node.testid = id_str
      if !id_str.is_empty() {
        self.by_testid[id_str] = node_id
      }
    }
    Tooltip(tip) =>
      node.view.set_accessibility_label(
        if tip.is_empty() {
          None
        } else {
          Some(tip)
        },
      )
    Padding(insets) => {
      node.insets = insets
      if (node.kind == Label || node.kind == Paragraph) &&
        (node.last_frame.w > 0.0 || node.last_frame.h > 0.0) {
        layout_text_child(node, node.last_frame.w, node.last_frame.h)
      }
    }
    Align(a) =>
      match node.label {
        Some(lbl) if node.kind == Label || node.kind == Paragraph =>
          lbl.set_text_alignment(resolve_text_alignment(a))
        _ => ()
      }
    Wrap(w) =>
      if node.kind == Label {
        match node.label {
          Some(lbl) =>
            match w {
              Wrap => {
                lbl.set_number_of_lines(0L)
                lbl.set_line_break_mode(
                  @UIKit.NSLineBreakMode::by_word_wrapping(),
                )
              }
              NoWrap => {
                lbl.set_number_of_lines(1L)
                lbl.set_line_break_mode(
                  @UIKit.NSLineBreakMode::by_truncating_tail(),
                )
              }
            }
          None => ()
        }
        if node.last_frame.w > 0.0 || node.last_frame.h > 0.0 {
          layout_text_child(node, node.last_frame.w, node.last_frame.h)
        }
      }
    Width(w) => if node.kind == Popover && w > 0.0 { node.popover_width = w }
    Height(h) => if node.kind == Popover && h > 0.0 { node.popover_height = h }
    Horizontal(h) =>
      if node.kind == Scroll {
        match node.scroll_view {
          Some(sv) => {
            sv.set_shows_horizontal_scroll_indicator(h)
            sv.set_shows_vertical_scroll_indicator(!h)
            sv.set_always_bounce_horizontal(h)
            sv.set_always_bounce_vertical(!h)
          }
          None => ()
        }
      }
    Surface(tok) =>
      if node.kind != Spacer && node.surface_token != tok {
        node.surface_token = tok
        self.apply_node_chrome(node)
      }
    CornerRadius(r) =>
      if node.kind != Spacer {
        node.corner_radius = if r > 0.0 { r } else { 0.0 }
        self.apply_node_chrome(node)
      }
    Border(b) =>
      if node.kind != Spacer && node.has_border != b {
        node.has_border = b
        self.apply_node_chrome(node)
      }
    Variant(v) => {
      node.button_variant = v
      match node.button {
        Some(btn) if node.kind == Button ||
          node.kind == MenuButton ||
          node.kind == Popover => configure_uibutton_style(self, node, btn)
        _ => ()
      }
    }
    TextRole(role) => {
      node.text_role = role
      refresh_text_style(node)
    }
    FontSize(sz) => {
      node.font_size = sz
      if node.kind == Icon {
        if !node.button_symbol.is_empty() {
          match node.image_view {
            Some(iv) =>
              iv.set_image(
                system_symbol_image(
                  node.button_symbol,
                  point_size=if sz > 0.0 { sz } else { 16.0 },
                ),
              )
            None => ()
          }
        }
      } else if node.kind == Checkbox {
        match node.button {
          Some(btn) => configure_checkbox_visual(node, btn)
          None => ()
        }
      } else if node.kind == Button ||
        node.kind == MenuButton ||
        node.kind == Popover {
        match node.button {
          Some(btn) => configure_uibutton_style(self, node, btn)
          None => ()
        }
      } else {
        refresh_text_style(node)
      }
    }
    FontWeight(w) => {
      node.font_weight = Some(w)
      refresh_text_style(node)
    }
    Color(c) => {
      node.color = c
      if node.kind == Icon {
        match node.image_view {
          Some(iv) => iv.as_uiview().set_tint_color(resolve_uicolor(c))
          None => ()
        }
      } else if node.kind == Image {
        match node.image_view {
          Some(iv) => iv.as_uiview().set_tint_color(resolve_uicolor(c))
          None => ()
        }
      } else if node.kind == Checkbox {
        match node.button {
          Some(btn) => configure_checkbox_visual(node, btn)
          None => ()
        }
      } else if node.kind == Button ||
        node.kind == MenuButton ||
        node.kind == Popover {
        match node.button {
          Some(btn) => configure_uibutton_style(self, node, btn)
          None => ()
        }
      } else if node.kind == RefreshControl {
        match node.refresh {
          Some(rc) => rc.set_tint_color(resolve_uicolor(c))
          None => ()
        }
      } else {
        refresh_text_style(node)
      }
    }
    Text(txt) =>
      match node.label {
        Some(lbl) => {
          lbl.set_text(Some(@Foundation.NSString::of(txt)))
          if (node.kind == Label || node.kind == Paragraph) &&
            (node.last_frame.w > 0.0 || node.last_frame.h > 0.0) {
            layout_text_child(node, node.last_frame.w, node.last_frame.h)
          }
        }
        None => ()
      }
    Title(t) =>
      if node.kind == Switch {
        match node.label {
          Some(lbl) => {
            lbl.set_text(Some(@Foundation.NSString::of(t)))
            lbl.as_uiview().set_hidden_flag(t.is_empty())
            if node.last_frame.w > 0.0 || node.last_frame.h > 0.0 {
              layout_switch_children(node, node.last_frame.w, node.last_frame.h)
            }
          }
          None => ()
        }
      } else {
        match node.button {
          Some(btn) => {
            node.button_title = t
            btn.set_title(
              title=@Foundation.NSString::of(t),
              for_state=@UIKit.UIControlState::normal(),
            )
            if node.kind == Checkbox {
              configure_checkbox_visual(node, btn)
            } else if node.kind != RowButton {
              configure_uibutton_style(self, node, btn)
            }
          }
          None => ()
        }
      }
    Value(v) =>
      match node.field {
        Some(tf) if node.kind == TextField || node.kind == SearchField =>
          if !has_active_ime_marked_text(tf) && tf.text().unwrap_or("") != v {
            node.applying.val = true
            node.last_text_value = v
            tf.set_text(Some(@Foundation.NSString::of(v)))
            node.applying.val = false
          }
        _ => ()
      }
    NumValue(v) => {
      node.num_value = v
      match node.slider {
        Some(sl) =>
          if sl.value() != v {
            node.applying.val = true
            sl.set_value(v)
            node.applying.val = false
          }
        None => ()
      }
      match node.progress {
        Some(prog) => {
          let span = node.slider_max - node.slider_min
          let ratio = if span > 0.0 {
            ((v - node.slider_min) / span).max(0.0).min(1.0)
          } else {
            0.0
          }
          prog.set_progress(ratio)
        }
        None => ()
      }
    }
    Checked(b) => {
      node.checked = b
      if node.kind == Checkbox {
        match node.button {
          Some(btn) => configure_checkbox_visual(node, btn)
          None => ()
        }
      } else if node.kind == Switch {
        match node.switch_ {
          Some(sw) =>
            if sw.is_on() != b {
              node.applying.val = true
              sw.set_on(b)
              node.applying.val = false
            }
          None => ()
        }
      } else if node.kind == RefreshControl {
        match node.refresh {
          Some(rc) =>
            if b {
              rc.begin_refreshing()
            } else {
              rc.end_refreshing()
            }
          None => ()
        }
      }
    }
    Selected(sel_id) => {
      node.selected_id = sel_id
      match node.segmented {
        Some(seg) => sync_segmented_selection(node, seg)
        None => ()
      }
    }
    Min(v) => {
      node.slider_min = v
      match node.slider {
        Some(sl) => sl.set_minimum_value(v)
        None => ()
      }
      match node.progress {
        Some(prog) => {
          let span = node.slider_max - node.slider_min
          let ratio = if span > 0.0 {
            ((node.num_value - node.slider_min) / span).max(0.0).min(1.0)
          } else {
            0.0
          }
          prog.set_progress(ratio)
        }
        None => ()
      }
    }
    Max(v) => {
      node.slider_max = v
      match node.slider {
        Some(sl) => sl.set_maximum_value(v)
        None => ()
      }
      match node.progress {
        Some(prog) => {
          let span = node.slider_max - node.slider_min
          let ratio = if span > 0.0 {
            ((node.num_value - node.slider_min) / span).max(0.0).min(1.0)
          } else {
            0.0
          }
          prog.set_progress(ratio)
        }
        None => ()
      }
    }
    Step(s) => node.slider_step = s
    Indeterminate(ind) => {
      node.indeterminate = ind
      match (node.progress, node.spinner) {
        (Some(prog), Some(sp)) => {
          prog.as_uiview().set_hidden_flag(ind)
          sp.as_uiview().set_hidden_flag(!ind)
          if ind {
            sp.start_animating()
          } else {
            sp.stop_animating()
          }
        }
        _ => ()
      }
    }
    Placeholder(ph) =>
      match node.field {
        Some(tf) =>
          tf.set_placeholder(
            if ph.is_empty() {
              None
            } else {
              Some(@Foundation.NSString::of(ph))
            },
          )
        None => ()
      }
    Symbol(sym) => {
      node.button_symbol = sym
      match node.image_view {
        Some(iv) => {
          let sz = if node.font_size > 0.0 { node.font_size } else { 16.0 }
          iv.set_image(system_symbol_image(sym, point_size=sz))
          iv.as_uiview().set_tint_color(resolve_uicolor(node.color))
        }
        None => ()
      }
      match node.button {
        Some(btn) if node.kind == Button ||
          node.kind == MenuButton ||
          node.kind == Popover => configure_uibutton_style(self, node, btn)
        _ => ()
      }
    }
    Items(pairs) => {
      node.items = pairs
      match node.segmented {
        Some(seg) => {
          node.applying.val = true
          seg.remove_all_segments()
          for i in 0..<pairs.length() {
            seg.insert_segment_with_title(
              Some(@Foundation.NSString::of(pairs[i].1)),
              at_index=i.to_uint64(),
              animated=false,
            )
          }
          node.applying.val = false
          sync_segmented_selection(node, seg)
        }
        None => ()
      }
      if node.kind == MenuButton {
        match node.button {
          Some(btn) => rebuild_menu_button_menu(self, node, btn)
          None => ()
        }
      }
    }
    Open(is_open) =>
      if node.kind == Popover {
        node.want_open = is_open
        if !is_open && node.popover_shown {
          node.applying.val = true
          self.close_popover_overlay(node)
          node.applying.val = false
        }
      }
    Disabled(d) => {
      node.disabled = d
      let enabled = !d
      match node.button {
        Some(btn) => btn.as_uicontrol().set_enabled(enabled)
        None => ()
      }
      match node.switch_ {
        Some(sw) => sw.as_uicontrol().set_enabled(enabled)
        None => ()
      }
      match node.segmented {
        Some(seg) => seg.as_uicontrol().set_enabled(enabled)
        None => ()
      }
      match node.slider {
        Some(sl) => sl.as_uicontrol().set_enabled(enabled)
        None => ()
      }
      match node.field {
        Some(tf) => tf.as_uicontrol().set_enabled(enabled)
        None => ()
      }
      if node.kind == RowButton || node.kind == Button {
        node.view.set_alpha(if d { 0.45 } else { node.opacity })
      }
    }
    Opacity(op) => {
      let clamped = if op < 0.0 { 0.0 } else if op > 1.0 { 1.0 } else { op }
      node.opacity = clamped
      node.view.set_alpha(if node.disabled { clamped * 0.45 } else { clamped })
    }
    TranslateX(tx) => {
      node.translate_x = tx
      apply_node_transform(node)
    }
    TranslateY(ty) => {
      node.translate_y = ty
      apply_node_transform(node)
    }
    ScaleX(sx) => {
      node.scale_x = sx
      apply_node_transform(node)
    }
    ScaleY(sy) => {
      node.scale_y = sy
      apply_node_transform(node)
    }
    ImageSource(src) =>
      match node.image_view {
        Some(iv) => {
          let loaded : @UIKit.UIImage? = match src {
            FilePath(path) =>
              if path.is_empty() {
                None
              } else {
                let url = @Foundation.NSURL::file_url_with_path(path)
                match @Foundation.NSData::data_with_contents_of_url(url) {
                  Some(data) => @UIKit.UIImage::from_data(data)
                  None => None
                }
              }
            RawBytes(data) =>
              if data.length() == 0 {
                None
              } else {
                @UIKit.UIImage::from_bytes(data)
              }
            Symbol(sym) => system_symbol_image(sym, point_size=24.0)
          }
          match loaded {
            Some(img) => {
              let (iw, ih) = img.pixel_size()
              node.image_intrinsic_w = iw
              node.image_intrinsic_h = ih
              iv.set_image(Some(img))
              if node.color != Primary {
                iv.as_uiview().set_tint_color(resolve_uicolor(node.color))
              }
            }
            None => {
              node.image_intrinsic_w = 0.0
              node.image_intrinsic_h = 0.0
              iv.set_image(None)
            }
          }
        }
        None => ()
      }
    ImageFit(fit) =>
      match node.image_view {
        Some(iv) => {
          let mode = match fit {
            Contain => @UIKit.UIViewContentMode::scale_aspect_fit()
            Cover => @UIKit.UIViewContentMode::scale_aspect_fill()
            Fill => @UIKit.UIViewContentMode::scale_to_fill()
            Center => @UIKit.UIViewContentMode::center()
          }
          iv.as_uiview().set_content_mode(mode)
        }
        None => ()
      }
    PanEnabled(en) => {
      node.pan_enabled = en
      self.ensure_pan_gesture(node)
    }
    PanAxis(ax) => node.pan_axis = ax
    PressedSurface(tok) => node.pressed_surface = tok
    PressedOpacity(op) => node.pressed_opacity = op
    HoverEnabled(en) => {
      node.hover_enabled = en
      self.ensure_hover_gesture(node)
    }
    PanThreshold(_)
    | PanCapture(_)
    | PanCancelable(_)
    | Spacing(_)
    | Grow(_)
    | FlexGrow(_)
    | FlexShrink(_)
    | FillCross(_)
    | Justify(_)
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
    | Selectable(_)
    | AnchorWidth(_)
    | HoverSurface(_)
    | ClassName(_)
    | Chrome(_)
    | CustomProp(_, _) => ()
  }
}

///|
fn uikit_weight_from_css(weight : Int32) -> Double {
  if weight >= 700 {
    0.40
  } else if weight >= 600 {
    0.30
  } else if weight >= 500 {
    0.23
  } else if weight > 0 && weight <= 300 {
    -0.40
  } else {
    0.0
  }
}

///|
fn rgba_to_uicolor(c : @TailwindTokens.RgbaColor) -> @UIKit.UIColor {
  @UIKit.UIColor::color_with_red(
    c.r().to_double() / 255.0,
    green=c.g().to_double() / 255.0,
    blue=c.b().to_double() / 255.0,
    alpha=c.a().to_double() / 255.0,
  )
}

///|
fn uikit_border_from_visuals(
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
fn UIKitSurface::apply_visuals(
  self : UIKitSurface,
  node_id : Int32,
  visuals : @FabricStyle.NodeVisuals,
  _patch : @FabricStyle.VisualPatch,
) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  node.view.set_hidden(visuals.view.hidden)
  let op = if visuals.view.opacity < 0.0 {
    0.0
  } else if visuals.view.opacity > 1.0 {
    1.0
  } else {
    visuals.view.opacity
  }
  node.opacity = op
  node.view.set_alpha(op)
  let tr = visuals.view.transform
  if node.translate_x != tr.tx ||
    node.translate_y != tr.ty ||
    node.scale_x != tr.sx ||
    node.scale_y != tr.sy {
    node.translate_x = tr.tx
    node.translate_y = tr.ty
    node.scale_x = tr.sx
    node.scale_y = tr.sy
    apply_node_transform(node)
  }
  let layer = node.view.layer()
  match visuals.chrome_mode {
    Styled => {
      node.view.set_background_color(
        Some(rgba_to_uicolor(visuals.view.background)),
      )
      let rad = match visuals.view.corner_radii {
        Some(cr) => cr.tl.max(0.0)
        None => 0.0
      }
      node.corner_radius = rad
      layer.set_corner_radius(rad)
      node.view.set_clips_to_bounds(
        rad > 0.0 || visuals.view.clips || node.kind == Image,
      )
      match uikit_border_from_visuals(visuals.view.border_sides) {
        Some((bw, bc)) => {
          node.has_border = true
          layer.set_border_width(bw)
          layer.set_border_color(Some(rgba_to_uicolor(bc).cg_color()))
        }
        None => {
          node.has_border = false
          layer.set_border_width(0.0)
          layer.set_border_color(None)
        }
      }
      let font_sz = if visuals.text.font_size > 0.0 {
        visuals.text.font_size
      } else {
        14.0
      }
      let fw = uikit_weight_from_css(visuals.text.font_weight)
      let ui_font = if fw == 0.0 {
        @UIKit.UIFont::system_font_of_size(font_sz)
      } else {
        @UIKit.UIFont::system_font_of_size_weight(font_sz, fw)
      }
      let has_text_col = visuals.text.color_explicit ||
        visuals.text.color.a() > 0
      let text_col = rgba_to_uicolor(visuals.text.color)
      match node.label {
        Some(lbl) => {
          lbl.set_font(ui_font)
          if has_text_col {
            lbl.set_text_color(text_col)
          } else {
            lbl.set_text_color(resolve_uicolor(node.color))
          }
        }
        None => ()
      }
      match node.field {
        Some(tf) => {
          tf.set_font(Some(ui_font))
          if has_text_col {
            tf.set_text_color(Some(text_col))
          } else {
            tf.set_text_color(Some(@UIKit.UIColor::label_color()))
          }
        }
        None => ()
      }
      match node.button {
        Some(btn) if node.kind != RowButton => {
          match btn.title_label() {
            Some(lbl) => lbl.set_font(ui_font)
            None => ()
          }
          if has_text_col {
            btn.set_title_color(
              color=text_col,
              for_state=@UIKit.UIControlState::normal(),
            )
            btn.set_tint_color(text_col)
          } else {
            let fg = if node.button_variant == "accent" ||
              node.button_variant == "primary" ||
              node.button_variant == "danger" ||
              node.button_variant == "destructive" {
              @UIKit.UIColor::white_color()
            } else {
              @UIKit.UIColor::system_blue_color()
            }
            btn.set_title_color(
              color=fg,
              for_state=@UIKit.UIControlState::normal(),
            )
            btn.set_tint_color(fg)
          }
        }
        _ => ()
      }
    }
    System(_) => {
      // Suppress conflicting outer box fills & borders so OS controls never get double chrome.
      node.view.set_background_color(Some(@UIKit.UIColor::clear_color()))
      node.corner_radius = 0.0
      node.has_border = false
      layer.set_corner_radius(0.0)
      layer.set_border_width(0.0)
      layer.set_border_color(None)
      match visuals.system {
        Some(sys) => {
          match sys.tint_color {
            Some(tc) => node.view.set_tint_color(rgba_to_uicolor(tc))
            None => ()
          }
          if sys.font_size > 0.0 {
            let fw = uikit_weight_from_css(sys.font_weight)
            let sys_font = if fw == 0.0 {
              @UIKit.UIFont::system_font_of_size(sys.font_size)
            } else {
              @UIKit.UIFont::system_font_of_size_weight(sys.font_size, fw)
            }
            match node.label {
              Some(lbl) => lbl.set_font(sys_font)
              None => ()
            }
            match node.field {
              Some(tf) => tf.set_font(Some(sys_font))
              None => ()
            }
            match node.button {
              Some(btn) if node.kind != RowButton =>
                match btn.title_label() {
                  Some(lbl) => lbl.set_font(sys_font)
                  None => ()
                }
              _ => ()
            }
          }
          match sys.text_color {
            Some(tc) => {
              let col = rgba_to_uicolor(tc)
              match node.label {
                Some(lbl) => lbl.set_text_color(col)
                None => ()
              }
              match node.field {
                Some(tf) => tf.set_text_color(Some(col))
                None => ()
              }
              match node.button {
                Some(btn) if node.kind != RowButton =>
                  btn.set_title_color(
                    color=col,
                    for_state=@UIKit.UIControlState::normal(),
                  )
                _ => ()
              }
            }
            None => ()
          }
        }
        None => ()
      }
    }
  }
}

///|
fn UIKitSurface::set_listener(
  self : UIKitSurface,
  node_id : Int32,
  listener : ((@UiNativeReconciler.NativeEvent) -> Unit)?,
) -> Unit {
  match self.nodes.get(node_id) {
    Some(node) => node.listener = listener
    None => ()
  }
}

///|
fn UIKitSurface::viewport_size(self : UIKitSurface) -> (Double, Double, Double) {
  self.sync_root_frame()
  let b = self.window.as_uiview().bounds()
  let w = if b.size.width > 0.0 { b.size.width } else { 393.0 }
  let h = if b.size.height > 0.0 { b.size.height } else { 852.0 }
  let raw_scale = self.window.as_uiview().backing_scale_factor()
  let scale = if raw_scale > 0.0 { raw_scale } else { 2.0 }
  (w, h, scale)
}

///|
fn UIKitSurface::titlebar_safe_insets(self : UIKitSurface) -> @UiNative.Insets {
  if is_uikit_available() {
    insets_from_ui_edge_insets(self.window.as_uiview().safe_area_insets())
  } else {
    @UiNative.Insets::zero()
  }
}

///|
fn UIKitSurface::measure_leaf(
  self : UIKitSurface,
  node_id : Int32,
  avail_w : Double?,
  avail_h : Double?,
) -> (Double, Double) {
  guard self.nodes.get(node_id) is Some(node) else { return (0.0, 0.0) }
  match node.kind {
    Custom(name) =>
      match self.custom_views.get(name) {
        Some(spec) => return (spec.measure_leaf)(node_id, avail_w, avail_h)
        None => return (0.0, 0.0)
      }
    _ => ()
  }
  let pad_w = node.insets.left + node.insets.right
  let pad_h = node.insets.top + node.insets.bottom
  let aw = avail_w.unwrap_or(10000.0)
  let ah = avail_h.unwrap_or(10000.0)
  match node.kind {
    Label | Paragraph =>
      match node.label {
        Some(lbl) => {
          let inner_avail_w = match avail_w {
            Some(v) if v - pad_w > 1.0 => v - pad_w
            _ => 10000.0
          }
          let sz = lbl
            .as_uiview()
            .size_that_fits(@CoreFoundation.CGSize::new(inner_avail_w, 10000.0))
          (sz.width.ceil() + pad_w, sz.height.ceil() + pad_h)
        }
        None => (pad_w, pad_h)
      }
    Icon => {
      let sz = if node.font_size > 0.0 { node.font_size } else { 16.0 }
      (sz + pad_w, sz + pad_h)
    }
    Button | MenuButton | Popover | Checkbox =>
      match node.button {
        Some(btn) => {
          let sz = btn
            .as_uiview()
            .size_that_fits(@CoreFoundation.CGSize::new(aw, ah))
          let extra_w = if node.kind == Checkbox { 8.0 } else { 0.0 }
          let w = if sz.width > 0.0 { sz.width.ceil() + extra_w } else { 28.0 }
          let h = if sz.height > 0.0 { sz.height.ceil() } else { 28.0 }
          (w, h)
        }
        None => (28.0, 28.0)
      }
    Switch =>
      match node.switch_ {
        Some(sw) => {
          let sw_sz = sw
            .as_uiview()
            .size_that_fits(@CoreFoundation.CGSize::new(aw, ah))
          let sw_w = if sw_sz.width > 0.0 { sw_sz.width.ceil() } else { 51.0 }
          let sw_h = if sw_sz.height > 0.0 { sw_sz.height.ceil() } else { 31.0 }
          match node.label {
            Some(lbl) if !lbl.text().unwrap_or("").is_empty() => {
              let lsz = lbl
                .as_uiview()
                .size_that_fits(@CoreFoundation.CGSize::new(aw, ah))
              (sw_w + 8.0 + lsz.width.ceil(), sw_h.max(lsz.height.ceil()))
            }
            _ => (sw_w, sw_h)
          }
        }
        None => (51.0, 31.0)
      }
    Segmented =>
      match node.segmented {
        Some(seg) => {
          let sz = seg
            .as_uiview()
            .size_that_fits(@CoreFoundation.CGSize::new(aw, ah))
          let w = if sz.width > 0.0 { sz.width.ceil() } else { 120.0 }
          let h = if sz.height > 0.0 { sz.height.ceil() } else { 32.0 }
          (w, h)
        }
        None => (120.0, 32.0)
      }
    SearchField | TextField =>
      match node.field {
        Some(tf) => {
          let sz = tf
            .as_uiview()
            .size_that_fits(@CoreFoundation.CGSize::new(aw, ah))
          let min_w = match avail_w {
            Some(v) => 120.0.min(v)
            None => 120.0
          }
          let w = sz.width.ceil().max(min_w)
          let h = sz.height.ceil().max(32.0)
          (w, h)
        }
        None => (120.0, 32.0)
      }
    Slider =>
      match node.slider {
        Some(sl) => {
          let sz = sl
            .as_uiview()
            .size_that_fits(@CoreFoundation.CGSize::new(aw, ah))
          let min_w = match avail_w {
            Some(v) => 120.0.min(v)
            None => 120.0
          }
          let w = sz.width.ceil().max(min_w)
          let h = sz.height.ceil().max(30.0)
          (w, h)
        }
        None => (120.0, 30.0)
      }
    Progress =>
      if node.indeterminate {
        (24.0, 24.0)
      } else {
        let w = match avail_w {
          Some(v) => 140.0.min(v)
          None => 140.0
        }
        (w, 8.0)
      }
    Image => {
      let w = if node.image_intrinsic_w > 0.0 {
        node.image_intrinsic_w.ceil()
      } else {
        64.0
      }
      let h = if node.image_intrinsic_h > 0.0 {
        node.image_intrinsic_h.ceil()
      } else {
        64.0
      }
      (w, h)
    }
    RefreshControl =>
      if node.checked {
        (avail_w.unwrap_or(140.0), 36.0)
      } else {
        (0.0, 0.0)
      }
    _ => (0.0, 0.0)
  }
}

///|
fn UIKitSurface::set_frame(
  self : UIKitSurface,
  node_id : Int32,
  x : Double,
  y : Double,
  w : Double,
  h : Double,
) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  node.last_frame = @Taffy.Rect::new(x~, y~, w~, h~)
  apply_node_transform(node)
  if node.kind == RowButton {
    match node.button {
      Some(hit) =>
        hit.as_uiview().set_frame(@CoreFoundation.CGRect::new(0.0, 0.0, w, h))
      None => ()
    }
  } else if node.kind == Label || node.kind == Paragraph {
    layout_text_child(node, w, h)
  } else if node.kind == Switch {
    layout_switch_children(node, w, h)
  } else if node.kind == Progress {
    layout_progress_children(node, w, h)
  } else if node.kind == Popover && node.popover_shown {
    self.position_popover_overlay(node)
  }
}

///|
fn UIKitSurface::set_scroll_content_size(
  self : UIKitSurface,
  node_id : Int32,
  doc_w : Double,
  doc_h : Double,
) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  if node.kind != Scroll {
    return
  }
  node.content_view.set_frame(
    @CoreFoundation.CGRect::new(0.0, 0.0, doc_w, doc_h),
  )
  match node.scroll_view {
    Some(sv) => sv.set_content_size(@CoreFoundation.CGSize::new(doc_w, doc_h))
    None => ()
  }
}

///|
fn UIKitSurface::set_scroll_offset(
  self : UIKitSurface,
  node_id : Int32,
  x : Double,
  y : Double,
) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  if node.kind != Scroll {
    return
  }
  guard node.scroll_view is Some(sv) else { return }
  let cur = sv.content_offset()
  let scale = self.window.as_uiview().backing_scale_factor().max(1.0)
  if @UiNative.native_scroll_landed(cur.x, x, scale~) &&
    @UiNative.native_scroll_landed(cur.y, y, scale~) {
    return
  }
  node.applying.val = true
  sv.set_content_offset(@CoreFoundation.CGPoint::new(x, y))
  node.applying.val = false
}

///|
fn UIKitSurface::bring_to_front(
  self : UIKitSurface,
  parent_id : Int32,
  child_id : Int32,
) -> Unit {
  guard self.nodes.get(parent_id) is Some(parent) else { return }
  guard self.nodes.get(child_id) is Some(child) else { return }
  parent.content_view.bring_subview_to_front(child.view)
}

///|
fn UIKitSurface::set_popover_frame(
  self : UIKitSurface,
  node_id : Int32,
  pop_w : Double,
  pop_h : Double,
) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  if node.kind != Popover {
    return
  }
  let w = if pop_w > 0.0 { pop_w } else { 1.0 }
  let h = if pop_h > 0.0 { pop_h } else { 1.0 }
  node.popover_width = w
  node.popover_height = h
  node.content_view.set_frame(@CoreFoundation.CGRect::new(0.0, 0.0, w, h))
  if node.popover_shown {
    self.position_popover_overlay(node)
  }
}

///|
fn focusable_responder(node : UIKitNode) -> @UIKit.UIResponder {
  match node.field {
    Some(tf) if node.kind == TextField || node.kind == SearchField =>
      tf.as_uiresponder()
    _ =>
      match node.button {
        Some(btn) => btn.as_uiresponder()
        None =>
          match node.switch_ {
            Some(sw) => sw.as_uiresponder()
            None =>
              match node.segmented {
                Some(seg) => seg.as_uiresponder()
                None =>
                  match node.slider {
                    Some(sl) => sl.as_uiresponder()
                    None => node.view.as_uiresponder()
                  }
              }
          }
      }
  }
}

///|
fn UIKitSurface::set_window_title(self : UIKitSurface, title : String) -> Unit {
  self.window_title = title
}

///|
fn perform_uikit_haptic(arg : String) -> Unit {
  guard is_uikit_available() else { return }
  match arg {
    "selection" | "alignment" => {
      let gen = @UIKit.UISelectionFeedbackGenerator::new()
      gen.selection_changed()
    }
    "impact" => {
      let gen = @UIKit.UIImpactFeedbackGenerator::new_with_style(
        @UIKit.UIImpactFeedbackStyle::medium(),
      )
      gen.impact_occurred()
    }
    "level_change" => {
      let gen = @UIKit.UIImpactFeedbackGenerator::new_with_style(
        @UIKit.UIImpactFeedbackStyle::light(),
      )
      gen.impact_occurred()
    }
    _ => {
      let gen = @UIKit.UIImpactFeedbackGenerator::new_with_style(
        @UIKit.UIImpactFeedbackStyle::soft(),
      )
      gen.impact_occurred()
    }
  }
}

///|
fn UIKitSurface::run_host_effect(
  self : UIKitSurface,
  kind : String,
  target : Int32?,
  arg : String,
) -> String {
  match kind {
    "window_title" => {
      self.set_window_title(arg)
      "ok"
    }
    "copy_clipboard" => {
      self.last_clipboard = arg
      @UIKit.set_clipboard_text(arg)
      "ok"
    }
    "native_focus" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) => {
              let ok = focusable_responder(node).become_first_responder()
              if ok {
                self.focused_node = Some(id)
                "true"
              } else {
                "false"
              }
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
              let ok = focusable_responder(node).resign_first_responder()
              if self.focused_node == Some(id) {
                self.focused_node = None
              }
              if ok {
                "true"
              } else {
                "false"
              }
            }
            None => "false"
          }
        None => "false"
      }
    "set_selection" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) =>
              match node.field {
                Some(tf) => {
                  let parts : Array[StringView] = []
                  for p in arg.split(",") {
                    parts.push(p)
                  }
                  if parts.length() == 2 {
                    match
                      (
                        @UiNative.parse_double_wire(parts[0]),
                        @UiNative.parse_double_wire(parts[1]),
                      ) {
                      (Some(s), Some(e)) => {
                        let start = s.to_int().max(0)
                        let end = e.to_int().max(start)
                        ignore(tf.as_uiresponder().become_first_responder())
                        tf.set_selection_range(start, end - start)
                        "true"
                      }
                      _ => "false"
                    }
                  } else {
                    "false"
                  }
                }
                None => "false"
              }
            None => "false"
          }
        None => "false"
      }
    "clear_text" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) =>
              match node.field {
                Some(tf) => {
                  node.applying.val = true
                  node.last_text_value = ""
                  tf.set_text(Some(@Foundation.NSString::of("")))
                  node.applying.val = false
                  self.emit_event(id, Edit(""))
                  "true"
                }
                None => "false"
              }
            None => "false"
          }
        None => "false"
      }
    "dismiss_keyboard" => {
      ignore(self.window.as_uiview().end_editing(true))
      self.focused_node = None
      "true"
    }
    "open_url" =>
      if arg.is_empty() || !is_uikit_available() {
        "false"
      } else {
        match
          (
            @UIKit.UIApplication::shared_application(),
            @Foundation.NSURL::url_with_string(arg),
          ) {
          (Some(app), Some(url)) => {
            app.open_url_options(url, @Foundation.NSDictionary::new(), fn(_) {
              ()
            })
            "true"
          }
          _ => "false"
        }
      }
    "native_share" => {
      self.last_shared = arg
      match self.share_handler {
        Some(cb) => if cb(arg) { "true" } else { "false" }
        None => "true"
      }
    }
    "native_vibrate" => {
      self.vibrate_count += 1
      perform_uikit_haptic(arg)
      "true"
    }
    "status_bar_style" => {
      match @UiNative.StatusBarStyle::from_token(arg) {
        Some(s) => {
          self.status_bar_style = s
          match self.device_hub {
            Some(h) => h.set_status_bar_style(s)
            None => ()
          }
        }
        None => ()
      }
      "true"
    }
    "accessibility_announce" => {
      if is_uikit_available() &&
        @UIKit.ui_accessibility_post_notification_available() {
        // UIAccessibilityAnnouncementNotification = 1008
        @UIKit.ui_accessibility_post_notification(
          1008U,
          Some(@Foundation.NSString::of(arg).as_object()),
        ) catch {
          _ => ()
        }
      }
      "true"
    }
    "back_exit" => "true"
    _ => ""
  }
}

///|
fn UIKitSurface::schedule_frame(
  self : UIKitSurface,
  frame_cb : () -> Unit,
) -> Unit {
  if self.closed {
    return
  }
  match self.frame_timer {
    Some(old) => old.invalidate()
    None => ()
  }
  let timer = @Foundation.NSTimer::scheduled_timer_with_time_interval_repeats(
    0.0166667,
    false,
    block=fn(_t) {
      self.frame_timer = None
      if !self.closed {
        frame_cb()
      }
    },
  )
  self.frame_timer = Some(timer)
  @Foundation.NSRunLoop::main_run_loop().add_timer(
    timer,
    for_mode="kCFRunLoopCommonModes",
  )
}

///|
fn UIKitSurface::schedule_flush(
  self : UIKitSurface,
  flush_cb : () -> Unit,
) -> Unit {
  if self.closed {
    return
  }
  match self.flush_timer {
    Some(old) => old.invalidate()
    None => ()
  }
  let timer = @Foundation.NSTimer::scheduled_timer_with_time_interval_repeats(
    0.0,
    false,
    block=fn(_t) {
      self.flush_timer = None
      if !self.closed {
        flush_cb()
      }
    },
  )
  self.flush_timer = Some(timer)
  @Foundation.NSRunLoop::main_run_loop().add_timer(
    timer,
    for_mode="kCFRunLoopCommonModes",
  )
}

///|
fn UIKitSurface::commit(self : UIKitSurface) -> Unit {
  if self.closed {
    return
  }
  for _, node in self.nodes {
    if node.kind == Popover && node.want_open {
      self.open_popover_overlay(node)
    }
  }
}

fn UIKitSurface::ensure_hover_gesture(
  self : UIKitSurface,
  node : UIKitNode,
) -> Unit {
  if !is_uikit_available() {
    return
  }
  let want = node.hover_enabled ||
    (node.tracked_states & @UiNativeReconciler.TRACKED_STATE_HOVERED) != 0U
  if !want {
    match node.hover_recognizer_sub {
      Some(sub) => {
        sub.cancel()
        node.hover_recognizer_sub = None
      }
      None => ()
    }
    match node.hover_recognizer_gr {
      Some(gr) => {
        node.view.remove_gesture_recognizer(gr.as_uigesturerecognizer())
        node.hover_recognizer_gr = None
      }
      None => ()
    }
    node.is_hovered = false
    return
  }
  if node.hover_recognizer_gr is Some(_) {
    return
  }
  let node_id = node.id
  let hover = @UIKit.UIHoverGestureRecognizer::new()
  let sub = hover
    .as_uigesturerecognizer()
    .on_action(fn(gr) {
      let st = gr.state()
      if st == @UIKit.UIGestureRecognizerState::began() ||
        st == @UIKit.UIGestureRecognizerState::changed() {
        if !node.is_hovered {
          node.is_hovered = true
          self.emit_event(node_id, Hover(true))
        }
      } else if st == @UIKit.UIGestureRecognizerState::ended() ||
        st == @UIKit.UIGestureRecognizerState::cancelled() ||
        st == @UIKit.UIGestureRecognizerState::failed() {
        if node.is_hovered {
          node.is_hovered = false
          self.emit_event(node_id, Hover(false))
        }
      }
    })
  node.view.add_gesture_recognizer(hover.as_uigesturerecognizer())
  node.hover_recognizer_gr = Some(hover)
  node.hover_recognizer_sub = Some(sub)
}

///|
fn UIKitSurface::set_tracked_states(
  self : UIKitSurface,
  node_id : Int32,
  mask : UInt32,
) -> Unit {
  match self.nodes.get(node_id) {
    Some(node) =>
      if node.tracked_states != mask {
        node.tracked_states = mask
        self.ensure_hover_gesture(node)
      }
    None => ()
  }
}

///|
/// Build the `HostOps[Int32]` capability table connecting `UiNativeReconciler` to `self`.
pub fn UIKitSurface::host_ops(
  self : UIKitSurface,
) -> @UiNativeReconciler.HostOps[Int32] {
  @UiNativeReconciler.HostOps::make(
    root_node=fn() { 0 },
    create_node=fn(kind) { self.create_node(kind) },
    insert_before=fn(parent, child, before) {
      self.insert_before(parent, child, before)
    },
    detach_node=fn(id) { self.detach_node(id) },
    destroy_node=fn(id) { self.destroy_node(id) },
    set_prop=fn(id, prop) { self.set_prop(id, prop) },
    set_listener=fn(id, listener) { self.set_listener(id, listener) },
    run_host_effect=fn(kind, target, arg) {
      self.run_host_effect(kind, target, arg)
    },
    set_window_title=fn(title) { self.set_window_title(title) },
    schedule_flush=fn(cb) { self.schedule_flush(cb) },
    schedule_frame=fn(cb) { self.schedule_frame(cb) },
    commit=fn() { self.commit() },
    engine_layout=true,
    viewport_size=fn() { self.viewport_size() },
    titlebar_safe_insets=fn() { self.titlebar_safe_insets() },
    measure_leaf=fn(id, avail_w, avail_h) {
      self.measure_leaf(id, avail_w, avail_h)
    },
    set_frame=fn(id, x, y, w, h) { self.set_frame(id, x, y, w, h) },
    set_scroll_content_size=fn(id, doc_w, doc_h) {
      self.set_scroll_content_size(id, doc_w, doc_h)
    },
    set_scroll_offset=fn(id, x, y) { self.set_scroll_offset(id, x, y) },
    bring_to_front=fn(parent_id, child_id) {
      self.bring_to_front(parent_id, child_id)
    },
    set_popover_frame=fn(id, pop_w, pop_h) {
      self.set_popover_frame(id, pop_w, pop_h)
    },
    apply_visuals=fn(id, vis, patch) { self.apply_visuals(id, vis, patch) },
    set_tracked_states=fn(id, mask) { self.set_tracked_states(id, mask) },
    custom_views=self.custom_views,
  )
}

///|
/// Look up the live host node id registered under `testid`.
pub fn UIKitSurface::node_by_testid(
  self : UIKitSurface,
  testid : String,
) -> Int32? {
  self.by_testid.get(testid)
}

///|
/// Return the underlying `UIView` for `node_id`, if it exists.
pub fn UIKitSurface::view_of(
  self : UIKitSurface,
  node_id : Int32,
) -> @UIKit.UIView? {
  match self.nodes.get(node_id) {
    Some(n) => Some(n.view)
    None => None
  }
}

///|
/// Return the live native frame (`@Taffy.Rect`) of the widget identified by `testid`.
pub fn UIKitSurface::frame_by_testid(
  self : UIKitSurface,
  testid : String,
) -> @Taffy.Rect? {
  match self.by_testid.get(testid) {
    Some(id) =>
      match self.nodes.get(id) {
        Some(node) => {
          let (x, y, w, h) = node.view.frame_rect()
          Some(@Taffy.Rect::new(x~, y~, w~, h~))
        }
        None => None
      }
    None => None
  }
}

///|
/// Return the live native text/title string of the widget identified by `testid`.
pub fn UIKitSurface::text_by_testid(
  self : UIKitSurface,
  testid : String,
) -> String? {
  match self.by_testid.get(testid) {
    Some(id) =>
      match self.nodes.get(id) {
        Some(node) =>
          match node.label {
            Some(lbl) => Some(lbl.text().unwrap_or(""))
            None =>
              match node.field {
                Some(tf) => Some(tf.text().unwrap_or(""))
                None =>
                  match node.button {
                    Some(btn) =>
                      Some(
                        btn
                        .title_for_state(@UIKit.UIControlState::normal())
                        .unwrap_or(node.button_title),
                      )
                    None => None
                  }
              }
          }
        None => None
      }
    None => None
  }
}

///|
/// Programmatically tap the button/row/checkbox/popover trigger identified by `testid`.
pub fn UIKitSurface::tap_testid(self : UIKitSurface, testid : String) -> Bool {
  guard self.by_testid.get(testid) is Some(id) else { return false }
  guard self.nodes.get(id) is Some(node) else { return false }
  if node.disabled {
    return false
  }
  match node.button {
    Some(btn) => {
      if !btn.as_uicontrol().is_enabled() {
        return false
      }
      if node.kind == MenuButton {
        return false
      }
      btn
      .as_uicontrol()
      .send_actions_for_control_events(
        @UIKit.UIControlEvents::touch_up_inside(),
      )
      true
    }
    None => false
  }
}

///|
/// Alias for `tap_testid` for cross-backend E2E parity with `AppKitSurface`.
pub fn UIKitSurface::click_testid(self : UIKitSurface, testid : String) -> Bool {
  self.tap_testid(testid)
}

///|
/// Programmatically edit a `TextField` or `SearchField` identified by `testid`.
pub fn UIKitSurface::edit_testid(
  self : UIKitSurface,
  testid : String,
  value : String,
) -> Bool {
  guard self.by_testid.get(testid) is Some(id) else { return false }
  guard self.nodes.get(id) is Some(node) else { return false }
  if node.kind != TextField && node.kind != SearchField {
    return false
  }
  guard node.field is Some(tf) else { return false }
  if node.disabled || !tf.as_uicontrol().is_enabled() {
    return false
  }
  node.applying.val = true
  node.last_text_value = value
  tf.set_text(Some(@Foundation.NSString::of(value)))
  node.applying.val = false
  self.emit_event(id, Edit(value))
  true
}

///|
/// Programmatically toggle a `Checkbox` or `Switch` identified by `testid` to `checked`.
pub fn UIKitSurface::toggle_testid(
  self : UIKitSurface,
  testid : String,
  checked : Bool,
) -> Bool {
  guard self.by_testid.get(testid) is Some(id) else { return false }
  guard self.nodes.get(id) is Some(node) else { return false }
  if node.disabled {
    return false
  }
  if node.kind == Checkbox {
    guard node.button is Some(btn) else { return false }
    node.applying.val = true
    node.checked = checked
    configure_checkbox_visual(node, btn)
    node.applying.val = false
    self.emit_event(id, ChangeBool(checked))
    true
  } else if node.kind == Switch {
    guard node.switch_ is Some(sw) else { return false }
    node.applying.val = true
    node.checked = checked
    sw.set_on(checked)
    node.applying.val = false
    self.emit_event(id, ChangeBool(checked))
    true
  } else {
    false
  }
}

///|
/// Programmatically select `item_id` on a `Segmented` or `MenuButton` identified by `testid`.
pub fn UIKitSurface::select_testid(
  self : UIKitSurface,
  testid : String,
  item_id : String,
) -> Bool {
  guard self.by_testid.get(testid) is Some(id) else { return false }
  guard self.nodes.get(id) is Some(node) else { return false }
  if node.disabled {
    return false
  }
  if node.kind == Segmented {
    guard node.segmented is Some(seg) else { return false }
    let mut found = -1L
    for i in 0..<node.items.length() {
      if node.items[i].0 == item_id {
        found = i.to_int64()
        break
      }
    }
    if found < 0L {
      return false
    }
    node.applying.val = true
    seg.set_selected_segment_index(found)
    node.selected_id = item_id
    node.applying.val = false
    self.emit_event(id, ChangeStr(item_id))
    true
  } else if node.kind == MenuButton {
    let mut exists = false
    for pair in node.items {
      if pair.0 == item_id {
        exists = true
        break
      }
    }
    if !exists {
      return false
    }
    self.emit_event(id, ChangeStr(item_id))
    true
  } else {
    false
  }
}

///|
/// Programmatically dismiss an open `Popover` identified by `testid`.
pub fn UIKitSurface::dismiss_testid(
  self : UIKitSurface,
  testid : String,
) -> Bool {
  guard self.by_testid.get(testid) is Some(id) else { return false }
  guard self.nodes.get(id) is Some(node) else { return false }
  if node.kind != Popover {
    return false
  }
  node.want_open = false
  if node.popover_shown {
    node.applying.val = true
    self.close_popover_overlay(node)
    node.applying.val = false
  }
  self.emit_event(id, Dismiss)
  true
}

///|
/// Programmatically move a `Slider` identified by `testid` to `value`.
pub fn UIKitSurface::set_num_testid(
  self : UIKitSurface,
  testid : String,
  value : Double,
) -> Bool {
  guard self.by_testid.get(testid) is Some(id) else { return false }
  guard self.nodes.get(id) is Some(node) else { return false }
  guard node.slider is Some(sl) else { return false }
  if node.disabled {
    return false
  }
  let val = snap_slider_value(
    value,
    node.slider_min,
    node.slider_max,
    node.slider_step,
  )
  node.applying.val = true
  sl.set_value(val)
  node.num_value = val
  node.applying.val = false
  self.emit_event(id, ChangeNum(val))
  true
}

///|
/// Programmatically scroll a `Scroll` view identified by `testid` to `(x, y)`
/// and emit its `NativeEvent::Scroll`.
pub fn UIKitSurface::scroll_testid(
  self : UIKitSurface,
  testid : String,
  x : Double,
  y : Double,
) -> Bool {
  guard self.by_testid.get(testid) is Some(id) else { return false }
  guard self.nodes.get(id) is Some(node) else { return false }
  if node.kind != Scroll {
    return false
  }
  guard node.scroll_view is Some(sv) else { return false }
  node.applying.val = true
  sv.set_content_offset(@CoreFoundation.CGPoint::new(x, y))
  node.applying.val = false
  let off = sv.content_offset()
  self.emit_event(id, Scroll(off.x, off.y))
  true
}

///|
/// Programmatically deliver a `KeyDown(key)` event to the widget identified by `testid`.
pub fn UIKitSurface::press_key_testid(
  self : UIKitSurface,
  testid : String,
  key : String,
) -> Bool {
  guard self.by_testid.get(testid) is Some(id) else { return false }
  guard self.nodes.get(id) is Some(_) else { return false }
  self.emit_event(id, KeyDown(key))
  true
}

///|
/// Export a deterministic JSON snapshot of the live UIKit widget tree and host state.
pub fn UIKitSurface::snapshot_json(self : UIKitSurface) -> @json.Json {
  fn node_json(id : Int32) -> @json.Json {
    match self.nodes.get(id) {
      Some(n) => {
        let native_obj : Map[String, @json.Json] = Map([])
        let (fx, fy, fw, fh) = n.view.frame_rect()
        native_obj["frame"] = @json.Json::array([
          @json.Json::number(fx),
          @json.Json::number(fy),
          @json.Json::number(fw),
          @json.Json::number(fh),
        ])
        match n.label {
          Some(lbl) =>
            native_obj["text"] = @json.Json::string(lbl.text().unwrap_or(""))
          None => ()
        }
        match n.field {
          Some(tf) =>
            native_obj["text"] = @json.Json::string(tf.text().unwrap_or(""))
          None => ()
        }
        match n.button {
          Some(btn) => {
            native_obj["title"] = @json.Json::string(
              btn
              .title_for_state(@UIKit.UIControlState::normal())
              .unwrap_or(n.button_title),
            )
            if n.kind == Checkbox {
              native_obj["checked"] = @json.Json::boolean(n.checked)
            }
          }
          None => ()
        }
        match n.switch_ {
          Some(sw) => native_obj["checked"] = @json.Json::boolean(sw.is_on())
          None => ()
        }
        match n.segmented {
          Some(seg) => {
            let idx = seg.selected_segment_index().to_int()
            native_obj["selected_index"] = @json.Json::number(idx.to_double())
            if idx >= 0 && idx < n.items.length() {
              native_obj["selected_id"] = @json.Json::string(n.items[idx].0)
            }
          }
          None => ()
        }
        match n.slider {
          Some(sl) =>
            native_obj["double_value"] = @json.Json::number(sl.value())
          None => ()
        }
        if n.kind == Popover {
          native_obj["popover_shown"] = @json.Json::boolean(n.popover_shown)
        }
        let kids : Array[@json.Json] = Array(capacity=n.children.length())
        for cid in n.children {
          kids.push(node_json(cid))
        }
        let obj : Map[String, @json.Json] = Map([])
        obj["id"] = @json.Json::number(n.id.to_double())
        obj["kind"] = @json.Json::string(n.kind.tag())
        if !n.testid.is_empty() {
          obj["testid"] = @json.Json::string(n.testid)
        }
        obj["native"] = @json.Json::object(native_obj)
        obj["children"] = @json.Json::array(kids)
        @json.Json::object(obj)
      }
      None => @json.Json::null()
    }
  }
  let root_obj : Map[String, @json.Json] = Map([])
  root_obj["window_title"] = @json.Json::string(self.window_title)
  root_obj["clipboard_text"] = @json.Json::string(self.last_clipboard)
  root_obj["node_count"] = @json.Json::number(self.nodes.length().to_double())
  root_obj["tree"] = node_json(0)
  @json.Json::object(root_obj)
}

///|
/// Render the live `UIWindow` hierarchy into a Retina PNG at `path` via
/// `UIGraphicsImageRenderer` (`drawViewHierarchyInRect:afterScreenUpdates:`
/// with automatic `CALayer::renderInContext:` fallback for headless Simulator runs).
pub fn UIKitSurface::capture_window_png(
  self : UIKitSurface,
  path : String,
) -> Bool {
  if !is_uikit_available() {
    return false
  }
  let win_view = self.window.as_uiview()
  win_view.set_needs_layout()
  win_view.layout_if_needed()
  self.root_view.set_needs_layout()
  self.root_view.layout_if_needed()
  let bounds = self.root_view.bounds()
  if bounds.size.width <= 0.0 || bounds.size.height <= 0.0 {
    return false
  }
  let fmt = @UIKit.UIGraphicsImageRendererFormat::default_format()
  let screen_scale = @UIKit.UIScreen::main_screen().scale()
  let scale = if screen_scale > 0.0 { screen_scale } else { 2.0 }
  fmt.set_scale(scale)
  fmt.set_opaque(true)
  let renderer = @UIKit.UIGraphicsImageRenderer::new_with_bounds_format(
    bounds, fmt,
  )
  let png_data = renderer.png_data_with_actions(fn(ctx) {
    let ok = self.root_view.draw_view_hierarchy_in_rect(
      bounds,
      after_screen_updates=true,
    )
    if !ok {
      let cg = ctx.as_uigraphicsrenderercontext().cg_context()
      self.root_view.layer().render_in_context(cg)
    }
  })
  png_data.write_to_file(path, atomically=true)
}

///|
/// Tear down all live UIKit widgets, cancel subscriptions, and invalidate pending timers.
pub fn UIKitSurface::close(self : UIKitSurface) -> Unit {
  if self.closed {
    return
  }
  self.closed = true
  match self.flush_timer {
    Some(t) => {
      t.invalidate()
      self.flush_timer = None
    }
    None => ()
  }
  match self.frame_timer {
    Some(t) => {
      t.invalidate()
      self.frame_timer = None
    }
    None => ()
  }
  for sub in self.window_subs {
    sub.cancel()
  }
  self.window_subs.clear()
  let ids : Array[Int32] = []
  for id, _ in self.nodes {
    if id != 0 {
      ids.push(id)
    }
  }
  for id in ids {
    self.destroy_node(id)
  }
  self.root_view.remove_from_superview()
}

///|
/// Mount a requirement-free `@Ui.UiComp` directly onto a `UIWindow`, returning
/// the live `(UIKitSurface, MountedNativeRoot)` pair.
pub fn[Props, Model, Msg] mount_window(
  window : @UIKit.UIWindow,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  initial_url~ : String = "/",
  hydrated_state? : @json.Json,
  graph? : @Ui.Graph,
  device_hub? : @UiNative.DeviceHub,
) -> (UIKitSurface, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  let surface = UIKitSurface::new(window)
  match device_hub {
    Some(hub) => surface.attach_device_hub(hub)
    None => ()
  }
  let root = @UiNativeReconciler.mount_root(
    surface.host_ops(),
    comp,
    props,
    initial_url~,
    hydrated_state?,
    graph?,
  )
  (surface, root)
}

/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostAppKit`.

///|
pub using @HostAppKit {
  type AppKitGpuSurfaceEvent,
  type WindowChromeOptions,
  type WindowLevel,
  type WindowTitlebarStyle,
  configure_window_chrome,
  make_vibrant_window,
  set_app_appearance,
  set_text_font_smoothing,
  setup_standard_menus,
}

///|
/// Retained AppKit NSView host surface delegating to `@HostAppKit.AppKitSurface`.
pub struct AppKitSurface {
  priv raw : @HostAppKit.AppKitSurface
}

///|
pub fn AppKitSurface::new(window : @AppKit.NSWindow) -> AppKitSurface {
  // `@HostAppKit.AppKitSurface::new` registers the system extended views.
  let raw = @HostAppKit.AppKitSurface::new(window)
  register_switch_system_on_surface(raw)
  { raw, }
}

///|
pub fn AppKitSurface::new_headless(
  width~ : Double = 800.0,
  height~ : Double = 600.0,
) -> AppKitSurface {
  // `@HostAppKit.AppKitSurface::new_headless` registers the system extended views.
  let raw = @HostAppKit.AppKitSurface::new_headless(width~, height~)
  register_switch_system_on_surface(raw)
  { raw, }
}

///|
pub fn AppKitSurface::register_canvas_view(
  self : AppKitSurface,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  @HostAppKit.register_canvas_view(self.raw, session)
}

///|
pub fn AppKitSurface::register_gpu_view(
  self : AppKitSurface,
  session : @UiHost.UiHostSession[Int32],
  on_surface_ready? : (@HostAppKit.AppKitGpuSurfaceEvent) -> Unit,
  on_surface_resize? : (@HostAppKit.AppKitGpuSurfaceEvent) -> Unit,
  on_surface_destroy? : (Int32, Int32) -> Unit,
) -> @HostAppKit.AppKitGpuRegistry {
  @HostAppKit.register_gpu_view(
    self.raw,
    session,
    on_surface_ready?,
    on_surface_resize?,
    on_surface_destroy?,
  )
}

///|
pub fn AppKitSurface::register_webview_view(
  self : AppKitSurface,
  session : @UiHost.UiHostSession[Int32],
) -> @HostAppKit.AppKitWebViewRegistry {
  @HostAppKit.register_webview_view(self.raw, session)
}

///|
pub fn AppKitSurface::register_video_view(
  self : AppKitSurface,
  session : @UiHost.UiHostSession[Int32],
) -> @HostAppKit.AppKitVideoRegistry {
  @HostAppKit.register_video_view(self.raw, session)
}

///|
pub fn AppKitSurface::register_default_plugins(
  self : AppKitSurface,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  @HostAppKit.register_default_plugins(self.raw, session)
  self.register_system_extended_views(session)
  self.register_switch_system(session)
}

///|
/// Register the 6 extended `UiNativeSystem` OS controls (`text_area`, `radio`,
/// `stepper`, `date_picker`, `color_well`, `glass_view`) on `session`.
/// The views live in `@HostAppKit.register_system_views` (since ui-host
/// 0.1.19) and are already on every surface; this copies the surface's specs
/// onto a session built with other host ops, so live view states are kept.
pub fn AppKitSurface::register_system_extended_views(
  self : AppKitSurface,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  @HostAppKit.register_system_views(self.raw)
  let specs = self.raw.host_ops().custom_views
  for
    name in [
      "text_area", "radio", "stepper", "date_picker", "color_well", "glass_view",
    ] {
    match specs.get(name) {
      Some(spec) => session.define_view(name, spec)
      None => ()
    }
  }
}

///|
pub fn AppKitSurface::raw(self : AppKitSurface) -> @HostAppKit.AppKitSurface {
  self.raw
}

///|
pub fn AppKitSurface::window(self : AppKitSurface) -> @AppKit.NSWindow {
  self.raw.window()
}

///|
pub fn AppKitSurface::root_nsview(self : AppKitSurface) -> @AppKit.NSView {
  self.raw.root_nsview()
}

///|
pub fn AppKitSurface::view_of(
  self : AppKitSurface,
  id : Int32,
) -> @AppKit.NSView? {
  self.raw.view_of(id)
}

///|
pub fn AppKitSurface::surface_view_of(
  self : AppKitSurface,
  id : Int32,
) -> @AppKit.NSView? {
  self.raw.surface_view_of(id)
}

///|
pub fn AppKitSurface::register_view(
  self : AppKitSurface,
  view : @AppKit.NSView,
) -> Int32 {
  self.raw.register_view(view)
}

///|
pub fn AppKitSurface::create_custom_view(
  self : AppKitSurface,
  name? : String,
) -> (Int32, @AppKit.NSView) {
  self.raw.create_custom_view(name?)
}

///|
pub fn AppKitSurface::define_view(
  self : AppKitSurface,
  name : String,
  spec : @UiNativeReconciler.CustomViewSpec[Int32],
) -> Unit {
  self.raw.define_view(name, @UiNativeReconciler.to_host_custom_view(spec))
}

///|
pub fn AppKitSurface::dispatch_event(
  self : AppKitSurface,
  id : Int32,
  ev : @UiNativeReconciler.NativeEvent,
) -> Unit {
  self.raw.dispatch_event(id, ev)
}

///|
pub fn AppKitSurface::set_motion_ops(
  self : AppKitSurface,
  motion : @UiNativeReconciler.MotionOps[Int32]?,
) -> Unit {
  self.raw.set_motion_ops(motion)
}

///|
pub fn AppKitSurface::attach_device_hub(
  self : AppKitSurface,
  hub : @UiNative.DeviceHub,
) -> Unit {
  self.raw.attach_device_hub(hub.raw())
}

///|
pub fn AppKitSurface::host_ops(
  self : AppKitSurface,
) -> @UiNativeReconciler.HostOps[Int32] {
  @UiNativeReconciler.from_host_ops(self.raw.host_ops())
}

///|
pub fn AppKitSurface::node_by_testid(
  self : AppKitSurface,
  testid : String,
) -> Int32? {
  self.raw.node_by_testid(testid)
}

///|
pub fn AppKitSurface::text_by_testid(
  self : AppKitSurface,
  testid : String,
) -> String? {
  self.raw.text_by_testid(testid)
}

///|
pub fn AppKitSurface::frame_by_testid(
  self : AppKitSurface,
  testid : String,
) -> @Taffy.Rect? {
  self.raw.frame_by_testid(testid)
}

///|
pub fn AppKitSurface::click_testid(
  self : AppKitSurface,
  testid : String,
) -> Bool {
  self.raw.click_testid(testid)
}

///|
pub fn AppKitSurface::click_through_window_testid(
  self : AppKitSurface,
  testid : String,
) -> Bool {
  self.raw.click_through_window_testid(testid)
}

///|
pub fn AppKitSurface::dismiss_testid(
  self : AppKitSurface,
  testid : String,
) -> Bool {
  self.raw.dismiss_testid(testid)
}

///|
pub fn AppKitSurface::edit_testid(
  self : AppKitSurface,
  testid : String,
  value : String,
) -> Bool {
  self.raw.edit_testid(testid, value)
}

///|
pub fn AppKitSurface::press_key_testid(
  self : AppKitSurface,
  testid : String,
  key : String,
) -> Bool {
  self.raw.press_key_testid(testid, key)
}

///|
pub fn AppKitSurface::toggle_testid(
  self : AppKitSurface,
  testid : String,
  checked : Bool,
) -> Bool {
  self.raw.toggle_testid(testid, checked)
}

///|
pub fn AppKitSurface::select_testid(
  self : AppKitSurface,
  testid : String,
  id : String,
) -> Bool {
  self.raw.select_testid(testid, id)
}

///|
pub fn AppKitSurface::set_num_testid(
  self : AppKitSurface,
  testid : String,
  value : Double,
) -> Bool {
  self.raw.set_num_testid(testid, value)
}

///|
pub fn AppKitSurface::scroll_testid(
  self : AppKitSurface,
  testid : String,
  x : Double,
  y : Double,
) -> Bool {
  self.raw.scroll_testid(testid, x, y)
}

///|
pub fn AppKitSurface::snapshot_json(self : AppKitSurface) -> @json.Json {
  self.raw.snapshot_json()
}

///|
pub fn AppKitSurface::capture_window_png(
  self : AppKitSurface,
  path : String,
) -> Bool {
  self.raw.capture_window_png(path)
}

///|
pub fn AppKitSurface::capture_window_composited_png(
  self : AppKitSurface,
  path : String,
) -> Bool {
  self.raw.capture_window_composited_png(path)
}

///|
pub fn AppKitSurface::set_appearance(
  self : AppKitSurface,
  dark : Bool?,
) -> Unit {
  self.raw.set_appearance(dark)
}

///|
pub fn AppKitSurface::is_dark_mode(self : AppKitSurface) -> Bool {
  self.raw.is_dark_mode()
}

///|
pub fn AppKitSurface::is_occluded(self : AppKitSurface) -> Bool {
  self.raw.is_occluded()
}

///|
pub fn AppKitSurface::is_window_drag(self : AppKitSurface, id : Int32) -> Bool {
  self.raw.is_window_drag(id)
}

///|
pub fn AppKitSurface::last_announcement(self : AppKitSurface) -> String {
  self.raw.last_announcement()
}

///|
pub fn AppKitSurface::last_shared(self : AppKitSurface) -> String {
  self.raw.last_shared()
}

///|
pub fn AppKitSurface::set_share_handler(
  self : AppKitSurface,
  handler : ((String) -> Bool)?,
) -> Unit {
  self.raw.set_share_handler(handler)
}

///|
pub fn AppKitSurface::trim_caches(self : AppKitSurface) -> Unit {
  self.raw.trim_caches()
}

///|
pub fn AppKitSurface::vibrate_count(self : AppKitSurface) -> Int32 {
  self.raw.vibrate_count()
}

///|
pub fn AppKitSurface::close(self : AppKitSurface) -> Unit {
  self.raw.close()
}

///|
/// Mount `comp` onto an `NSWindow`, wire macOS appearance, reduce-motion, resize,
/// active-key, fullscreen, and occlusion observers, and return `(surface, root)`.
pub fn[Props, Model, Msg] mount_window(
  window : @AppKit.NSWindow,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  initial_url~ : String = "/",
  hydrated_state? : @json.Json,
  graph? : @Reactive.Graph,
  device_hub? : @UiNative.DeviceHub,
  setup? : (AppKitSurface) -> Unit,
  setup_session? : (AppKitSurface, @UiHost.UiHostSession[Int32]) -> Unit,
) -> (AppKitSurface, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  let surface = AppKitSurface::new(window)
  match device_hub {
    Some(hub) => surface.attach_device_hub(hub)
    None => ()
  }
  match setup {
    Some(f) => f(surface)
    None => ()
  }
  let root = @UiNativeReconciler.mount_root_host(
    surface.raw.host_ops(),
    comp,
    props,
    initial_url~,
    hydrated_state?,
    graph?,
    device?=device_hub,
    setup_session?=setup_session.map(fn(cb) { fn(sess) { cb(surface, sess) } }),
  )
  root.set_dark_mode(surface.is_dark_mode())
  root.set_reduce_motion(@AppKit.is_reduce_motion_enabled())
  root.set_safe_area(@UiNative.Insets::zero())
  @HostAppKit.bind_window_lifecycle(
    surface.raw,
    on_relayout=fn() { root.relayout() },
    on_dark_mode=fn(d) { root.set_dark_mode(d) },
    on_reduce_motion=fn(rm) { root.set_reduce_motion(rm) },
    on_window_active=fn(a) { root.set_window_active(a) },
  )
  (surface, root)
}

/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostUIKit`.

///|
pub using @HostUIKit {
  type UIKitGpuSurfaceEvent,
  font_weight_raw,
  insets_from_ui_edge_insets,
  is_uikit_available,
  make_uikit_window,
  resolve_color_rgba,
  resolve_surface_rgba,
  snap_slider_value,
}

///|
pub struct UIKitSurface {
  priv raw : @HostUIKit.UIKitSurface
}

///|
pub fn UIKitSurface::new(window : @UIKit.UIWindow) -> UIKitSurface {
  { raw: @HostUIKit.UIKitSurface::new(window), }
}

///|
pub fn UIKitSurface::raw(self : UIKitSurface) -> @HostUIKit.UIKitSurface {
  self.raw
}

///|
pub fn UIKitSurface::window(self : UIKitSurface) -> @UIKit.UIWindow {
  self.raw.window()
}

///|
pub fn UIKitSurface::view_of(self : UIKitSurface, id : Int32) -> @UIKit.UIView? {
  self.raw.view_of(id)
}

///|
pub fn UIKitSurface::surface_view_of(
  self : UIKitSurface,
  id : Int32,
) -> @UIKit.UIView? {
  self.raw.surface_view_of(id)
}

///|
pub fn UIKitSurface::register_view(
  self : UIKitSurface,
  view : @UIKit.UIView,
) -> Int32 {
  self.raw.register_view(view)
}

///|
pub fn UIKitSurface::create_custom_view(
  self : UIKitSurface,
  name~ : String = "external",
) -> (Int32, @UIKit.UIView) {
  self.raw.create_custom_view(name~)
}

///|
pub fn UIKitSurface::register_canvas_view(
  self : UIKitSurface,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  @HostUIKit.register_canvas_view(self.raw, session)
}

///|
pub fn UIKitSurface::register_gpu_view(
  self : UIKitSurface,
  session : @UiHost.UiHostSession[Int32],
  on_surface_ready? : (@HostUIKit.UIKitGpuSurfaceEvent) -> Unit,
  on_surface_resize? : (@HostUIKit.UIKitGpuSurfaceEvent) -> Unit,
  on_surface_destroy? : (Int32, Int32) -> Unit,
) -> @HostUIKit.UIKitGpuRegistry {
  @HostUIKit.register_gpu_view(
    self.raw,
    session,
    on_surface_ready?=on_surface_ready,
    on_surface_resize?=on_surface_resize,
    on_surface_destroy?=on_surface_destroy,
  )
}

///|
pub fn UIKitSurface::register_webview_view(
  self : UIKitSurface,
  session : @UiHost.UiHostSession[Int32],
) -> @HostUIKit.UIKitWebViewRegistry {
  @HostUIKit.register_webview_view(self.raw, session)
}

///|
pub fn UIKitSurface::register_video_view(
  self : UIKitSurface,
  session : @UiHost.UiHostSession[Int32],
) -> @HostUIKit.UIKitVideoRegistry {
  @HostUIKit.register_video_view(self.raw, session)
}

///|
pub fn UIKitSurface::register_default_plugins(
  self : UIKitSurface,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  @HostUIKit.register_default_plugins(self.raw, session)
}

///|
pub fn UIKitSurface::define_view(
  self : UIKitSurface,
  name : String,
  spec : @UiNativeReconciler.CustomViewSpec[Int32],
) -> Unit {
  self.raw.define_view(name, @UiNativeReconciler.to_host_custom_view(spec))
}

///|
pub fn UIKitSurface::set_motion_ops(
  self : UIKitSurface,
  motion : @UiNativeReconciler.MotionOps[Int32]?,
) -> Unit {
  self.raw.set_motion_ops(motion)
}

///|
pub fn UIKitSurface::attach_device_hub(
  self : UIKitSurface,
  hub : @UiNative.DeviceHub,
) -> Unit {
  self.raw.attach_device_hub(hub.raw())
}

///|
pub fn UIKitSurface::host_ops(
  self : UIKitSurface,
) -> @UiNativeReconciler.HostOps[Int32] {
  @UiNativeReconciler.from_host_ops(self.raw.host_ops())
}

///|
pub fn UIKitSurface::node_by_testid(
  self : UIKitSurface,
  testid : String,
) -> Int32? {
  self.raw.node_by_testid(testid)
}

///|
pub fn UIKitSurface::text_by_testid(
  self : UIKitSurface,
  testid : String,
) -> String? {
  self.raw.text_by_testid(testid)
}

///|
pub fn UIKitSurface::frame_by_testid(
  self : UIKitSurface,
  testid : String,
) -> @Taffy.Rect? {
  self.raw.frame_by_testid(testid)
}

///|
pub fn UIKitSurface::tap_testid(self : UIKitSurface, testid : String) -> Bool {
  self.raw.tap_testid(testid)
}

///|
pub fn UIKitSurface::click_testid(self : UIKitSurface, testid : String) -> Bool {
  self.raw.click_testid(testid)
}

///|
pub fn UIKitSurface::dismiss_testid(
  self : UIKitSurface,
  testid : String,
) -> Bool {
  self.raw.dismiss_testid(testid)
}

///|
pub fn UIKitSurface::edit_testid(
  self : UIKitSurface,
  testid : String,
  value : String,
) -> Bool {
  self.raw.edit_testid(testid, value)
}

///|
pub fn UIKitSurface::press_key_testid(
  self : UIKitSurface,
  testid : String,
  key : String,
) -> Bool {
  self.raw.press_key_testid(testid, key)
}

///|
pub fn UIKitSurface::toggle_testid(
  self : UIKitSurface,
  testid : String,
  checked : Bool,
) -> Bool {
  self.raw.toggle_testid(testid, checked)
}

///|
pub fn UIKitSurface::select_testid(
  self : UIKitSurface,
  testid : String,
  id : String,
) -> Bool {
  self.raw.select_testid(testid, id)
}

///|
pub fn UIKitSurface::set_num_testid(
  self : UIKitSurface,
  testid : String,
  value : Double,
) -> Bool {
  self.raw.set_num_testid(testid, value)
}

///|
pub fn UIKitSurface::scroll_testid(
  self : UIKitSurface,
  testid : String,
  x : Double,
  y : Double,
) -> Bool {
  self.raw.scroll_testid(testid, x, y)
}

///|
pub fn UIKitSurface::set_appearance(self : UIKitSurface, dark : Bool?) -> Unit {
  self.raw.set_appearance(dark)
}

///|
pub fn UIKitSurface::window_title(self : UIKitSurface) -> String {
  self.raw.window_title()
}

///|
pub fn UIKitSurface::last_clipboard(self : UIKitSurface) -> String {
  self.raw.last_clipboard()
}

///|
pub fn UIKitSurface::last_shared(self : UIKitSurface) -> String {
  self.raw.last_shared()
}

///|
pub fn UIKitSurface::set_share_handler(
  self : UIKitSurface,
  handler : ((String) -> Bool)?,
) -> Unit {
  self.raw.set_share_handler(handler)
}

///|
pub fn UIKitSurface::vibrate_count(self : UIKitSurface) -> Int32 {
  self.raw.vibrate_count()
}

///|
pub fn UIKitSurface::snapshot_json(self : UIKitSurface) -> @json.Json {
  self.raw.snapshot_json()
}

///|
pub fn UIKitSurface::capture_window_png(
  self : UIKitSurface,
  path : String,
) -> Bool {
  self.raw.capture_window_png(path)
}

///|
pub fn UIKitSurface::close(self : UIKitSurface) -> Unit {
  self.raw.close()
}

///|
pub fn[Props, Model, Msg] mount_window(
  window : @UIKit.UIWindow,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  initial_url~ : String = "/",
  hydrated_state? : @json.Json,
  graph? : @Reactive.Graph,
  device_hub? : @UiNative.DeviceHub,
  setup? : (UIKitSurface) -> Unit,
) -> (UIKitSurface, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  let surface = UIKitSurface::new(window)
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
  )
  let (init_dark, init_reduce, init_rtl, init_safe) = @HostUIKit.bind_window_lifecycle(
    surface.raw,
    on_relayout=fn() { root.relayout() },
    on_dark_mode=fn(d) { root.set_dark_mode(d) },
    on_reduce_motion=fn(rm) { root.set_reduce_motion(rm) },
    on_rtl=fn(r) { root.set_rtl(r) },
    on_safe_area=fn(ins) { root.set_safe_area(ins) },
  )
  root.set_dark_mode(init_dark)
  root.set_reduce_motion(init_reduce)
  root.set_rtl(init_rtl)
  root.set_safe_area(init_safe)
  (surface, root)
}

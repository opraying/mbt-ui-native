/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostWin32`.

///|
pub using @HostWin32 {
  clamp_scroll_offset,
  compute_win32_frame_px,
  dpi_scale_px,
  measure_text_fallback,
  normalize_win32_vk,
  parse_image_dimensions,
  px_to_dp,
  sf_symbol_to_segoe_glyph,
  sf_symbol_to_segoe_pair,
  sf_symbol_to_unicode_fallback,
  win32_border_colorref,
  win32_color_token_colorref,
  win32_font_weight,
  win32_surface_colorref,
}

///|
pub struct Win32Surface {
  priv raw : @HostWin32.Win32Surface
}

///|
pub fn Win32Surface::new(
  window : @Winuser.Window,
  device_hub? : @UiNative.DeviceHub,
) -> Win32Surface {
  {
    raw: @HostWin32.Win32Surface::new(
      window,
      device_hub?=device_hub.map(fn(h) { h.raw() }),
    ),
  }
}

///|
pub fn Win32Surface::raw(self : Win32Surface) -> @HostWin32.Win32Surface {
  self.raw
}

///|
pub fn Win32Surface::attach_device_hub(
  self : Win32Surface,
  hub : @UiNative.DeviceHub,
) -> Unit {
  self.raw.attach_device_hub(hub.raw())
}

///|
pub fn Win32Surface::window(self : Win32Surface) -> @Winuser.Window {
  self.raw.window()
}

///|
pub fn Win32Surface::root_id(self : Win32Surface) -> Int32 {
  self.raw.root_id()
}

///|
pub fn Win32Surface::is_dark_mode(self : Win32Surface) -> Bool {
  self.raw.is_dark_mode()
}

///|
pub fn Win32Surface::set_dark_mode(self : Win32Surface, dark : Bool) -> Bool {
  self.raw.set_dark_mode(dark)
}

///|
pub fn Win32Surface::hwnd_of(self : Win32Surface, id : Int32) -> UInt64? {
  self.raw.hwnd_of(id)
}

///|
pub fn Win32Surface::node_clips_to_bounds(
  self : Win32Surface,
  id : Int32,
) -> Bool {
  self.raw.node_clips_to_bounds(id)
}

///|
pub fn Win32Surface::define_view(
  self : Win32Surface,
  name : String,
  spec : @UiNativeReconciler.CustomViewSpec[Int32],
) -> Unit {
  self.raw.define_view(name, @UiNativeReconciler.to_host_custom_view(spec))
}

///|
pub fn Win32Surface::set_motion_ops(
  self : Win32Surface,
  motion : @UiNativeReconciler.MotionOps[Int32]?,
) -> Unit {
  self.raw.set_motion_ops(motion)
}

///|
pub fn Win32Surface::host_ops(
  self : Win32Surface,
) -> @UiNativeReconciler.HostOps[Int32] {
  @UiNativeReconciler.from_host_ops(self.raw.host_ops())
}

///|
pub fn Win32Surface::node_by_testid(
  self : Win32Surface,
  testid : String,
) -> Int32? {
  self.raw.node_by_testid(testid)
}

///|
pub fn Win32Surface::text_by_testid(
  self : Win32Surface,
  testid : String,
) -> String? {
  self.raw.text_by_testid(testid)
}

///|
pub fn Win32Surface::frame_by_testid(
  self : Win32Surface,
  testid : String,
) -> @Taffy.Rect? {
  self.raw.frame_by_testid(testid)
}

///|
pub fn Win32Surface::click_testid(self : Win32Surface, testid : String) -> Bool {
  self.raw.click_testid(testid)
}

///|
pub fn Win32Surface::dismiss_testid(
  self : Win32Surface,
  testid : String,
) -> Bool {
  self.raw.dismiss_testid(testid)
}

///|
pub fn Win32Surface::edit_testid(
  self : Win32Surface,
  testid : String,
  value : String,
) -> Bool {
  self.raw.edit_testid(testid, value)
}

///|
pub fn Win32Surface::toggle_testid(
  self : Win32Surface,
  testid : String,
  checked : Bool,
) -> Bool {
  self.raw.toggle_testid(testid, checked)
}

///|
pub fn Win32Surface::select_testid(
  self : Win32Surface,
  testid : String,
  id : String,
) -> Bool {
  self.raw.select_testid(testid, id)
}

///|
pub fn Win32Surface::set_num_testid(
  self : Win32Surface,
  testid : String,
  value : Double,
) -> Bool {
  self.raw.set_num_testid(testid, value)
}

///|
pub fn Win32Surface::scroll_testid(
  self : Win32Surface,
  testid : String,
  x : Double,
  y : Double,
) -> Bool {
  self.raw.scroll_testid(testid, x, y)
}

///|
pub fn Win32Surface::last_clipboard(self : Win32Surface) -> String {
  self.raw.last_clipboard()
}

///|
pub fn Win32Surface::last_shared(self : Win32Surface) -> String {
  self.raw.last_shared()
}

///|
pub fn Win32Surface::set_share_handler(
  self : Win32Surface,
  handler : ((String) -> Bool)?,
) -> Unit {
  self.raw.set_share_handler(handler)
}

///|
pub fn Win32Surface::vibrate_count(self : Win32Surface) -> Int32 {
  self.raw.vibrate_count()
}

///|
pub fn Win32Surface::snapshot_json(self : Win32Surface) -> @json.Json {
  self.raw.snapshot_json()
}

///|
pub fn Win32Surface::close(self : Win32Surface) -> Unit {
  self.raw.close()
}

///|
pub fn[Props, Model, Msg] mount_window(
  window : @Winuser.Window,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  device_hub? : @UiNative.DeviceHub,
  initial_url~ : String = "/",
  hydrated_state? : @json.Json,
  graph? : @Reactive.Graph,
  setup? : (Win32Surface) -> Unit,
) -> (Win32Surface, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  let surface = Win32Surface::new(window, device_hub?)
  match setup {
    Some(f) => f(surface)
    None => ()
  }
  let mounted = @UiNativeReconciler.mount_root_host(
    surface.raw.host_ops(),
    comp,
    props,
    initial_url~,
    hydrated_state?,
    graph?,
    device?=device_hub,
  )
  let (init_dark, init_reduce) = @HostWin32.bind_window_lifecycle(
    surface.raw,
    on_relayout=fn() { mounted.relayout() },
    on_dark_mode=fn(d) { mounted.set_dark_mode(d) },
    on_reduce_motion=fn(rm) { mounted.set_reduce_motion(rm) },
  )
  mounted.set_dark_mode(init_dark)
  mounted.set_reduce_motion(init_reduce)
  mounted.set_safe_area(@UiNative.Insets::zero())
  (surface, mounted)
}

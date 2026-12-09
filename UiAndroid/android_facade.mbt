/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostAndroid`.

///|
pub using @HostAndroid {
  border_argb,
  clamp_double,
  color_argb,
  dp_to_px,
  haptic_token_to_android_constant,
  is_android_runtime,
  measure_spec_make,
  measure_spec_mode,
  measure_spec_size,
  parse_alert_payload,
  parse_selection_range,
  parse_share_payload,
  px_to_dp,
  sanitize_density,
  sf_symbol_to_glyph,
  surface_argb,
}

///|
pub struct AndroidSurface {
  priv raw : @HostAndroid.AndroidSurface
}

///|
pub fn AndroidSurface::new(
  activity : @AndroidApp.Activity,
  device_hub? : @UiNative.DeviceHub,
) -> AndroidSurface {
  {
    raw: @HostAndroid.AndroidSurface::new(
      activity,
      device_hub?=device_hub.map(fn(h) { h.raw() }),
    ),
  }
}

///|
pub fn AndroidSurface::raw(
  self : AndroidSurface,
) -> @HostAndroid.AndroidSurface {
  self.raw
}

///|
pub fn AndroidSurface::attach_device_hub(
  self : AndroidSurface,
  hub : @UiNative.DeviceHub,
) -> Unit {
  self.raw.attach_device_hub(hub.raw())
}

///|
pub fn AndroidSurface::root_id(self : AndroidSurface) -> Int32 {
  self.raw.root_id()
}

///|
pub fn AndroidSurface::density(self : AndroidSurface) -> Double {
  self.raw.density()
}

///|
pub fn AndroidSurface::is_dark(self : AndroidSurface) -> Bool {
  self.raw.is_dark()
}

///|
pub fn AndroidSurface::view_of(
  self : AndroidSurface,
  id : Int32,
) -> @AndroidView.View? {
  self.raw.view_of(id)
}

///|
pub fn AndroidSurface::register_view(
  self : AndroidSurface,
  view : @AndroidView.View,
) -> Int32 {
  self.raw.register_view(view)
}

///|
pub fn AndroidSurface::node_by_testid(
  self : AndroidSurface,
  testid : String,
) -> Int32? {
  self.raw.node_by_testid(testid)
}

///|
pub fn AndroidSurface::define_view(
  self : AndroidSurface,
  name : String,
  spec : @UiNativeReconciler.CustomViewSpec[Int32],
) -> Unit {
  self.raw.define_view(name, @UiNativeReconciler.to_host_custom_view(spec))
}

///|
pub fn AndroidSurface::set_motion_ops(
  self : AndroidSurface,
  motion : @UiNativeReconciler.MotionOps[Int32]?,
) -> Unit {
  self.raw.set_motion_ops(motion)
}

///|
pub fn AndroidSurface::set_share_handler(
  self : AndroidSurface,
  handler : ((String) -> Bool)?,
) -> Unit {
  self.raw.set_share_handler(handler)
}

///|
pub fn AndroidSurface::host_ops(
  self : AndroidSurface,
) -> @UiNativeReconciler.HostOps[Int32] {
  @UiNativeReconciler.from_host_ops(self.raw.host_ops())
}

///|
pub fn AndroidSurface::handle_back_pressed(self : AndroidSurface) -> Bool {
  self.raw.handle_back_pressed()
}

///|
pub fn AndroidSurface::on_resume(self : AndroidSurface) -> Unit {
  self.raw.on_resume()
}

///|
pub fn AndroidSurface::on_pause(self : AndroidSurface) -> Unit {
  self.raw.on_pause()
}

///|
pub fn AndroidSurface::on_stop(self : AndroidSurface) -> Unit {
  self.raw.on_stop()
}

///|
pub fn AndroidSurface::close(self : AndroidSurface) -> Unit {
  self.raw.close()
}

///|
pub fn[Props, Model, Msg] AndroidSurface::mount_activity(
  activity : @AndroidApp.Activity,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  device_hub? : @UiNative.DeviceHub,
  initial_url~ : String = "/",
  hydrated_state? : @json.Json,
  graph? : @Reactive.Graph,
  setup? : (AndroidSurface) -> Unit,
) -> (AndroidSurface, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  let surface = AndroidSurface::new(activity, device_hub?)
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
  let (init_dark, init_rtl, init_safe) = @HostAndroid.bind_activity_lifecycle(
    surface.raw,
    on_relayout=fn() { mounted.relayout() },
    on_dark_mode=fn(d) { mounted.set_dark_mode(d) },
    on_rtl=fn(r) { mounted.set_rtl(r) },
    on_safe_area=fn(ins) { mounted.set_safe_area(ins) },
  )
  mounted.set_dark_mode(init_dark)
  mounted.set_rtl(init_rtl)
  mounted.set_safe_area(init_safe)
  (surface, mounted)
}

///|
pub fn[Props, Model, Msg] mount_activity(
  activity : @AndroidApp.Activity,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  device_hub? : @UiNative.DeviceHub,
  initial_url~ : String = "/",
  hydrated_state? : @json.Json,
  graph? : @Reactive.Graph,
  setup? : (AndroidSurface) -> Unit,
) -> (AndroidSurface, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  AndroidSurface::mount_activity(
    activity,
    comp,
    props,
    device_hub?,
    initial_url~,
    hydrated_state?,
    graph?,
    setup?,
  )
}

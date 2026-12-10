/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostDom`.

///|
pub using @HostDom {type DomGpuSurfaceEvent, sf_symbol_to_glyph}

///|
pub struct DomNativeSurface {
  priv raw : @HostDom.DomNativeSurface
}

///|
pub fn DomNativeSurface::new(
  doc : @Dom.Document,
  container : @Dom.Element,
) -> DomNativeSurface {
  { raw: @HostDom.DomNativeSurface::new(doc, container), }
}

///|
pub fn DomNativeSurface::raw(
  self : DomNativeSurface,
) -> @HostDom.DomNativeSurface {
  self.raw
}

///|
pub fn DomNativeSurface::set_motion_ops(
  self : DomNativeSurface,
  motion : @UiNativeReconciler.MotionOps[Int32]?,
) -> Unit {
  self.raw.set_motion_ops(motion)
}

///|
pub fn DomNativeSurface::attach_device_hub(
  self : DomNativeSurface,
  hub : @UiNative.DeviceHub,
) -> Unit {
  self.raw.attach_device_hub(hub.raw())
}

///|
pub fn DomNativeSurface::root_id(self : DomNativeSurface) -> Int32 {
  self.raw.root_id()
}

///|
pub fn DomNativeSurface::element_of(
  self : DomNativeSurface,
  id : Int32,
) -> @Dom.Element? {
  self.raw.element_of(id)
}

///|
pub fn DomNativeSurface::node_by_testid(
  self : DomNativeSurface,
  testid : String,
) -> Int32? {
  self.raw.node_by_testid(testid)
}

///|
pub fn DomNativeSurface::set_theme(
  self : DomNativeSurface,
  theme : String,
) -> Unit {
  self.raw.set_theme(theme)
}

///|
pub fn DomNativeSurface::host_ops(
  self : DomNativeSurface,
) -> @UiNativeReconciler.HostOps[Int32] {
  @UiNativeReconciler.from_host_ops(self.raw.host_ops())
}

///|
pub fn DomNativeSurface::close(self : DomNativeSurface) -> Unit {
  self.raw.close()
}

///|
pub fn DomNativeSurface::register_canvas_view(
  self : DomNativeSurface,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  @HostDom.register_canvas_view(self.raw, session)
}

///|
pub fn DomNativeSurface::register_gpu_view(
  self : DomNativeSurface,
  session : @UiHost.UiHostSession[Int32],
  on_surface_ready? : (@HostDom.DomGpuSurfaceEvent) -> Unit,
  on_surface_resize? : (@HostDom.DomGpuSurfaceEvent) -> Unit,
  on_surface_destroy? : (Int32, Int32) -> Unit,
) -> Unit {
  @HostDom.register_gpu_view(
    self.raw,
    session,
    on_surface_ready?=on_surface_ready,
    on_surface_resize?=on_surface_resize,
    on_surface_destroy?=on_surface_destroy,
  )
}

///|
pub fn DomNativeSurface::register_webview_view(
  self : DomNativeSurface,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  @HostDom.register_webview_view(self.raw, session)
}

///|
pub fn DomNativeSurface::register_video_view(
  self : DomNativeSurface,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  @HostDom.register_video_view(self.raw, session)
}

///|
pub fn DomNativeSurface::register_default_plugins(
  self : DomNativeSurface,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  @HostDom.register_default_plugins(self.raw, session)
}

///|
pub fn[Props, Model, Msg] mount(
  doc : @Dom.Document,
  container : @Dom.Element,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  initial_url~ : String = "/",
  hydrated_state? : @json.Json,
  device_hub? : @UiNative.DeviceHub,
  setup? : (DomNativeSurface) -> Unit,
  setup_session? : (DomNativeSurface, @UiHost.UiHostSession[Int32]) -> Unit,
) -> (
  DomNativeSurface,
  @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
) {
  let surface = DomNativeSurface::new(doc, container)
  match device_hub {
    Some(hub) => surface.attach_device_hub(hub)
    None => ()
  }
  match setup {
    Some(f) => f(surface)
    None => ()
  }
  let mounted = @UiNativeReconciler.mount_root_host(
    surface.raw.host_ops(),
    comp,
    props,
    use_engine_layout=false,
    initial_url~,
    hydrated_state?,
    device?=device_hub,
    setup_session?=setup_session.map(fn(cb) { fn(sess) { cb(surface, sess) } }),
  )
  (surface, mounted)
}

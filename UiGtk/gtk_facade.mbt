/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostGtk`.

///|
pub using @HostGtk {sf_symbol_to_icon_name}

///|
pub struct GtkSurface {
  priv raw : @HostGtk.GtkSurface
}

///|
pub fn GtkSurface::new(
  root_box : @Gtk.Box,
  window? : @Gtk.Window,
) -> GtkSurface {
  { raw: @HostGtk.GtkSurface::new(root_box, window?), }
}

///|
pub fn GtkSurface::raw(self : GtkSurface) -> @HostGtk.GtkSurface {
  self.raw
}

///|
pub fn GtkSurface::attach_device_hub(
  self : GtkSurface,
  hub : @UiNative.DeviceHub,
) -> Unit {
  self.raw.attach_device_hub(hub.raw())
}

///|
pub fn GtkSurface::root_id(self : GtkSurface) -> Int32 {
  self.raw.root_id()
}

///|
pub fn GtkSurface::widget_of(self : GtkSurface, id : Int32) -> @Gtk.Widget? {
  self.raw.widget_of(id)
}

///|
pub fn GtkSurface::node_by_testid(self : GtkSurface, testid : String) -> Int32? {
  self.raw.node_by_testid(testid)
}

///|
pub fn GtkSurface::define_view(
  self : GtkSurface,
  name : String,
  spec : @UiNativeReconciler.CustomViewSpec[Int32],
) -> Unit {
  self.raw.define_view(name, @UiNativeReconciler.to_host_custom_view(spec))
}

///|
pub fn GtkSurface::set_motion_ops(
  self : GtkSurface,
  motion : @UiNativeReconciler.MotionOps[Int32]?,
) -> Unit {
  self.raw.set_motion_ops(motion)
}

///|
pub fn GtkSurface::set_share_handler(
  self : GtkSurface,
  handler : ((String) -> Bool)?,
) -> Unit {
  self.raw.set_share_handler(handler)
}

///|
pub fn GtkSurface::host_ops(
  self : GtkSurface,
) -> @UiNativeReconciler.HostOps[Int32] {
  @UiNativeReconciler.from_host_ops(self.raw.host_ops())
}

///|
pub fn GtkSurface::close(self : GtkSurface) -> Unit {
  self.raw.close()
}

///|
pub fn[Props, Model, Msg] mount_box(
  root_box : @Gtk.Box,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  window? : @Gtk.Window,
  initial_url~ : String = "/",
  hydrated_state? : @json.Json,
  device_hub? : @UiNative.DeviceHub,
  setup? : (GtkSurface) -> Unit,
) -> (GtkSurface, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  let surface = GtkSurface::new(root_box, window?)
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
    initial_url~,
    hydrated_state?,
    device?=device_hub,
  )
  mounted.set_safe_area(@UiNative.Insets::zero())
  @HostGtk.bind_surface_lifecycle(surface.raw, on_relayout=fn() {
    mounted.relayout()
  })
  (surface, mounted)
}

///|
pub fn[Props, Model, Msg] mount_window(
  window : @Gtk.Window,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  initial_url~ : String = "/",
  hydrated_state? : @json.Json,
  device_hub? : @UiNative.DeviceHub,
  setup? : (GtkSurface) -> Unit,
) -> (GtkSurface, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  let root_box = @Gtk.Box::new(@Gtk.Orientation::Vertical, 0)
  root_box.set_hexpand(true)
  root_box.set_vexpand(true)
  window.set_child(Some(root_box))
  mount_box(
    root_box,
    comp,
    props,
    window~,
    initial_url~,
    hydrated_state?,
    device_hub?,
    setup?,
  )
}

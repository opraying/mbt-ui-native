/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostGtk`.

///|
pub using @UiGpu {type GpuNativeSurface, type GpuSurfaceEvent}

///|
pub using @HostGtk {type GtkSurface, surface_slot, sf_symbol_to_icon_name}

///|
pub fn[Props, Model, Msg] mount_box(
  root_box : @Gtk.Box,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  window? : @Gtk.Window,
  initial_url~ : String = "/",
  hydrated_state? : @json.Json,
  graph? : @Reactive.Graph,
  device_hub? : @UiNative.DeviceHub,
  design_hub? : @UiNative.DesignHub,
  motion~ : Bool = true,
  plugins? : @UiNativePlugins.PluginBundle[Int32],
  caps? : @CapSession.CapSession,
  close_caps_on_dispose~ : Bool = false,
  schedule_main? : (() -> Unit) -> Unit,
  setup? : (@HostGtk.GtkSurface) -> Unit,
  setup_session? : (@HostGtk.GtkSurface, @UiHost.UiHostSession[Int32]) -> Unit,
) -> (
  @HostGtk.GtkSurface,
  @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
) {
  let prepared : @UiNativePlugins.PreparedMount[
    @HostGtk.GtkSurface,
    Props,
    Model,
    Msg,
    @Ui.NoEnv,
  ] = match
    @UiNativePlugins.try_prepare_mount(plugins, caps, comp, skip_existing=false) {
    Ok(p) => p
    Err(err) => abort("PluginBundle::try_prepare_mount failed: \{err}")
  }
  let surface = @HostGtk.GtkSurface::new(root_box, window?)
  match device_hub {
    Some(hub) => surface.attach_device_hub(hub)
    None => ()
  }
  if motion {
    ignore(@HostMotionGtk.GtkMotion::attach(surface))
  }
  match setup {
    Some(f) => f(surface)
    None => ()
  }
  let mounted = @UiNativeReconciler.mount_root_host(
    surface.host_ops(),
    prepared.comp(),
    props,
    initial_url~,
    hydrated_state?,
    graph?,
    device?=device_hub,
    design_hub?,
    setup_session=fn(sess) {
      // `ui:custom:canvas` is a default plugin (Cairo + Pango text measure).
      @HostGtk.register_canvas_view(surface, sess)
      prepared.install_views(surface, sess)
      if setup_session is Some(cb) {
        cb(surface, sess)
      }
      let initial_dark = match device_hub {
        Some(hub) => hub.state().color_scheme is Dark
        None => false
      }
      let initial_window_active = match device_hub {
        Some(hub) => hub.window_active()
        None => true
      }
      match
        prepared.finalize_kit_env(
          sess,
          dark=initial_dark,
          window_active=initial_window_active,
        ) {
        Ok(_) => ()
        Err(err) => abort("PluginBundle::finalize_kit_env failed: \{err}")
      }
    },
  )
  match caps {
    Some(cap_sess) =>
      ignore(
        @UiNativeCaps.attach_cap_session(
          mounted,
          cap_sess,
          close_on_dispose=close_caps_on_dispose,
          schedule_main?,
        ),
      )
    None => ()
  }
  prepared.bind_device_hub(mounted.session(), hub?=device_hub)
  mounted.set_safe_area(@UiNative.Insets::zero())
  @HostGtk.bind_surface_lifecycle(surface, on_relayout=fn() {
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
  graph? : @Reactive.Graph,
  device_hub? : @UiNative.DeviceHub,
  design_hub? : @UiNative.DesignHub,
  motion~ : Bool = true,
  plugins? : @UiNativePlugins.PluginBundle[Int32],
  caps? : @CapSession.CapSession,
  close_caps_on_dispose~ : Bool = false,
  schedule_main? : (() -> Unit) -> Unit,
  setup? : (@HostGtk.GtkSurface) -> Unit,
  setup_session? : (@HostGtk.GtkSurface, @UiHost.UiHostSession[Int32]) -> Unit,
) -> (
  @HostGtk.GtkSurface,
  @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
) {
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
    graph?,
    device_hub?,
    design_hub?,
    motion~,
    plugins?,
    caps?,
    close_caps_on_dispose~,
    schedule_main?,
    setup?,
    setup_session?,
  )
}

///|
/// Register a native (`Realization::System`) custom view implementation under
/// `name` on this `GtkSurface`.
pub fn define_native_component(
  surface : @HostGtk.GtkSurface,
  name : String,
  spec : @UiHostCore.HostCustomViewSpec[Int32],
) -> Unit {
  surface.define_view(name, spec)
}

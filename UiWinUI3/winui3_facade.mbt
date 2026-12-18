/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostWinUI3`.

///|
pub using @UiGpu {type GpuNativeSurface, type GpuSurfaceEvent}

///|
pub using @HostWinUI3 {type WinUI3Surface, surface_slot}

///|
/// Mount `comp` into a WinUI 3 `window`. The surface starts in the OS app
/// theme (`dark` overrides it) and the session's appearance follows the
/// surface: `dark:` classes resolve from `HostWinUI3.is_dark_mode` at mount
/// and track OS theme / reduce-motion changes through
/// `HostWinUI3.bind_window_lifecycle`, which also relayouts after resizes
/// and DPI changes.
pub fn[Props, Model, Msg] mount_window(
  window : @Microsoft_UI_Xaml.IWindow,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  width~ : Double = 1180.0,
  height~ : Double = 780.0,
  dark? : Bool,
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
  setup? : (@HostWinUI3.WinUI3Surface) -> Unit,
  setup_session? : (@HostWinUI3.WinUI3Surface, @UiHost.UiHostSession[Int32]) -> Unit,
) -> (
  @HostWinUI3.WinUI3Surface,
  @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
) raise @Win32Runtime.Win32Failure {
  let prepared : @UiNativePlugins.PreparedMount[
    @HostWinUI3.WinUI3Surface,
    Props,
    Model,
    Msg,
    @Ui.NoEnv,
  ] = match
    @UiNativePlugins.try_prepare_mount(plugins, caps, comp, skip_existing=false) {
    Ok(p) => p
    Err(err) => abort("PluginBundle::try_prepare_mount failed: \{err}")
  }
  let dark = match dark {
    Some(d) => d
    None => @Win32Runtime.system_is_dark_mode()
  }
  let surface = @HostWinUI3.WinUI3Surface::new(window, width~, height~, dark~)
  match device_hub {
    Some(hub) => surface.attach_device_hub(hub)
    None => ()
  }
  if motion {
    ignore(@HostMotionWinUI3.WinUI3Motion::attach(surface))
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
      // `ui:custom:canvas` is a default plugin (Direct2D + DirectWrite measure).
      @HostWinUI3.register_canvas_view(surface, sess)
      prepared.install_views(surface, sess)
      if setup_session is Some(cb) {
        cb(surface, sess)
      }
      let initial_window_active = match device_hub {
        Some(hub) => hub.window_active()
        None => true
      }
      match
        prepared.finalize_kit_env(
          sess,
          dark=surface.is_dark_mode(),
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
  let (init_dark, init_reduce) = @HostWinUI3.bind_window_lifecycle(
    surface,
    on_relayout=fn() { mounted.relayout() },
    on_dark_mode=fn(d) {
      mounted.set_dark_mode(d)
      prepared.set_dark_mode(d)
    },
    on_reduce_motion=fn(rm) { mounted.set_reduce_motion(rm) },
  )
  mounted.set_dark_mode(init_dark)
  prepared.set_dark_mode(init_dark)
  mounted.set_reduce_motion(init_reduce)
  mounted.set_safe_area(@UiNative.Insets::zero())
  mounted.relayout()
  (surface, mounted)
}

///|
/// Register a native (`Realization::System`) custom view implementation under
/// `name` on this `WinUI3Surface`.
pub fn define_native_component(
  surface : @HostWinUI3.WinUI3Surface,
  name : String,
  spec : @UiHostCore.HostCustomViewSpec[Int32],
) -> Unit {
  surface.define_view(name, spec)
}

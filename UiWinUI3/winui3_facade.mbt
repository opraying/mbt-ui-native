/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostWinUI3`.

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
  match (plugins, caps) {
    (Some(pb), Some(cap_sess)) =>
      match pb.install_caps(cap_sess, skip_existing=true) {
        Ok(_) => ()
        Err(err) => abort("PluginBundle::install_caps failed: \{err}")
      }
    _ => ()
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
    comp,
    props,
    initial_url~,
    hydrated_state?,
    graph?,
    device?=device_hub,
    setup_session=fn(sess) {
      if plugins is Some(pb) {
        pb.install_views_on_host(surface, sess)
      }
      if setup_session is Some(cb) {
        cb(surface, sess)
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
  let (init_dark, init_reduce) = @HostWinUI3.bind_window_lifecycle(
    surface,
    on_relayout=fn() { mounted.relayout() },
    on_dark_mode=fn(d) { mounted.set_dark_mode(d) },
    on_reduce_motion=fn(rm) { mounted.set_reduce_motion(rm) },
  )
  mounted.set_dark_mode(init_dark)
  mounted.set_reduce_motion(init_reduce)
  mounted.set_safe_area(@UiNative.Insets::zero())
  mounted.relayout()
  (surface, mounted)
}

/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostUIKit`.

///|
pub using @HostUIKit {
  type UIKitSurface,
  type UIKitGpuSurfaceEvent,
  type UIKitGpuRegistry,
  type UIKitWebViewRegistry,
  type UIKitVideoRegistry,
  surface_slot,
  register_canvas_view,
  register_gpu_view,
  register_webview_view,
  register_video_view,
  register_default_plugins,
  font_weight_raw,
  insets_from_ui_edge_insets,
  is_uikit_available,
  make_uikit_window,
  resolve_color_rgba,
  resolve_surface_rgba,
  snap_slider_value,
}

///|
/// Mount `comp` onto a `UIWindow`, wire trait (appearance, RTL), reduce-motion,
/// safe-area, and resize observers, and return `(surface, root)`. `motion`
/// (default `true`, matching `UiAppKit.mount_window`) attaches the Core Animation
/// `UIKitMotion` backend before `setup` and before the root captures
/// `surface.host_ops()`; pass `motion=false` to attach your own in `setup`.
pub fn[Props, Model, Msg] mount_window(
  window : @UIKit.UIWindow,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  initial_url~ : String = "/",
  hydrated_state? : @json.Json,
  graph? : @Reactive.Graph,
  device_hub? : @UiNative.DeviceHub,
  motion~ : Bool = true,
  plugins? : @UiNativePlugins.PluginBundle[Int32],
  caps? : @CapSession.CapSession,
  close_caps_on_dispose~ : Bool = false,
  schedule_main? : (() -> Unit) -> Unit,
  setup? : (@HostUIKit.UIKitSurface) -> Unit,
  setup_session? : (@HostUIKit.UIKitSurface, @UiHost.UiHostSession[Int32]) -> Unit,
) -> (
  @HostUIKit.UIKitSurface,
  @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
) {
  let prepared : @UiNativePlugins.PreparedMount[
    @HostUIKit.UIKitSurface,
    Props,
    Model,
    Msg,
    @Ui.NoEnv,
  ] = match
    @UiNativePlugins.try_prepare_mount(
      plugins,
      caps,
      comp,
      skip_existing=false,
    ) {
    Ok(p) => p
    Err(err) => abort("PluginBundle::try_prepare_mount failed: \{err}")
  }
  let surface = @HostUIKit.UIKitSurface::new(window)
  match device_hub {
    Some(hub) => surface.attach_device_hub(hub)
    None => ()
  }
  if motion {
    ignore(@HostMotionUIKit.UIKitMotion::attach(surface))
  }
  match setup {
    Some(f) => f(surface)
    None => ()
  }
  let root = @UiNativeReconciler.mount_root_host(
    surface.host_ops(),
    prepared.comp(),
    props,
    initial_url~,
    hydrated_state?,
    graph?,
    device?=device_hub,
    setup_session=fn(sess) {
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
          root,
          cap_sess,
          close_on_dispose=close_caps_on_dispose,
          schedule_main?,
        ),
      )
    None => ()
  }
  let (init_dark, init_reduce, init_rtl, init_safe) = @HostUIKit.bind_window_lifecycle(
    surface,
    on_relayout=fn() { root.relayout() },
    on_dark_mode=fn(d) {
      root.set_dark_mode(d)
      prepared.set_dark_mode(d)
    },
    on_reduce_motion=fn(rm) { root.set_reduce_motion(rm) },
    on_rtl=fn(r) { root.set_rtl(r) },
    on_safe_area=fn(ins) { root.set_safe_area(ins) },
  )
  root.set_dark_mode(init_dark)
  prepared.set_dark_mode(init_dark)
  root.set_reduce_motion(init_reduce)
  root.set_rtl(init_rtl)
  root.set_safe_area(init_safe)
  (surface, root)
}

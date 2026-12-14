/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostDom`.

///|
pub using @HostDom {
  type DomNativeSurface,
  type DomGpuSurfaceEvent,
  surface_slot,
  sf_symbol_to_glyph,
  register_canvas_view,
  register_gpu_view,
  register_webview_view,
  register_video_view,
  register_default_plugins,
}

///|
pub fn[Props, Model, Msg] mount(
  doc : @Dom.Document,
  container : @Dom.Element,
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
  setup? : (@HostDom.DomNativeSurface) -> Unit,
  setup_session? : (@HostDom.DomNativeSurface, @UiHost.UiHostSession[Int32]) -> Unit,
) -> (
  @HostDom.DomNativeSurface,
  @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
) {
  let (eff_comp, mount_plugins) = @UiNativePlugins.prepare_mount(
    plugins, caps, comp,
  )
  let surface = @HostDom.DomNativeSurface::new(doc, container)
  match device_hub {
    Some(hub) => surface.attach_device_hub(hub)
    None => ()
  }
  if motion {
    ignore(@HostMotionDom.DomMotion::attach(surface))
  }
  match setup {
    Some(f) => f(surface)
    None => ()
  }
  let mounted = @UiNativeReconciler.mount_root_host(
    surface.host_ops(),
    eff_comp,
    props,
    use_engine_layout=false,
    initial_url~,
    hydrated_state?,
    graph?,
    device?=device_hub,
    setup_session=fn(sess) {
      mount_plugins(surface, sess)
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
  (surface, mounted)
}

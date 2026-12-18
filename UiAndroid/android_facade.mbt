/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostAndroid`.

///|
pub using @UiGpu {type GpuNativeSurface, type GpuSurfaceEvent}

///|
pub using @HostAndroid {
  type AndroidSurface,
  type AndroidGpuSurfaceEvent,
  register_gpu_view,
  surface_slot,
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
pub fn[Props, Model, Msg] mount_activity(
  activity : @AndroidApp.Activity,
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
  setup? : (@HostAndroid.AndroidSurface) -> Unit,
  setup_session? : (@HostAndroid.AndroidSurface, @UiHost.UiHostSession[Int32]) -> Unit,
) -> (
  @HostAndroid.AndroidSurface,
  @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
) {
  let prepared : @UiNativePlugins.PreparedMount[
    @HostAndroid.AndroidSurface,
    Props,
    Model,
    Msg,
    @Ui.NoEnv,
  ] = match
    @UiNativePlugins.try_prepare_mount(plugins, caps, comp, skip_existing=false) {
    Ok(p) => p
    Err(err) => abort("PluginBundle::try_prepare_mount failed: \{err}")
  }
  let surface = @HostAndroid.AndroidSurface::new(activity, device_hub?)
  if motion {
    ignore(@HostMotionAndroid.AndroidMotion::attach(surface))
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
          dark=surface.is_dark(),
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
  let (init_dark, init_rtl, init_safe) = @HostAndroid.bind_activity_lifecycle(
    surface,
    on_relayout=fn() { mounted.relayout() },
    on_dark_mode=fn(d) {
      mounted.set_dark_mode(d)
      prepared.set_dark_mode(d)
    },
    on_rtl=fn(r) { mounted.set_rtl(r) },
    on_safe_area=fn(ins) { mounted.set_safe_area(ins) },
  )
  mounted.set_dark_mode(init_dark)
  prepared.set_dark_mode(init_dark)
  mounted.set_rtl(init_rtl)
  mounted.set_safe_area(init_safe)
  mounted.set_reduce_motion(surface.reduce_motion())
  (surface, mounted)
}

///|
/// Register a native (`Realization::System`) custom view implementation under
/// `name` on this `AndroidSurface`.
pub fn define_native_component(
  surface : @HostAndroid.AndroidSurface,
  name : String,
  spec : @UiHostCore.HostCustomViewSpec[Int32],
) -> Unit {
  surface.define_view(name, spec)
}

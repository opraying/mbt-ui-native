/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostAppKit`.

///|
pub using @UiGpu {type GpuNativeSurface, type GpuSurfaceEvent}

///|
pub using @HostAppKit {
  type AppKitSurface,
  type AppKitGpuSurfaceEvent,
  type AppKitGpuRegistry,
  type AppKitIOSurfaceFrame,
  type AppKitIOSurfacePublisher,
  type AppKitWebViewRegistry,
  type AppKitVideoRegistry,
  type WindowChromeOptions,
  type WindowLevel,
  type WindowTitlebarStyle,
  surface_slot,
  configure_window_chrome,
  make_vibrant_window,
  set_app_appearance,
  set_text_font_smoothing,
  setup_standard_menus,
  lookup_iosurface,
  present_iosurface_id_on_layer,
  import_iosurface_as_mtl_texture,
  publish_metal_texture_iosurface,
  register_canvas_view,
  register_gpu_view,
  register_webview_view,
  register_video_view,
  register_default_plugins,
  register_system_views,
}

///|
/// Register the 6 extended `UiNativeSystem` OS controls (`text_area`, `radio`,
/// `stepper`, `date_picker`, `color_well`, `glass_view`) on `session`.
pub fn register_system_extended_views(
  surface : @HostAppKit.AppKitSurface,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  @HostAppKit.register_system_views(surface)
  let specs = surface.host_ops().custom_views
  for
    name in [
      "text_area", "radio", "stepper", "date_picker", "color_well", "glass_view",
    ] {
    match specs.get(name) {
      Some(spec) => session.define_view(name, spec)
      None => ()
    }
  }
}

///|
/// Mount `comp` onto an `NSWindow`, wire macOS appearance, reduce-motion, resize,
/// active-key, fullscreen, and occlusion observers, and return `(surface, root)`.
pub fn[Props, Model, Msg] mount_window(
  window : @AppKit.NSWindow,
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
  setup? : (@HostAppKit.AppKitSurface) -> Unit,
  setup_session? : (@HostAppKit.AppKitSurface, @UiHost.UiHostSession[Int32]) -> Unit,
) -> (
  @HostAppKit.AppKitSurface,
  @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
) {
  let prepared : @UiNativePlugins.PreparedMount[
    @HostAppKit.AppKitSurface,
    Props,
    Model,
    Msg,
    @Ui.NoEnv,
  ] = match
    @UiNativePlugins.try_prepare_mount(plugins, caps, comp, skip_existing=false) {
    Ok(p) => p
    Err(err) => abort("PluginBundle::try_prepare_mount failed: \{err}")
  }
  let surface = @HostAppKit.AppKitSurface::new(window)
  register_switch_system_on_surface(surface)
  match device_hub {
    Some(hub) => surface.attach_device_hub(hub)
    None => ()
  }
  if motion {
    ignore(@HostMotionAppKit.AppKitMotion::attach(surface))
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
          root,
          cap_sess,
          close_on_dispose=close_caps_on_dispose,
          schedule_main?,
        ),
      )
    None => ()
  }
  prepared.bind_device_hub(root.session(), hub?=device_hub)
  let initial_dark = surface.is_dark_mode()
  root.set_dark_mode(initial_dark)
  prepared.set_dark_mode(initial_dark)
  // App appearance requests (`surface.set_appearance`, the View menu) set
  // the root's preference; the root derives the effective appearance.
  surface.on_app_appearance(fn(dark) {
    root.set_appearance(
      match dark {
        None => System
        Some(d) => @UiHost.Appearance::of_dark(d)
      },
    )
  })
  root.set_reduce_motion(@AppKit.is_reduce_motion_enabled())
  root.set_safe_area(@UiNative.Insets::zero())
  @HostAppKit.bind_window_lifecycle(
    surface,
    on_relayout=fn() { root.relayout() },
    on_dark_mode=fn(d) {
      root.set_dark_mode(d)
      prepared.set_dark_mode(d)
    },
    on_reduce_motion=fn(rm) { root.set_reduce_motion(rm) },
    on_window_active=fn(a) {
      root.set_window_active(a)
      prepared.set_window_active(a)
    },
  )
  (surface, root)
}

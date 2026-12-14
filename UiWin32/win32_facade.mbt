/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostWin32`.

///|
pub using @HostWin32 {
  type Win32Surface,
  surface_slot,
  clamp_scroll_offset,
  compute_win32_frame_px,
  dpi_scale_px,
  measure_text_fallback,
  normalize_win32_vk,
  parse_image_dimensions,
  px_to_dp,
  sf_symbol_to_segoe_glyph,
  sf_symbol_to_segoe_pair,
  sf_symbol_to_unicode_fallback,
  win32_border_colorref,
  win32_color_token_colorref,
  win32_font_weight,
  win32_surface_colorref,
}

///|
pub fn[Props, Model, Msg] mount_window(
  window : @Winuser.Window,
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
  setup? : (@HostWin32.Win32Surface) -> Unit,
  setup_session? : (@HostWin32.Win32Surface, @UiHost.UiHostSession[Int32]) -> Unit,
) -> (
  @HostWin32.Win32Surface,
  @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
) {
  ignore(motion)
  match (plugins, caps) {
    (Some(pb), Some(cap_sess)) =>
      match pb.install_caps(cap_sess, skip_existing=true) {
        Ok(_) => ()
        Err(err) => abort("PluginBundle::install_caps failed: \{err}")
      }
    _ => ()
  }
  let surface = @HostWin32.Win32Surface::new(window, device_hub?)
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
  let (init_dark, init_reduce) = @HostWin32.bind_window_lifecycle(
    surface,
    on_relayout=fn() { mounted.relayout() },
    on_dark_mode=fn(d) { mounted.set_dark_mode(d) },
    on_reduce_motion=fn(rm) { mounted.set_reduce_motion(rm) },
  )
  mounted.set_dark_mode(init_dark)
  mounted.set_reduce_motion(init_reduce)
  mounted.set_safe_area(@UiNative.Insets::zero())
  (surface, mounted)
}

/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostDom`.

///|
pub using @UiGpu {type GpuNativeSurface, type GpuSurfaceEvent}

///|
pub using @UiHostCore {type WebViewportMode, type WebBaseCssOptions}

///|
pub using @HostDom {
  type DomNativeSurface,
  type DomGpuSurfaceEvent,
  base_theme_css,
  base_theme_css_with_options,
  surface_slot,
  sf_symbol_to_glyph,
  register_canvas_view,
  register_gpu_view,
  register_webview_view,
  register_video_view,
  register_default_plugins,
}

///|
fn ensure_device_hub(
  surface : @HostDom.DomNativeSurface,
  device_hub : @UiNative.DeviceHub?,
) -> @UiHostCore.HostDeviceHub {
  let hub = match device_hub {
    Some(h) => h
    None => @UiHostCore.HostDeviceHub::new()
  }
  surface.attach_device_hub(hub)
  hub
}

///|
fn[Props, Model, Msg] finalize_mounted_root(
  surface : @HostDom.DomNativeSurface,
  mounted : @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
  prepared : @UiNativePlugins.PreparedMount[
    @HostDom.DomNativeSurface,
    Props,
    Model,
    Msg,
    @Ui.NoEnv,
  ],
  hub : @UiHostCore.HostDeviceHub,
  caps : @CapSession.CapSession?,
  close_caps_on_dispose : Bool,
  schedule_main : ((() -> Unit) -> Unit)?,
) -> (
  @HostDom.DomNativeSurface,
  @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
) {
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
  prepared.bind_device_hub(mounted.session(), hub~)
  (surface, mounted)
}

///|
pub fn[Props, Model, Msg] mount(
  doc : @Dom.Document,
  container : @Dom.Element,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  viewport_mode~ : @UiHostCore.WebViewportMode = AppShell,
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
  setup? : (@HostDom.DomNativeSurface) -> Unit,
  setup_session? : (@HostDom.DomNativeSurface, @UiHost.UiHostSession[Int32]) -> Unit,
) -> (
  @HostDom.DomNativeSurface,
  @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
) {
  let prepared : @UiNativePlugins.PreparedMount[
    @HostDom.DomNativeSurface,
    Props,
    Model,
    Msg,
    @Ui.NoEnv,
  ] = match
    @UiNativePlugins.try_prepare_mount(plugins, caps, comp, skip_existing=false) {
    Ok(p) => p
    Err(err) => abort("PluginBundle::try_prepare_mount failed: \{err}")
  }
  let surface = @HostDom.DomNativeSurface::new(doc, container, viewport_mode~)
  let hub = ensure_device_hub(surface, device_hub)
  if motion {
    ignore(@HostMotionDom.DomMotion::attach(surface))
  }
  match setup {
    Some(f) => f(surface)
    None => ()
  }
  let mounted = @UiNativeReconciler.mount_root_host(
    surface.host_ops(),
    prepared.comp(),
    props,
    use_engine_layout=false,
    initial_url~,
    hydrated_state?,
    graph?,
    device=hub,
    design_hub?,
    setup_session=fn(sess) {
      prepared.install_views(surface, sess)
      if setup_session is Some(cb) {
        cb(surface, sess)
      }
      let initial_dark = hub.state().color_scheme is Dark
      let initial_window_active = hub.window_active()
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
  finalize_mounted_root(
    surface, mounted, prepared, hub, caps, close_caps_on_dispose, schedule_main,
  )
}

///|
fn[Props, Model, Msg] mount_css_native_impl(
  doc : @Dom.Document,
  container : @Dom.Element,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  css : String?,
  viewport_mode : @UiHostCore.WebViewportMode,
  hydrate : Bool,
  state_script_id : String,
  initial_url : String?,
  hydrated_state : @json.Json?,
  restore : Bool,
  intercept_links : Bool,
  sync_head : Bool,
  scroll_restoration : Bool,
  graph : @Reactive.Graph?,
  device_hub : @UiNative.DeviceHub?,
  motion : Bool,
  plugins : @UiNativePlugins.PluginBundle[Int32]?,
  caps : @CapSession.CapSession?,
  close_caps_on_dispose : Bool,
  schedule_main : ((() -> Unit) -> Unit)?,
  setup : ((@HostDom.DomNativeSurface) -> Unit)?,
  setup_session : ((@HostDom.DomNativeSurface, @UiHost.UiHostSession[Int32]) -> Unit)?,
) -> (
  @HostDom.DomNativeSurface,
  @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
) {
  let prepared : @UiNativePlugins.PreparedMount[
    @HostDom.DomNativeSurface,
    Props,
    Model,
    Msg,
    @Ui.NoEnv,
  ] = match
    @UiNativePlugins.try_prepare_mount(plugins, caps, comp, skip_existing=false) {
    Ok(p) => p
    Err(err) => abort("PluginBundle::try_prepare_mount failed: \{err}")
  }
  let eff_state = match hydrated_state {
    Some(_) => hydrated_state
    None =>
      if hydrate {
        decode_hydration_script_state(doc, state_script_id)
      } else {
        None
      }
  }
  let eff_url = match initial_url {
    Some(u) => u
    None => safe_browser_url("/")
  }
  let surface = @HostDom.DomNativeSurface::new_css_native(
    doc,
    container,
    css?,
    viewport_mode~,
  )
  let hub = ensure_device_hub(surface, device_hub)
  if motion {
    ignore(@HostMotionDom.DomMotion::attach(surface))
  }
  match setup {
    Some(f) => f(surface)
    None => ()
  }
  let host_ops = surface.host_ops_css_native()
  let session = @UiHost.UiHostSession::new_css_native(host_ops, device=hub)
  prepared.install_views(surface, session)
  if setup_session is Some(cb) {
    cb(surface, session)
  }
  let initial_dark = hub.state().color_scheme is Dark
  let initial_window_active = hub.window_active()
  match
    prepared.finalize_kit_env(
      session,
      dark=initial_dark,
      window_active=initial_window_active,
    ) {
    Ok(_) => ()
    Err(err) => abort("PluginBundle::finalize_kit_env failed: \{err}")
  }
  let browser : NativeBrowserCallbacks[Model, Msg] = create_browser_integration(
    doc,
    container,
    intercept_links~,
    sync_head~,
    scroll_restoration~,
  )
  let do_mount = fn() {
    @UiNativeReconciler.mount_into_session(
      session,
      session.root_node(),
      prepared.comp(),
      props,
      schedule_flush=host_ops.schedule_flush,
      initial_url=eff_url,
      hydrated_state?=eff_state,
      graph?,
      auto_flush=true,
      owns_session=true,
      restore~,
      on_host_effect=browser.on_host_effect,
      on_runtime=browser.on_runtime,
      on_flush=browser.on_flush,
      on_dispose=browser.on_dispose,
    )
  }
  let should_hydrate = hydrate && has_ssr_element_children(container)
  let mounted : @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg] = if should_hydrate {
    let mounted_box : Ref[
      @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]?,
    ] = Ref(None)
    surface.hydrate(fn() {
      let m = do_mount()
      m.session().flush()
      mounted_box.val = Some(m)
    })
    match mounted_box.val {
      Some(m) => m
      None => abort("UiNativeDom::hydrate_or_mount failed to initialize root")
    }
  } else {
    do_mount()
  }
  (browser.bind_root)(mounted)
  finalize_mounted_root(
    surface, mounted, prepared, hub, caps, close_caps_on_dispose, schedule_main,
  )
}

///|
/// Mount `@Ui.UiComp` in CSS-Native browser mode (`DomNativeSurface::new_css_native` +
/// `UiHostSession::new_css_native`), auto-attaching `HostDeviceHub`, `BrowserRouter`,
/// and incremental `<head>` synchronization while allowing `moonc` DCE of `@Taffy`
/// and `@FabricStyle`.
pub fn[Props, Model, Msg] mount_css_native(
  doc : @Dom.Document,
  container : @Dom.Element,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  css? : String,
  viewport_mode~ : @UiHostCore.WebViewportMode = AppShell,
  initial_url? : String,
  hydrated_state? : @json.Json,
  restore~ : Bool = true,
  intercept_links~ : Bool = true,
  sync_head~ : Bool = true,
  scroll_restoration~ : Bool = true,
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
  mount_css_native_impl(
    doc, container, comp, props, css, viewport_mode, false, "opraying-ui-state",
    initial_url, hydrated_state, restore, intercept_links, sync_head, scroll_restoration,
    graph, device_hub, motion, plugins, caps, close_caps_on_dispose, schedule_main,
    setup, setup_session,
  )
}

///|
/// Hydrate pre-rendered SSR markup inside `container` (loading JSON state from
/// `<script id=state_script_id>` when present) and bind browser listeners in CSS-Native mode,
/// falling back gracefully to a clean CSS-Native mount when `container` is empty.
pub fn[Props, Model, Msg] hydrate_or_mount(
  doc : @Dom.Document,
  container : @Dom.Element,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  css? : String,
  viewport_mode~ : @UiHostCore.WebViewportMode = Document,
  state_script_id~ : String = "opraying-ui-state",
  initial_url? : String,
  hydrated_state? : @json.Json,
  restore~ : Bool = true,
  intercept_links~ : Bool = true,
  sync_head~ : Bool = true,
  scroll_restoration~ : Bool = true,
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
  mount_css_native_impl(
    doc, container, comp, props, css, viewport_mode, true, state_script_id, initial_url,
    hydrated_state, restore, intercept_links, sync_head, scroll_restoration, graph,
    device_hub, motion, plugins, caps, close_caps_on_dispose, schedule_main, setup,
    setup_session,
  )
}

///|
/// Lightweight CSS-Native hydration entrypoint (`DomNativeSurface::new_css_native` +
/// `UiHostSession::new_css_native`) that omits `UiNativePlugins`, `UiNativeCaps`, and
/// `HostMotionDom` so `moonc` DCE eliminates `TailwindMerge`, `UiKit*`, and `Motion*`
/// from small web apps and interactive islands.
pub fn[Props, Model, Msg] hydrate_css_native(
  doc : @Dom.Document,
  container : @Dom.Element,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  css? : String,
  viewport_mode~ : @UiHostCore.WebViewportMode = Document,
  state_script_id~ : String = "opraying-ui-state",
  initial_url? : String,
  hydrated_state? : @json.Json,
  restore~ : Bool = true,
  intercept_links~ : Bool = true,
  sync_head~ : Bool = true,
  scroll_restoration~ : Bool = true,
  graph? : @Reactive.Graph,
  device_hub? : @UiNative.DeviceHub,
  setup? : (@HostDom.DomNativeSurface) -> Unit,
  setup_session? : (@HostDom.DomNativeSurface, @UiHost.UiHostSession[Int32]) -> Unit,
) -> (
  @HostDom.DomNativeSurface,
  @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
) {
  let eff_state = match hydrated_state {
    Some(_) => hydrated_state
    None => decode_hydration_script_state(doc, state_script_id)
  }
  let eff_url = match initial_url {
    Some(u) => u
    None => safe_browser_url("/")
  }
  let surface = @HostDom.DomNativeSurface::new_css_native(
    doc,
    container,
    css?,
    viewport_mode~,
  )
  let hub = ensure_device_hub(surface, device_hub)
  match setup {
    Some(f) => f(surface)
    None => ()
  }
  let host_ops = surface.host_ops_css_native()
  let session = @UiHost.UiHostSession::new_css_native(host_ops, device=hub)
  if setup_session is Some(cb) {
    cb(surface, session)
  }
  let browser : NativeBrowserCallbacks[Model, Msg] = create_browser_integration(
    doc,
    container,
    intercept_links~,
    sync_head~,
    scroll_restoration~,
  )
  let do_mount = fn() {
    @UiNativeReconciler.mount_into_session(
      session,
      session.root_node(),
      comp,
      props,
      schedule_flush=host_ops.schedule_flush,
      initial_url=eff_url,
      hydrated_state?=eff_state,
      graph?,
      auto_flush=true,
      owns_session=true,
      restore~,
      on_host_effect=browser.on_host_effect,
      on_runtime=browser.on_runtime,
      on_flush=browser.on_flush,
      on_dispose=browser.on_dispose,
    )
  }
  let mounted : @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg] = if has_ssr_element_children(
      container,
    ) {
    let mounted_box : Ref[
      @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]?,
    ] = Ref(None)
    surface.hydrate(fn() {
      let m = do_mount()
      m.session().flush()
      mounted_box.val = Some(m)
    })
    match mounted_box.val {
      Some(m) => m
      None => abort("UiNativeDom::hydrate_css_native failed to initialize root")
    }
  } else {
    do_mount()
  }
  (browser.bind_root)(mounted)
  (surface, mounted)
}

///|
/// Register a native (`Realization::System`) custom view implementation under
/// `name` on this `DomNativeSurface`.
pub fn define_native_component(
  surface : @HostDom.DomNativeSurface,
  name : String,
  spec : @UiHostCore.HostCustomViewSpec[Int32],
) -> Unit {
  surface.define_view(name, spec)
}

///|
/// macOS AppKit DevTools adapters (`AppKitServeFrameSource`, IOSurface preview
/// publisher helper, and `start_appkit_devtools` / `start_appkit_host_devtools`)
/// over `UiNativeDevtools` & `HostAppKit`.

///|
pub struct AppKitServeFrameSource {
  inner : @devtools.FnServeFrameSource
}

///|
pub fn AppKitServeFrameSource::new(
  surface : @HostAppKit.AppKitSurface,
) -> AppKitServeFrameSource {
  {
    inner: @devtools.FnServeFrameSource::new(
      capture_rgba=fn() { surface.capture_frame_rgba() },
      capture_png=fn() { surface.capture_frame_png() },
    ),
  }
}

///|
pub impl @devtools.ServeFrameSource for AppKitServeFrameSource with fn present(
  self,
) {
  @devtools.ServeFrameSource::present(self.inner)
}

///|
pub impl @devtools.ServeFrameSource for AppKitServeFrameSource with fn capture(
  self,
  target,
  format,
) {
  @devtools.ServeFrameSource::capture(self.inner, target, format)
}

///|
pub fn appkit_publish_surface_callback(
  iosurface_pub : @HostAppKit.AppKitIOSurfacePublisher,
) -> (Int32, Int32, Double, Bytes) -> @devtools.DevtoolsSurfaceFrame? {
  fn(w, h, scale, rgba) {
    match iosurface_pub.publish_rgba8(w, h, rgba) {
      Some(sid) =>
        Some({
          surface_id: sid,
          pixel_width: w,
          pixel_height: h,
          scale,
          seed: iosurface_pub.seed(),
        })
      None => None
    }
  }
}

///|
fn make_iosurface_cleanup(
  iosurface_pub : @HostAppKit.AppKitIOSurfacePublisher,
  on_close : (() -> Unit)?,
) -> () -> Unit {
  let disposed = Ref(false)
  fn() {
    if disposed.val {
      return
    }
    disposed.val = true
    iosurface_pub.dispose()
    match on_close {
      Some(f) => f()
      None => ()
    }
  }
}

///|
/// Start a full `UiNativeDevtools` WebSocket host bound to a macOS
/// `AppKitSurface` + `MountedNativeRoot` (frame capture, IOSurface preview
/// publishing, Effect UI tree/timeline/time-travel, and clean disposal).
pub fn[Model, Msg] start_appkit_devtools(
  surface : @HostAppKit.AppKitSurface,
  root : @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
  host~ : String = "127.0.0.1",
  port~ : Int32 = @UiNativeDevtools.default_port,
  app_id~ : String,
  app_name~ : String,
  target~ : String = "primary",
  contract_fingerprint~ : String = "",
  surface_throttle_ms~ : Double = 200.0,
  announce~ : Bool = true,
  on_env_override~ : ((@devtools.DevtoolsEnvState) -> Bool)? = None,
  work_meter~ : @Fabric.WorkMeter? = None,
  graph~ : @Reactive.Graph? = None,
  causal~ : @Reactive.CausalRing? = None,
  enable_effect_ui~ : Bool = true,
  auto_notify_flush~ : Bool = false,
  now_ms~ : Double = 0.0,
  now_ms_fn~ : (() -> Double)? = None,
  on_close~ : (() -> Unit)? = None,
) -> Result[@UiNativeDevtools.UiNativeDevtools[Int32], String] {
  let iosurface_pub = @HostAppKit.AppKitIOSurfacePublisher::new()
  let cleanup = make_iosurface_cleanup(iosurface_pub, on_close)
  let sf = AppKitServeFrameSource::new(surface)
  @UiNativeDevtools.UiNativeDevtools::start(
    root,
    host~,
    port~,
    app_id~,
    app_name~,
    platform="macos",
    target~,
    contract_fingerprint~,
    serve_frames=Some(sf),
    capture_rgba=Some(fn() { surface.capture_frame_rgba() }),
    publish_surface=Some(appkit_publish_surface_callback(iosurface_pub)),
    surface_throttle_ms~,
    announce~,
    on_env_override~,
    work_meter~,
    graph~,
    causal~,
    enable_effect_ui~,
    auto_notify_flush~,
    now_ms~,
    now_ms_fn~,
    on_close=Some(cleanup),
  )
}

///|
/// Start a `DevtoolsWsHost` bound to a raw `UiHostSession[Int32]` and macOS
/// `AppKitSurface` (for Mode-1/Mode-2 or non-reconciler callers). Returns
/// `(host, cleanup)` so the caller can dispose the `AppKitIOSurfacePublisher`.
pub fn start_appkit_host_devtools(
  surface : @HostAppKit.AppKitSurface,
  session : @UiHost.UiHostSession[Int32],
  host~ : String = "127.0.0.1",
  port~ : Int32 = @UiNativeDevtools.default_port,
  app_id~ : String,
  app_name~ : String,
  target~ : String = "primary",
  contract_fingerprint~ : String = "",
  surface_throttle_ms~ : Double = 200.0,
  announce~ : Bool = true,
  on_env_override~ : ((@devtools.DevtoolsEnvState) -> Bool)? = None,
  work_meter~ : @Fabric.WorkMeter? = None,
  graph~ : @Reactive.Graph? = None,
  causal~ : @Reactive.CausalRing? = None,
  now_ms~ : Double = 0.0,
  on_close~ : (() -> Unit)? = None,
) -> Result[(@devtools.DevtoolsWsHost[Int32], () -> Unit), String] {
  let iosurface_pub = @HostAppKit.AppKitIOSurfacePublisher::new()
  let cleanup = make_iosurface_cleanup(iosurface_pub, on_close)
  let sf = AppKitServeFrameSource::new(surface)
  match
    @devtools.DevtoolsWsHost::start(
      session,
      host~,
      port~,
      app_id~,
      app_name~,
      platform="macos",
      target~,
      contract_fingerprint~,
      serve_frames=Some(sf),
      capture_rgba=Some(fn() { surface.capture_frame_rgba() }),
      publish_surface=Some(appkit_publish_surface_callback(iosurface_pub)),
      surface_throttle_ms~,
      announce~,
      on_env_override~,
      work_meter~,
      graph~,
      causal~,
      now_ms~,
    ) {
    Ok(ws_host) =>
      Ok(
        (
          ws_host,
          fn() {
            ws_host.close()
            cleanup()
          },
        ),
      )
    Err(e) => {
      cleanup()
      Err(e)
    }
  }
}

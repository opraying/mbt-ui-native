///|
/// Pure-native Android entry point for the Kestrel Travel Notebook.
/// Mounts the shared `@app.notebook_app()` directly onto `@AndroidApp.Activity`
/// via `UiAndroid` (`AndroidSurface::mount_activity`) + `UiNativeReconciler`
/// — ZERO WebView, ZERO JavaScript engine!

///|
let active_surface : @ref.Ref[@UiAndroid.AndroidSurface?] = @ref.Ref(None)

///|
let active_root : @ref.Ref[
  @UiNativeReconciler.MountedNativeRoot[
    Int32,
    @app.NotebookModel,
    @app.NotebookMsg,
  ]?,
] = @ref.Ref(None)

///|
let device_hub : @UiNative.DeviceHub = @UiNative.DeviceHub::new()

///|
fn on_activity_create(activity : @AndroidApp.Activity) -> Unit {
  let (surface, root) = @UiAndroid.AndroidSurface::mount_activity(
    activity,
    @app.notebook_app(),
    (),
    device_hub~,
  )
  active_surface.val = Some(surface)
  active_root.val = Some(root)
}

///|
fn on_activity_resume(_activity : @AndroidApp.Activity) -> Unit {
  match active_surface.val {
    Some(surface) => surface.on_resume()
    None => ()
  }
}

///|
fn on_activity_pause(_activity : @AndroidApp.Activity) -> Unit {
  match active_surface.val {
    Some(surface) => surface.on_pause()
    None => ()
  }
}

///|
fn on_activity_stop(_activity : @AndroidApp.Activity) -> Unit {
  match active_surface.val {
    Some(surface) => surface.on_stop()
    None => ()
  }
}

///|
fn on_activity_destroy(_activity : @AndroidApp.Activity) -> Unit {
  match active_root.val {
    Some(root) => root.dispose()
    None => ()
  }
  match active_surface.val {
    Some(surface) => surface.close()
    None => ()
  }
  active_root.val = None
  active_surface.val = None
}

///|
fn init {
  @AndroidApp.run_app(
    on_create=on_activity_create,
    on_resume=on_activity_resume,
    on_pause=on_activity_pause,
    on_stop=on_activity_stop,
    on_destroy=on_activity_destroy,
  )
}

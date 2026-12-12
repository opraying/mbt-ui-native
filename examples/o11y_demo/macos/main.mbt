///|
/// Pure-native macOS entry point for the O11y demo: mounts the chart app onto
/// a vibrant `NSWindow` via `UiAppKit` + `UiNativeReconciler`, registering
/// the canonical HDB1 canvas view (`ui:custom:canvas`) on the session.

///|
fn main {
  let app = @AppKit.ns_app()
  ignore(
    app.set_activation_policy(@AppKit.NSApplicationActivationPolicy::regular()),
  )

  let window = @UiAppKit.make_vibrant_window(
    title="opraying/o11y gallery (HDB1)",
    width=960.0,
    height=1060.0,
    min_width=720.0,
    min_height=420.0,
  )
  let (surface, root) = @UiAppKit.mount_window(
    window,
    @app.o11y_demo_app(),
    (),
    setup_session=fn(surface, sess) {
      @UiAppKit.register_canvas_view(surface, sess)
    },
  )

  let app_del = @AppKit.app_delegate(
    should_terminate_after_last_window_closed=fn(_) { true },
    on_will_terminate=fn(_) {
      root.dispose()
      surface.close()
    },
  )
  match app_del {
    Some(del) =>
      app.set_delegate(
        Some(@AppKit.NSApplicationDelegate::from_object(del.as_object())),
      )
    None => ()
  }

  window.make_key_and_order_front()
  app.activate()
  app.run()
  ignore(app_del)
}

///|
test "Pure Native MoonBit UiComp mounts WKWebView and AVPlayerLayer video plugins together" {
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "NativeMediaDemo",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_ctx, _model) {
      @UiNative.vstack(spacing=8.0, [
        @UiNative.custom_view(
          "webview",
          width=240.0,
          height=160.0,
          testid="web",
        ),
        @UiNative.custom_view("video", width=240.0, height=135.0, testid="vid"),
      ])
    },
  )
  let surface = @UiAppKit.AppKitSurface::new_headless(width=300.0, height=320.0)
  let events : Array[String] = []
  let root = @UiNativeReconciler.mount_root_host(
    surface.raw().host_ops(),
    comp,
    (),
    setup_session=fn(sess) {
      surface.register_default_plugins(sess)
      let _ = sess.add_global_event_sink(fn(id, ev) {
        match ev {
          Custom(name, _) => events.push("\{id}:\{name}")
          _ => ()
        }
      })
    },
  )
  root.relayout()

  let web_id = surface.node_by_testid("web").unwrap()
  let vid_id = surface.node_by_testid("vid").unwrap()
  let sess = root.session()

  assert_true(events.contains("\{web_id}:ready"))
  assert_eq(
    sess.run_op("load_html", target_id=web_id, arg=Str("<h1>Native</h1>")),
    Ok(Bool(true)),
  )
  match sess.run_op("webview:info") {
    Ok(Str(s)) => {
      assert_true(s.contains("appkit-webkit"))
      assert_true(s.contains("\"nodes\":1"))
    }
    _ => fail("expected webview:info")
  }

  assert_eq(
    sess.run_op(
      "set_src",
      target_id=vid_id,
      arg=Str("https://example.com/demo.mp4"),
    ),
    Ok(Str("https://example.com/demo.mp4")),
  )
  assert_eq(sess.run_op("play", target_id=vid_id), Ok(Bool(true)))
  assert_eq(sess.run_op("seek", target_id=vid_id, arg=Num(1.25)), Ok(Num(1.25)))
  match sess.run_op("video:info") {
    Ok(Str(s)) => {
      assert_true(s.contains("appkit-avfoundation"))
      assert_true(s.contains("\"nodes\":1"))
    }
    _ => fail("expected video:info")
  }
  assert_true(events.contains("\{vid_id}:ready"))
  assert_true(events.contains("\{vid_id}:state"))

  root.dispose()
  surface.close()
}

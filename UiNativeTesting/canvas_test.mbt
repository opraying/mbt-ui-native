///|
test "Pure Native MoonBit custom canvas works across Native+JS via UiNativeTesting" {
  let events : Array[String] = []
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "CanvasSmoke",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_ctx, _) {
      @UiNative.custom_view(
        "canvas",
        width=40.0,
        height=40.0,
        testid="mock-canvas",
      )
    },
  )
  let (host, root) = @UiNativeTesting.mount_root(
    comp,
    (),
    viewport_w=100.0,
    viewport_h=100.0,
    setup_session=fn(h, sess) {
      h.register_canvas_view(sess)
      let _ = sess.add_global_event_sink(fn(id, ev) {
        match ev {
          Custom(name, _) => events.push("\{id}:\{name}")
          _ => ()
        }
      })
    },
  )
  let canvas_id = host.node_by_testid("mock-canvas").unwrap()
  let b = @UiCanvas.DrawBatchBuilder::new()
  b.fill_rect(0.0, 0.0, 40.0, 40.0, 0.0, 1.0, 0.0, a=1.0)
  assert_eq(
    root
    .session()
    .run_op("set_batch", target_id=canvas_id, arg=Bytes(b.to_bytes())),
    Ok(Num(1.0)),
  )
  let rgba = match root.session().run_op("readback_rgba", target_id=canvas_id) {
    Ok(Bytes(bs)) => bs
    _ => fail("expected mock readback_rgba")
  }
  assert_eq(rgba.length(), 40 * 40 * 4)
  assert_eq(rgba[1].to_int(), 255)
  assert_true(events.contains("\{canvas_id}:rendered"))
  root.dispose()
}

///|
test "Pure Native MoonBit register_default_plugins mounts canvas + gpu together across Native+JS" {
  let events : Array[String] = []
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "PluginsSmoke",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_ctx, _) {
      @UiNative.vstack(spacing=4.0, [
        @UiNative.custom_view("canvas", width=40.0, height=40.0, testid="c2d"),
        @UiNative.custom_view("gpu", width=160.0, height=90.0, testid="gpu"),
      ])
    },
  )
  let (host, root) = @UiNativeTesting.mount_root(
    comp,
    (),
    viewport_w=200.0,
    viewport_h=200.0,
    setup_session=fn(h, sess) {
      h.register_default_plugins(sess)
      let _ = sess.add_global_event_sink(fn(id, ev) {
        match ev {
          Custom(name, _) => events.push("\{id}:\{name}")
          _ => ()
        }
      })
    },
  )
  let gpu_id = host.node_by_testid("gpu").unwrap()
  assert_true(events.contains("\{gpu_id}:ready"))
  assert_true(events.contains("\{gpu_id}:resize"))
  match root.session().run_op("gpu:info") {
    Ok(Str(s)) => assert_true(s.contains("testing-gpu"))
    _ => fail("expected testing gpu:info")
  }
  assert_eq(
    root.session().run_op("configure", target_id=gpu_id, arg=Str("rgba8unorm")),
    Ok(Str("rgba8unorm")),
  )
  root.dispose()
}

///|
test "Pure Native MoonBit register_default_plugins mounts all 4 plugins together across Native+JS" {
  let events : Array[String] = []
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "FourPluginsSmoke",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_ctx, _) {
      @UiNative.vstack(spacing=4.0, [
        @UiNative.custom_view("canvas", width=32.0, height=32.0, testid="c2d"),
        @UiNative.custom_view("gpu", width=64.0, height=48.0, testid="gpu"),
        @UiNative.custom_view("webview", width=160.0, height=90.0, testid="web"),
        @UiNative.custom_view("video", width=160.0, height=90.0, testid="vid"),
      ])
    },
  )
  let (host, root) = @UiNativeTesting.mount_root(
    comp,
    (),
    viewport_w=200.0,
    viewport_h=320.0,
    setup_session=fn(h, sess) {
      h.register_default_plugins(sess)
      let _ = sess.add_global_event_sink(fn(id, ev) {
        match ev {
          Custom(name, _) => events.push("\{id}:\{name}")
          _ => ()
        }
      })
    },
  )
  let web_id = host.node_by_testid("web").unwrap()
  let vid_id = host.node_by_testid("vid").unwrap()
  let sess = root.session()
  assert_true(events.contains("\{web_id}:ready"))
  assert_eq(
    sess.run_op("load_html", target_id=web_id, arg=Str("<b>ok</b>")),
    Ok(Bool(true)),
  )
  assert_eq(
    sess.run_op(
      "set_src",
      target_id=vid_id,
      arg=Str("https://example.com/v.mp4"),
    ),
    Ok(Str("https://example.com/v.mp4")),
  )
  assert_eq(sess.run_op("play", target_id=vid_id), Ok(Bool(true)))
  match sess.run_op("webview:info") {
    Ok(Str(s)) => assert_true(s.contains("testing-webview"))
    _ => fail("expected testing webview:info")
  }
  match sess.run_op("video:info") {
    Ok(Str(s)) => assert_true(s.contains("testing-video"))
    _ => fail("expected testing video:info")
  }
  root.dispose()
}

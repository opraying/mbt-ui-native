///|
test "Pure Native MoonBit UiComp stacks custom canvas and CAMetalLayer gpu plugins side by side" {
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "NativeCanvasAndGpuDemo",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_ctx, _model) {
      @UiNative.vstack(spacing=8.0, [
        @UiNative.custom_view(
          "canvas",
          width=100.0,
          height=60.0,
          testid="paint",
        ),
        @UiNative.custom_view(
          "gpu",
          width=180.0,
          height=120.0,
          testid="metal",
        ),
      ])
    },
  )
  let surface = @UiAppKit.AppKitSurface::new_headless(
    width=300.0,
    height=300.0,
  )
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

  let canvas_id = surface.node_by_testid("paint").unwrap()
  let gpu_id = surface.node_by_testid("metal").unwrap()
  let sess = root.session()

  let batch = @UiCanvas.DrawBatchBuilder::new()
  batch.fill_rect(0.0, 0.0, 100.0, 60.0, 0.2, 0.8, 0.3, a=1.0)
  assert_true(
    sess.run_op("set_batch", target_id=canvas_id, arg=Bytes(batch.to_bytes()))
    is Ok(Num(_)),
  )

  match sess.run_op("gpu:info") {
    Ok(Str(s)) => {
      assert_true(s.contains("appkit-metal"))
      assert_true(s.contains("\"nodes\":1"))
    }
    _ => fail("expected gpu:info")
  }
  match sess.run_op("surface_info", target_id=gpu_id) {
    Ok(Str(s)) => {
      assert_true(s.contains("\"pixelWidth\":180"))
      assert_true(s.contains("\"pixelHeight\":120"))
    }
    _ => fail("expected surface_info")
  }
  assert_true(events.contains("\{canvas_id}:rendered"))
  assert_true(events.contains("\{gpu_id}:ready"))
  assert_true(events.contains("\{gpu_id}:resize"))

  root.dispose()
  surface.close()
}

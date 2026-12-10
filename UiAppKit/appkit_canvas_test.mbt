///|
test "Pure Native MoonBit UiComp mounts custom canvas on AppKit CoreGraphics" {
  let comp : @Ui.UiComp[Unit, Int32, Int32, @Ui.NoEnv] = @Ui.UiComp::make(
    "NativeCanvasDemo",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, msg) { ctx.set(ctx.model() + msg) },
    view=fn(_ctx, _model) {
      @UiNative.vstack(spacing=8.0, [
        @UiNative.custom_view(
          "canvas",
          width=120.0,
          height=80.0,
          testid="paint",
        ),
      ])
    },
  )
  let surface = @UiAppKit.AppKitSurface::new_headless(width=200.0, height=150.0)
  let rendered : Array[String] = []
  let root = @UiNativeReconciler.mount_root_host(
    surface.raw().host_ops(),
    comp,
    (),
    setup_session=fn(sess) {
      surface.register_canvas_view(sess)
      let _ = sess.add_global_event_sink(fn(id, ev) {
        match ev {
          Custom(name, _) => rendered.push("\{id}:\{name}")
          _ => ()
        }
      })
    },
  )
  root.relayout()

  let canvas_host_id = surface.node_by_testid("paint").unwrap()
  let batch = @UiCanvas.DrawBatchBuilder::new()
  batch.fill_rect(0.0, 0.0, 120.0, 80.0, 0.1, 0.15, 0.85, a=1.0)
  batch.fill_circle(60.0, 40.0, 18.0, 0.95, 0.1, 0.1, a=1.0)

  let sess = root.session()
  assert_true(
    sess.run_op(
      "set_batch",
      target_id=canvas_host_id,
      arg=Bytes(batch.to_bytes()),
    )
    is Ok(Num(_)),
  )
  let rgba = match sess.run_op("readback_rgba", target_id=canvas_host_id) {
    Ok(Bytes(bs)) => bs
    _ => fail("expected RGBA readback from AppKit canvas")
  }
  assert_eq(rgba.length(), 120 * 80 * 4)
  let c_off = (40 * 120 + 60) * 4
  assert_true(rgba[c_off].to_int() > 200 && rgba[c_off + 2].to_int() < 50)
  assert_true(rendered.contains("\{canvas_host_id}:rendered"))

  root.dispose()
  surface.close()
}

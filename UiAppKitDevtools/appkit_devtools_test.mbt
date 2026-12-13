///|
priv struct AppKitDtModel {
  clicks : Int32
}

///|
priv enum AppKitDtMsg {
  Tap
}

///|
fn make_appkit_dt_comp() -> @Ui.UiComp[
  Unit,
  AppKitDtModel,
  AppKitDtMsg,
  @Ui.NoEnv,
] {
  @Ui.UiComp::make(
    "AppKitDtRoot",
    init=fn(ctx) { ctx.set({ clicks: 0, }) },
    update=fn(ctx, msg) {
      match msg {
        Tap => ctx.set({ clicks: ctx.model().clicks + 1, })
      }
    },
    view=fn(_ctx, m) {
      @UiNative.vstack(class="w-full h-full p-4", testid="ak-dt-root", [
        @UiNative.label("Clicks: \{m.clicks}", testid="ak-dt-lbl"),
      ])
    },
  )
}

///|
test "start_appkit_devtools attaches frame source and IOSurface publisher on headless AppKitSurface" {
  let surface = @HostAppKit.AppKitSurface::new_headless(
    width=480.0,
    height=320.0,
  )
  let root = @UiNativeReconciler.mount_root_host(
    surface.host_ops(),
    make_appkit_dt_comp(),
    (),
  )
  let closed = Ref(0)
  let dt = match
    @UiAppKitDevtools.start_appkit_devtools(
      surface,
      root,
      port=0,
      app_id="dev.opraying.ui-appkit-devtools.test",
      app_name="UiAppKitDevtoolsTest",
      announce=false,
      on_close=Some(fn() { closed.val += 1 }),
    ) {
    Ok(d) => d
    Err(e) => abort("start_appkit_devtools failed: " + e)
  }
  assert_true(dt.bound_port() > 0)
  root.send(Tap)
  root.flush()
  dt.on_flush(now_ms=16.0)
  ignore(dt.poll(now_ms=32.0))
  dt.close()
  assert_eq(closed.val, 1)
  root.dispose()
  surface.close()
}

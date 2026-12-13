///|
test "UiNativeDevtools::start binds loopback WS server, handles flush/poll, and closes once" {
  let (_host, root) = @UiNativeTesting.mount_root(make_test_comp(), ())
  let closed = Ref(0)
  let dt = match
    @UiNativeDevtools.UiNativeDevtools::start(
      root,
      port=0,
      app_id="dev.opraying.ui-native.test",
      app_name="UiNativeDevtoolsTest",
      platform="test",
      announce=false,
      auto_notify_flush=true,
      on_close=Some(fn() { closed.val += 1 }),
    ) {
    Ok(d) => d
    Err(e) => abort("UiNativeDevtools::start failed: " + e)
  }
  assert_true(dt.bound_port() > 0)
  root.send(Inc)
  root.flush()
  dt.on_flush(now_ms=16.0)
  ignore(dt.poll(now_ms=32.0))
  dt.close()
  dt.close()
  assert_eq(closed.val, 1)
  root.dispose()
}

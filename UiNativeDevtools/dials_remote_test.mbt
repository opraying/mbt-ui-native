///|
/// Full remote-tuning loop: an app serves its Dials store through
/// `UiNativeDevtools`; a separate console mounts `dials_panel()` over
/// `remote_dials_source` and edits the app's values through native controls.

///|
test "console dials_panel tunes a running app over the devtools socket" {
  let (_app_host, app_root) = @UiNativeTesting.mount_root(make_test_comp(), ())
  let store = @dials.DialStore::new()
  let h = store.register(
    @dials.panel("scene", "Scene", [
      @dials.slider("speed", 1.0, min=0.0, max=4.0, step=0.25),
      @dials.toggle("paused", false),
    ]),
  )
  let dt = @UiNativeDevtools.UiNativeDevtools::start(
    app_root,
    port=0,
    app_id="dev.opraying.dials.remote",
    app_name="DialsRemote",
    platform="test",
    announce=false,
    dials=Some(store),
  ).unwrap()
  let client = @devtools.DevtoolsDialsClient::connect(
    port=dt.bound_port(),
    client_name="console",
  ).unwrap()
  let (console, console_root) = @UiNativeTesting.mount_root(
    @UiNativeDials.dials_panel(),
    @UiNativeDials.DialsProps::new(
      @UiNativeDevtools.remote_dials_source(client),
      title="Remote",
    ),
  )
  let pump = fn(until : () -> Bool) -> Bool {
    let mut spins = 0
    while !until() && spins < 400 {
      ignore(dt.poll(now_ms=spins.to_double()))
      ignore(client.poll())
      console_root.flush()
      spins += 1
    }
    until()
  }
  assert_true(
    pump(fn() { console.node_by_testid("dial:scene/speed") is Some(_) }),
  )
  assert_true(console.node_by_testid("dials-remote") is Some(_))
  // console slider -> app store
  console.change_num(console.node_by_testid("dial:scene/speed").unwrap(), 3.0)
  assert_true(pump(fn() { h.num("speed") == 3.0 }))
  console.toggle_bool(
    console.node_by_testid("dial:scene/paused").unwrap(),
    true,
  )
  assert_true(pump(fn() { h.bool("paused") }))
  // app-side change -> console view
  ignore(h.set_num("speed", 0.5))
  assert_true(
    pump(fn() {
      match console.node_by_testid("dial:scene/speed:value") {
        Some(n) => console.text_of(n) == "0.50"
        None => false
      }
    }),
  )
  console_root.dispose()
  client.close()
  dt.close()
  app_root.dispose()
}

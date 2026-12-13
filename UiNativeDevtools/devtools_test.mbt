///|
#derive(ToJson, FromJson)
priv struct TestModel {
  count : Int32
}

///|
priv enum TestMsg {
  Inc
}

///|
fn make_test_comp() -> @Ui.UiComp[Unit, TestModel, TestMsg, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "DevtoolsCounter",
    init=fn(ctx) { ctx.set({ count: 0, }) },
    update=fn(ctx, msg) {
      match msg {
        Inc => ctx.set({ count: ctx.model().count + 1, })
      }
    },
    view=fn(_ctx, m) {
      @UiNative.vstack(testid="counter-root", [
        @UiNative.label("Count: \{m.count}", testid="counter-lbl"),
      ])
    },
    model_codec=@Ui.Codec::json(),
  )
}

///|
test "requested_port parses CLI flags and env vars" {
  let args = ["app", "--devtools-ws=9555"]
  assert_eq(
    @UiNativeDevtools.requested_port(args[:], fn(_) { None }),
    Some(9555),
  )
  assert_eq(
    @UiNativeDevtools.requested_port(([] : Array[String])[:], fn(_) { None }),
    None,
  )
}

///|
test "effect_ui_snapshots, timeline entries, and time-travel restore work on MountedNativeRoot" {
  let (_host, root) = @UiNativeTesting.mount_root(make_test_comp(), ())
  let rec = @UiNativeDevtools.EffectUiRecorder::new()
  let snaps0 = @UiNativeDevtools.effect_ui_snapshots(root)
  assert_true(snaps0.length() >= 1)
  let entries0 = @UiNativeDevtools.effect_ui_entries(root, rec)
  let base_len = entries0.length()

  root.send(Inc)
  root.flush()
  root.send(Inc)
  root.flush()
  assert_eq(root.model().count, 2)

  let entries1 = @UiNativeDevtools.effect_ui_entries(root, rec)
  assert_true(entries1.length() >= base_len + 2)
  assert_true(@UiNativeDevtools.effect_ui_restore(root, rec, base_len + 1))
  assert_false(@UiNativeDevtools.effect_ui_restore(root, rec, 999999))
  assert_eq(root.model().count, 1)
  root.dispose()
}

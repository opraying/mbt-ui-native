///|
/// Tests for the Component Authoring §5.4 slice: `define_native_component`
/// registration plus the System `Switch` spec (`Custom("switch")` backed by
/// a real `NSSwitch`), following the extended-views test style
/// (`appkit_extended_views_test.mbt`, headless surface).

///|
priv struct SwitchSystemModel {
  on : Bool
  disabled : Bool
}

///|
priv enum SwitchSystemMsg {
  Changed(Bool)
  SetDisabled(Bool)
}

///|
test "P1 §5.4: System Switch spec (Custom(\"switch\")) renders a real NSSwitch, syncs checked/title/disabled, and emits ChangeBool on click" {
  let comp : @Ui.UiComp[Unit, SwitchSystemModel, SwitchSystemMsg, @Ui.NoEnv] = @Ui.UiComp::make(
    "AppKitSwitchSystem",
    init=fn(ctx) { ctx.set({ on: true, disabled: false, }) },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        Changed(b) => ctx.set({ ..m, on: b, })
        SetDisabled(d) => ctx.set({ ..m, disabled: d, })
      }
    },
    view=fn(_ctx, m) {
      @UiNative.vstack(align=Start, spacing=6.0, [
        @Ui.ViewBuilder::make(@UiHostCore.NativeKind::Custom("switch").tag())
        .attr("data-testid", "sys-switch")
        .prop_str("testid", "sys-switch")
        .prop_bool("checked", m.on)
        .prop_str("title", "Wi-Fi")
        .bool_attr("disabled", m.disabled)
        .prop_bool("disabled", m.disabled)
        .on_checked(fn(b) { Changed(b) })
        .to_node(),
      ])
    },
  )

  let surface = @UiAppKit.AppKitSurface::new_headless(width=400.0, height=200.0)
  // Auto-registered on surface creation, like the 6 extended views.
  assert_true(surface.host_ops().custom_views.contains("switch"))
  // ...and registered under the same key through define_native_component's
  // raw surface table.
  assert_true(surface.raw().host_ops().custom_views.contains("switch"))

  let root = @UiNativeReconciler.mount_root_host(
    surface.raw().host_ops(),
    comp,
    (),
    setup_session=fn(sess) { surface.register_switch_system(sess) },
  )
  root.relayout()

  // 1. Real NSSwitch with non-zero intrinsic size, controlled state synced.
  let frame = surface.frame_by_testid("sys-switch").unwrap()
  assert_true(frame.w > 0.0 && frame.h > 0.0)
  let sw_id = surface.node_by_testid("sys-switch").unwrap()
  let sw = @AppKit.NSSwitch::from_object(
    surface.view_of(sw_id).unwrap().as_object(),
  )
  assert_eq(sw.state(), 1L)
  // Title lands on the accessibility label (NSSwitch has no visible title).
  assert_eq(
    sw.as_nsview().as_nsaccessibility().accessibility_label(),
    Some("Wi-Fi"),
  )

  // 2. Native click flips the switch and emits ChangeBool(false) to the app.
  sw.as_nscontrol().perform_click()
  assert_eq(root.model().on, false)

  // 3. run_command: get_checked reflects the click; set_checked applies the
  //    new state and emits ChangeBool(true) back to the app.
  let spec = surface.raw().host_ops().custom_views.get("switch").unwrap()
  let run_cmd = spec.run_command.unwrap()
  match run_cmd(sw_id, "get_checked", @UiHostCore.HostPropValue::Str("")) {
    Ok(@UiHostCore.HostPropValue::Bool(b)) => assert_false(b)
    other => {
      assert_true(false)
      ignore(other)
    }
  }
  match run_cmd(sw_id, "set_checked", @UiHostCore.HostPropValue::Bool(true)) {
    Ok(@UiHostCore.HostPropValue::Bool(b)) => assert_true(b)
    other => {
      assert_true(false)
      ignore(other)
    }
  }
  assert_eq(sw.state(), 1L)
  root.flush()
  assert_true(root.model().on)
  match run_cmd(sw_id, "bogus", @UiHostCore.HostPropValue::Str("")) {
    Err(_) => ()
    other => {
      assert_true(false)
      ignore(other)
    }
  }

  // 4. Disabled suppresses the emit; the controlled prop then wins on flush.
  root.send(SetDisabled(true))
  root.flush()
  sw.as_nscontrol().perform_click()
  root.flush()
  assert_true(root.model().on)
  assert_eq(sw.state(), 1L)

  // 5. Re-registration reuses the surface spec: live switch state survives
  //    and clicks keep working (no clobbered state map).
  surface.register_switch_system(root.session())
  root.send(SetDisabled(false))
  root.flush()
  assert_eq(sw.state(), 1L)
  sw.as_nscontrol().perform_click()
  assert_eq(root.model().on, false)

  root.dispose()
  surface.close()
}

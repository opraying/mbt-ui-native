///|
/// P1 gate ④ (Component Authoring Spec §8), AppKit slice: the
/// `UiKitAuthoring` builtin `Switch` mounted through
/// `UiNativeReconciler` onto a headless AppKit session.
/// - Bound to `System` (via `authoring_switch_system_env`): renders a
///   real `NSSwitch` (`Custom("switch")`), initial checked state syncs
///   from the controlled `Signal`, a native click flips the bound
///   `Signal` through `on_change`, and the env agent snapshot for
///   `Switch` is present.
/// - Bound to `Styled` (the builtin default): the same setup renders
///   the styled track/thumb tree instead — no `NSSwitch` node is
///   created even though the System spec is registered on the session.

///|
priv struct AuthoringAppModel {
  env_ref : @UiKitAuthoring.KitEnvRef
  sig : @Reactive.Signal[Bool]
  last_change : Ref[Bool?]
  change_count : Ref[Int32]
  accept : Bool
}

///|
fn make_authoring_app(
  model : AuthoringAppModel,
) -> @Ui.UiComp[Unit, AuthoringAppModel, Unit, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "AppKitAuthoringSwitchApp",
    init=fn(ctx) { ctx.set(model) },
    update=fn(ctx, _) { ctx.set(ctx.model()) },
    shares=[
      @UiKitAuthoring.kit_env_share(fn(m : AuthoringAppModel) {
        Some(m.env_ref)
      }),
    ],
    view=fn(h, model) {
      let sw = @UiKitAuthoring.switch(
        h,
        checked=model.sig,
        on_change=fn(next, _) {
          model.last_change.val = Some(next)
          model.change_count.val = model.change_count.val + 1
          if model.accept {
            ignore(model.sig.set(next))
          }
        },
        testid="authoring-switch",
      )
      h.el("ui:vstack").children([sw])
    },
  )
}

///|
test "P1 gate ④ (AppKit): Authoring Switch bound to System renders a real NSSwitch, syncs the Signal, click flips via on_change, agent snapshot present" {
  let sig = @Reactive.Signal::new(true)
  let env_ref = @UiKitAuthoring.KitEnvRef::empty()
  let model : AuthoringAppModel = {
    env_ref,
    sig,
    last_change: Ref(None),
    change_count: Ref(0),
    accept: true,
  }
  let surface = @UiAppKit.AppKitSurface::new_headless(width=400.0, height=200.0)
  let root = @UiNativeReconciler.mount_root_host(
    surface.raw().host_ops(),
    make_authoring_app(model),
    (),
    setup_session=fn(sess) {
      env_ref.set_env_before_mount(
        Some(surface.authoring_switch_system_env(sess)),
      )
    },
  )
  root.relayout()

  // The bound env is System for Switch, and the spec landed on the session.
  let env = env_ref.env().unwrap()
  assert_eq(env.binding_of("Switch"), @UiKitAuthoring.Realization::System)

  // 1. A native NSSwitch-backed node exists under the component testid
  //    (slot_el stamps no chrome since ui-kit 0.7.3; resolution to the
  //    Custom("switch") spec is by kind alone).
  let sw_id = surface.node_by_testid("authoring-switch").unwrap()
  let view = surface.view_of(sw_id).unwrap()
  assert_true(view.as_nsobject().is_kind_of_class(@AppKit.NSSwitch::class()))
  let sw = @AppKit.NSSwitch::from_object(view.as_object())
  let frame = surface.frame_by_testid("authoring-switch").unwrap()
  assert_true(frame.w > 0.0 && frame.h > 0.0)

  // 2. Initial checked state synced from the controlled Signal (true).
  assert_eq(sw.state(), 1L)

  // 3. Agent snapshot for Switch is present and reflects the Signal.
  let snaps = env.agents.query(component="Switch")
  assert_eq(snaps.length(), 1)
  assert_eq(snaps[0].component, "Switch")
  assert_eq(snaps[0].role, "switch")
  assert_eq(snaps[0].state.get("checked"), Some(@json.Json::boolean(true)))
  assert_true(snaps[0].actions.contains("toggle"))
  assert_true(snaps[0].actions.contains("set_checked"))

  // 4. run_command set_checked to the *current* value is state-wise a
  //    no-op, but still emits ChangeBool(true) on the single channel:
  //    on_change fires once with true and Authoring applies next=true.
  let spec = surface.raw().host_ops().custom_views.get("switch").unwrap()
  let run_cmd = spec.run_command.unwrap()
  match run_cmd(sw_id, "set_checked", @UiHostCore.HostPropValue::Bool(true)) {
    Ok(@UiHostCore.HostPropValue::Bool(b)) => assert_true(b)
    other => {
      assert_true(false)
      ignore(other)
    }
  }
  assert_eq(model.last_change.val, Some(true))
  assert_eq(model.change_count.val, 1)
  assert_true(sig.peek())
  assert_eq(sw.state(), 1L)

  // 5. Native click flips the switch and drives on_change (once, with
  //    the payload value), which flips the bound Signal; the accepted
  //    controlled prop then keeps NSSwitch off.
  sw.as_nscontrol().perform_click()
  assert_eq(model.last_change.val, Some(false))
  assert_eq(model.change_count.val, 2)
  assert_false(sig.peek())
  root.flush()
  assert_eq(sw.state(), 0L)

  root.dispose()
  assert_eq(env.agents.snapshot().length(), 0)
  surface.close()
}

///|
test "P1 gate ④ (AppKit): Authoring Switch bound to Styled does not create the custom NSSwitch node" {
  let sig = @Reactive.Signal::new(true)
  let env = @UiKitAuthoring.builtin_env(
    @UiKitRecipes.kit_design_system(@UiKitRecipes.KitPreset::Default),
  )
  let env_ref = @UiKitAuthoring.KitEnvRef::new(env)
  let model : AuthoringAppModel = {
    env_ref,
    sig,
    last_change: Ref(None),
    change_count: Ref(0),
    accept: true,
  }
  let surface = @UiAppKit.AppKitSurface::new_headless(width=400.0, height=200.0)
  let root = @UiNativeReconciler.mount_root_host(
    surface.raw().host_ops(),
    make_authoring_app(model),
    (),
    // Register the System spec on the session anyway: the Styled
    // binding must still render the styled tree, not the native node.
    setup_session=fn(sess) { surface.register_switch_system(sess) },
  )
  root.relayout()

  assert_eq(env.binding_of("Switch"), @UiKitAuthoring.Realization::Styled)

  // The testid node exists (styled track) but is not an NSSwitch, and
  // the snapshot shows the styled `ui:row_button` track tree instead of
  // the custom element.
  let sw_id = surface.node_by_testid("authoring-switch").unwrap()
  let view = surface.view_of(sw_id).unwrap()
  assert_false(view.as_nsobject().is_kind_of_class(@AppKit.NSSwitch::class()))
  let snap = surface.snapshot_json().stringify()
  assert_true(snap.contains("ui:row_button"))
  assert_false(snap.contains("ui:custom:switch"))

  // Agent snapshot is present under Styled too (gate ④ parity).
  let snaps = env.agents.query(component="Switch")
  assert_eq(snaps.length(), 1)
  assert_eq(snaps[0].state.get("checked"), Some(@json.Json::boolean(true)))

  root.dispose()
  surface.close()
}

///|
test "P1 gate ④ (AppKit): controlled System Switch reverts the native switch when the parent ignores the change" {
  let sig = @Reactive.Signal::new(true)
  let env_ref = @UiKitAuthoring.KitEnvRef::empty()
  // accept=false: on_change records the proposed value but never writes
  // it back to the controlled Signal, so the Checked prop stays true.
  let model : AuthoringAppModel = {
    env_ref,
    sig,
    last_change: Ref(None),
    change_count: Ref(0),
    accept: false,
  }
  let surface = @UiAppKit.AppKitSurface::new_headless(width=400.0, height=200.0)
  let root = @UiNativeReconciler.mount_root_host(
    surface.raw().host_ops(),
    make_authoring_app(model),
    (),
    setup_session=fn(sess) {
      env_ref.set_env_before_mount(
        Some(surface.authoring_switch_system_env(sess)),
      )
    },
  )
  root.relayout()

  let sw_id = surface.node_by_testid("authoring-switch").unwrap()
  let view = surface.view_of(sw_id).unwrap()
  let sw = @AppKit.NSSwitch::from_object(view.as_object())
  assert_eq(sw.state(), 1L)

  // Native click proposes false on the single ChangeBool channel: the
  // spec reverts the NSSwitch to the last accepted value (true) before
  // emitting, and the parent ignores the proposal.
  sw.as_nscontrol().perform_click()
  assert_eq(model.last_change.val, Some(false))
  assert_eq(model.change_count.val, 1)
  assert_true(sig.peek())

  // After flush the native switch is back ON (the prop never changed).
  root.flush()
  assert_eq(sw.state(), 1L)
  assert_true(sig.peek())

  root.dispose()
  surface.close()
}

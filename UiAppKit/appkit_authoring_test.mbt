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
  // Ref so a test can flip acceptance mid-test (regression below starts
  // by rejecting, then accepts a later click on the same mounted node).
  accept : Ref[Bool]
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
      // The owner decides whether a change lands (accept) or the switch
      // keeps showing the signal's value.
      let sw = @UiKitAuthoring.switch(
        h,
        checked=@Ui.Bind::signal(model.sig, set=fn(next) {
          if model.accept.val {
            ignore(model.sig.set(next))
          }
        }),
        on_change=fn(next, _) {
          model.last_change.val = Some(next)
          model.change_count.val = model.change_count.val + 1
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
    accept: Ref(true),
  }
  let surface = @UiAppKit.AppKitSurface::new_headless(width=400.0, height=200.0)
  let root = @UiNativeReconciler.mount_root_host(
    surface.host_ops(),
    make_authoring_app(model),
    (),
    setup_session=fn(sess) {
      env_ref.set_env_before_mount(
        Some(@UiAppKit.authoring_switch_system_env(surface, sess)),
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

  // 4. run_command set_checked to the *current* value still emits
  //    ChangeBool(true) on the single channel at the native layer, but
  //    ui-kit 0.7.4's `switch_apply` short-circuits the same value at
  //    the app layer: no on_change fires and nothing changes. The
  //    command still returns the actual checked state (true).
  let spec = surface.host_ops().custom_views.get("switch").unwrap()
  let run_cmd = spec.run_command.unwrap()
  match run_cmd(sw_id, "set_checked", @UiHostCore.HostPropValue::Bool(true)) {
    Ok(@UiHostCore.HostPropValue::Bool(b)) => assert_true(b)
    other => {
      assert_true(false)
      ignore(other)
    }
  }
  assert_eq(model.last_change.val, None)
  assert_eq(model.change_count.val, 0)
  assert_true(sig.peek())
  assert_eq(sw.state(), 1L)

  // 5. Native click flips the switch and drives on_change (once, with
  //    the payload value), which flips the bound Signal; the accepted
  //    controlled prop then keeps NSSwitch off.
  sw.as_nscontrol().perform_click()
  assert_eq(model.last_change.val, Some(false))
  assert_eq(model.change_count.val, 1)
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
  let env = @UiKitAuthoring.builtin_env(@UiKitSkinCore.default_skin())
  let env_ref = @UiKitAuthoring.KitEnvRef::new(env)
  let model : AuthoringAppModel = {
    env_ref,
    sig,
    last_change: Ref(None),
    change_count: Ref(0),
    accept: Ref(true),
  }
  let surface = @UiAppKit.AppKitSurface::new_headless(width=400.0, height=200.0)
  let root = @UiNativeReconciler.mount_root_host(
    surface.host_ops(),
    make_authoring_app(model),
    (),
    // Register the System spec on the session anyway: the Styled
    // binding must still render the styled tree, not the native node.
    setup_session=fn(sess) { @UiAppKit.register_switch_system(surface, sess) },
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
    accept: Ref(false),
  }
  let surface = @UiAppKit.AppKitSurface::new_headless(width=400.0, height=200.0)
  let root = @UiNativeReconciler.mount_root_host(
    surface.host_ops(),
    make_authoring_app(model),
    (),
    setup_session=fn(sess) {
      env_ref.set_env_before_mount(
        Some(@UiAppKit.authoring_switch_system_env(surface, sess)),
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
  // The guard acts synchronously: before any flush, the native switch
  // has already been reverted to the last accepted value (ON).
  assert_eq(sw.state(), 1L)

  // After flush the native switch is still ON (the prop never changed).
  root.flush()
  assert_eq(sw.state(), 1L)
  assert_true(sig.peek())

  root.dispose()
  surface.close()
}

///|
/// Regression (I1): a controlled `run_command(set_checked)` must go
/// through the same revert-then-emit guard as a native click. Before the
/// fix it wrote `checked` and the native state directly, so a parent
/// rejection left the NSSwitch wrong and polluted the guard's
/// last-accepted value — every later click then rolled back to the
/// wrong value (reconciliation prunes the unchanged `Checked` prop, so
/// nothing repaired it). Here the parent first rejects the command
/// proposal, then stops rejecting so a real click can be accepted.
///
test "P1 gate ④ (AppKit): controlled run_command set_checked cannot bypass the rejection guard" {
  let sig = @Reactive.Signal::new(true)
  let env_ref = @UiKitAuthoring.KitEnvRef::empty()
  let model : AuthoringAppModel = {
    env_ref,
    sig,
    last_change: Ref(None),
    change_count: Ref(0),
    accept: Ref(false),
  }
  let surface = @UiAppKit.AppKitSurface::new_headless(width=400.0, height=200.0)
  let root = @UiNativeReconciler.mount_root_host(
    surface.host_ops(),
    make_authoring_app(model),
    (),
    setup_session=fn(sess) {
      env_ref.set_env_before_mount(
        Some(@UiAppKit.authoring_switch_system_env(surface, sess)),
      )
    },
  )
  root.relayout()

  let sw_id = surface.node_by_testid("authoring-switch").unwrap()
  let view = surface.view_of(sw_id).unwrap()
  let sw = @AppKit.NSSwitch::from_object(view.as_object())
  assert_eq(sw.state(), 1L)

  let spec = surface.host_ops().custom_views.get("switch").unwrap()
  let run_cmd = spec.run_command.unwrap()

  // Parent rejects: run_command proposes false on the single channel,
  // on_change records it, but the Signal (Checked prop) stays true.
  // The command returns the actual post-emit state (true), the native
  // switch stays ON immediately, and the guard's accepted value is not
  // polluted.
  match run_cmd(sw_id, "set_checked", @UiHostCore.HostPropValue::Bool(false)) {
    Ok(@UiHostCore.HostPropValue::Bool(b)) => assert_true(b)
    other => {
      assert_true(false)
      ignore(other)
    }
  }
  assert_eq(model.last_change.val, Some(false))
  assert_eq(model.change_count.val, 1)
  assert_true(sig.peek())
  assert_eq(sw.state(), 1L)
  match run_cmd(sw_id, "get_checked", @UiHostCore.HostPropValue::Str("")) {
    Ok(@UiHostCore.HostPropValue::Bool(b)) => assert_true(b)
    other => {
      assert_true(false)
      ignore(other)
    }
  }
  root.flush()
  assert_eq(sw.state(), 1L)
  assert_true(sig.peek())

  // The parent now accepts. A user click still works: it emits
  // ChangeBool(false) again (second proposal — with a polluted guard
  // it would have proposed true instead), the guard reverts the native
  // switch to ON while the change is pending inside the dispatch, and
  // acceptance lands via the Checked prop (applied synchronously
  // during the emit dispatch, so the switch is already OFF on return).
  model.accept.val = true
  sw.as_nscontrol().perform_click()
  assert_eq(model.last_change.val, Some(false))
  assert_eq(model.change_count.val, 2)
  assert_false(sig.peek())
  assert_eq(sw.state(), 0L)
  root.flush()
  assert_eq(sw.state(), 0L)
  assert_false(sig.peek())

  root.dispose()
  surface.close()
}

///|
priv struct PilotAppModel {
  env_ref : @UiKitAuthoring.KitEnvRef
  open : @Reactive.Signal[Bool]
  log : Ref[Array[String]]
}

///|
fn make_pilot_app(
  model : PilotAppModel,
) -> @Ui.UiComp[Unit, PilotAppModel, Unit, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "AppKitAuthoringPilotApp",
    init=fn(ctx) { ctx.set(model) },
    update=fn(ctx, _) { ctx.set(ctx.model()) },
    shares=[
      @UiKitAuthoring.kit_env_share(fn(m : PilotAppModel) { Some(m.env_ref) }),
    ],
    view=fn(h, model) {
      let log = model.log
      h
      .el("ui:vstack")
      .children([
        @UiKitAuthoring.button(
          h,
          "Save",
          on_press=fn(src) { log.val.push("press:" + src.name()) },
          testid="pilot-button",
        ),
        @UiKitAuthoring.dialog(
          h,
          h
          .el("ui:label")
          .prop_str("testid", "pilot-dialog-body")
          .text_child("Body"),
          open=model.open,
          on_close=fn(src) {
            log.val.push("close:" + src.name())
            ignore(model.open.set(false))
          },
          testid="pilot-dialog",
        ),
      ])
    },
  )
}

///|
test "P2 pilots (AppKit): System Button is a real NSButton; click and agent press share on_press; Dialog mounts content via Presence" {
  let design = @UiKitSkinCore.default_skin()
  let env = @UiKitAuthoring.builtin_env(design)
    .with_binding("Button", System)
    .unwrap()
  assert_true(env.validate() is Ok(_))
  let open = @Reactive.Signal::new(false)
  let model : PilotAppModel = {
    env_ref: @UiKitAuthoring.KitEnvRef::new(env),
    open,
    log: Ref([]),
  }
  let surface = @UiAppKit.AppKitSurface::new_headless(width=400.0, height=300.0)
  let root = @UiNativeReconciler.mount_root_host(
    surface.host_ops(),
    make_pilot_app(model),
    (),
  )
  root.relayout()
  let btn_id = surface.node_by_testid("pilot-button").unwrap()
  let view = surface.view_of(btn_id).unwrap()
  assert_true(view.as_nsobject().is_kind_of_class(@AppKit.NSButton::class()))
  let nsbtn = @AppKit.NSButton::from_object(view.as_object())
  nsbtn.as_nscontrol().perform_click()
  let snap = env.agents.query(component="Button")[0]
  assert_eq(env.agents.act(snap.id, "press"), Ok(@json.Json::null()))
  assert_eq(model.log.val, ["press:user", "press:agent"])
  // Dialog: closed -> nothing mounted; open -> content node present.
  assert_true(surface.node_by_testid("pilot-dialog-body") is None)
  ignore(open.set(true))
  root.flush()
  root.relayout()
  assert_true(surface.node_by_testid("pilot-dialog-body") is Some(_))
  let dlg = env.agents.query(component="Dialog")[0]
  assert_eq(dlg.state.get("phase"), Some(@json.Json::string("open")))
  assert_eq(env.agents.act(dlg.id, "close"), Ok(@json.Json::boolean(false)))
  root.flush()
  root.relayout()
  assert_true(surface.node_by_testid("pilot-dialog-body") is None)
  assert_eq(model.log.val, ["press:user", "press:agent", "close:agent"])
  root.dispose()
  assert_eq(env.agents.snapshot().length(), 0)
  surface.close()
}

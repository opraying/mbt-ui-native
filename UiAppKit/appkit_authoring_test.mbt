///|
/// Styled `UiKitAuthoring` integration tests on a headless AppKit session:
/// - `Switch` renders the styled track/thumb tree even when the native
///   `ui:custom:switch` spec is registered on the session.
/// - `Button` press and `Dialog` Presence work with the Styled `KitEnv`.

///|
priv struct AuthoringAppModel {
  env_ref : @UiKitAuthoring.KitEnvRef
  sig : @Reactive.Signal[Bool]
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
        checked=@Ui.Bind::signal(model.sig),
        testid="authoring-switch",
      )
      h.el("ui:vstack").children([sw])
    },
  )
}

///|
test "Styled Authoring Switch does not create the custom NSSwitch node" {
  let sig = @Reactive.Signal::new(true)
  let env = @UiKitAuthoring.builtin_env(@UiKitSkinCore.default_skin())
  let env_ref = @UiKitAuthoring.KitEnvRef::new(env)
  let model : AuthoringAppModel = { env_ref, sig, }
  let surface = @UiAppKit.AppKitSurface::new_headless(width=400.0, height=200.0)
  let root = @UiNativeReconciler.mount_root_host(
    surface.host_ops(),
    make_authoring_app(model),
    (),
    // Register the native custom switch spec on the session anyway: Styled
    // Switch must still render the styled tree, not the native node.
    setup_session=fn(sess) { @UiAppKit.register_switch_system(surface, sess) },
  )
  root.relayout()

  // The testid node exists (styled track) but is not an NSSwitch, and
  // the snapshot shows the styled `ui:row_button` track tree instead of
  // the custom element.
  let sw_id = surface.node_by_testid("authoring-switch").unwrap()
  let view = surface.view_of(sw_id).unwrap()
  assert_false(view.as_nsobject().is_kind_of_class(@AppKit.NSSwitch::class()))
  let snap = surface.snapshot_json().stringify()
  assert_true(snap.contains("ui:row_button"))
  assert_false(snap.contains("ui:custom:switch"))

  // Agent snapshot is present under Styled.
  let snaps = env.agents.query(component="Switch")
  assert_eq(snaps.length(), 1)
  assert_eq(snaps[0].state.get("checked"), Some(@json.Json::boolean(true)))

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
          "Save",
          on_press=fn(src) { log.val.push("press:" + src.name()) },
          testid="pilot-button",
        ),
        @UiKitAuthoring.dialog(
          h
          .el("ui:label")
          .prop_str("testid", "pilot-dialog-body")
          .text_child("Body"),
          open=@Ui.Bind::signal(model.open),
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
test "P2 pilots (AppKit): Styled Button agent press shares on_press; Dialog mounts content via Presence" {
  let design = @UiKitSkinCore.default_skin()
  let env = @UiKitAuthoring.builtin_env(design)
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
  assert_true(surface.view_of(btn_id) is Some(_))
  let snap = env.agents.query(component="Button")[0]
  assert_eq(env.agents.act(snap.id, "press"), Ok(@json.Json::null()))
  assert_eq(model.log.val, ["press:agent"])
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
  assert_eq(model.log.val, ["press:agent", "close:agent"])
  root.dispose()
  assert_eq(env.agents.snapshot().length(), 0)
  surface.close()
}

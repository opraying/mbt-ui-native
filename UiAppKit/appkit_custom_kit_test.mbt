///|
/// P5 (Component Authoring Spec §8): a third-party namespaced component
/// (`acme:Rating`, examples/custom_kit/acme) registered with the public
/// ui-kit API only, rendered on a headless AppKit session next to a
/// built-in, with its agent snapshot visible and its own action interpreter.
test "P5 custom kit (AppKit): acme:Rating renders natively, agent snapshot visible, custom action drives on_change" {
  let env = @acme.acme_env(@UiKitSkinBuiltin.default_skin())
  let env_ref = @UiKitAuthoring.KitEnvRef::new(env)
  let value : Ref[Double] = Ref(3.0)
  let changes : Ref[Array[Double]] = Ref([])
  let surface = @UiAppKit.AppKitSurface::new_headless(width=400.0, height=200.0)
  let root = @UiNativeReconciler.mount_root_host(
    surface.host_ops(),
    @acme.acme_app(env_ref, value, changes),
    (),
  )
  root.relayout()
  // Rendered: five star buttons and the built-in badge, as native views.
  for i in 1..<=5 {
    assert_true(surface.node_by_testid("acme-rating-star-\{i}") is Some(_))
  }
  assert_true(surface.node_by_testid("acme-badge") is Some(_))
  // Agent snapshot: the namespaced component with its declared actions/state.
  let snaps = env.agents
    .snapshot()
    .filter(fn(s) { s.component == "acme:Rating" })
  assert_eq(snaps.length(), 1)
  assert_eq(snaps[0].actions, ["set_value", "clear"])
  assert_eq(snaps[0].state.get("value"), Some(Json::number(3.0)))
  // The component's own interpreter: clamped set_value reaches on_change.
  assert_eq(
    env.agents.act(snaps[0].id, "set_value", payload=Json::string("9")),
    Ok(Json::string("5")),
  )
  assert_eq(changes.val, [5.0])
  assert_true(env.agents.act(snaps[0].id, "explode") is InvalidAction(_))
  // Registry naming rules: the namespaced name maps to (acme, rating).
  assert_eq(
    @UiKitAuthoring.component_fn_name("acme:Rating"),
    ("acme", "rating"),
  )
  root.dispose()
}

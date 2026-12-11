///|
/// Authoring demo app (Component Authoring P1 integration slice): mounts the
/// `UiKitAuthoring` builtin components (`Switch`, `Dialog`) through
/// `kit_env_share` — the root env binds `Switch` to its Styled realization,
/// and a subtree component overrides the env with `Switch` bound to System
/// (the `NSSwitch`-backed `Custom("switch")` spec registered on the session
/// by the macOS entry). The `Dialog` is open on launch; the button inside its
/// content increments the counter label in the main view.
///
/// Runtime proof is the headless gate-④ test in `UiAppKit`
/// (`appkit_authoring_test.mbt`); this package only needs to build.

///|
pub enum AuthoringDemoMsg {
  Increment
  OpenDialog
}

///|
pub struct AuthoringDemoModel {
  env_ref : @UiKitAuthoring.KitEnvRef
  system_panel : @Ui.UiComp[Unit, SystemPanelModel, Unit, @Ui.NoEnv]
  styled_sig : @Reactive.Signal[Bool]
  dialog_open : @Reactive.Signal[Bool]
  count : Int32
}

///|
pub struct SystemPanelModel {
  env_ref : @UiKitAuthoring.KitEnvRef
  sig : @Reactive.Signal[Bool]
}

///|
fn make_system_panel(
  env_ref : @UiKitAuthoring.KitEnvRef,
  sig : @Reactive.Signal[Bool],
) -> @Ui.UiComp[Unit, SystemPanelModel, Unit, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "AuthoringDemoSystemPanel",
    init=fn(ctx) { ctx.set({ env_ref, sig, }) },
    update=fn(ctx, _) { ctx.set(ctx.model()) },
    // Subtree env override: descendants see this panel's env (Switch bound
    // to System via `KitEnv::with_binding`), shadowing the root env.
    shares=[
      @UiKitAuthoring.kit_env_share(fn(m : SystemPanelModel) { Some(m.env_ref) }),
    ],
    view=fn(h, model) {
      @UiKitAuthoring.switch(
        h,
        checked=model.sig,
        on_change=fn(next, _) { ignore(model.sig.set(next)) },
        testid="demo-system-switch",
      )
    },
  )
}

///|
fn make_authoring_demo_comp(
  model : AuthoringDemoModel,
) -> @Ui.UiComp[Unit, AuthoringDemoModel, AuthoringDemoMsg, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "AuthoringDemoApp",
    init=fn(ctx) { ctx.set(model) },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        Increment => ctx.set({ ..m, count: m.count + 1, })
        OpenDialog => {
          ignore(m.dialog_open.set(true))
          ctx.set(m)
        }
      }
    },
    shares=[
      @UiKitAuthoring.kit_env_share(fn(m : AuthoringDemoModel) {
        Some(m.env_ref)
      }),
    ],
    view=fn(h, model) {
      // (a) Styled Switch: the root env's default binding.
      let styled = @UiKitAuthoring.switch(
        h,
        checked=model.styled_sig,
        on_change=fn(next, _) { ignore(model.styled_sig.set(next)) },
        testid="demo-styled-switch",
      )
      // (b) System Switch: the subtree panel carries the
      // `env.with_binding("Switch", System)`-derived env.
      let system = h.child(model.system_panel, ())
      // (c) Dialog whose content button increments the counter label.
      let content_btn : @Ui.ViewNode[AuthoringDemoMsg, @Ui.NoEnv] = @UiKitAuthoring.slot_el(
          "ui:row_button",
          "content-button",
          "",
          testid="demo-increment-btn",
        )
        .on_ex("click", fn(_) { Some(AuthoringDemoMsg::Increment) })
        .text_child("Increment")
      let content : @Ui.ViewNode[AuthoringDemoMsg, @Ui.NoEnv] = @Ui.ViewNode::fragment([
          content_btn,
          h.text("Dialog content"),
        ],
      )
      let dialog : @Ui.ViewNode[AuthoringDemoMsg, @Ui.NoEnv] = @UiKitAuthoring.dialog(
        h,
        content,
        open=model.dialog_open,
        on_close=fn(_) { ignore(model.dialog_open.set(false)) },
        testid="demo-dialog",
      )
      let open_btn : @Ui.ViewNode[AuthoringDemoMsg, @Ui.NoEnv] = @UiKitAuthoring.slot_el(
          "ui:row_button",
          "open-dialog-button",
          "",
          testid="demo-open-dialog-btn",
        )
        .on_ex("click", fn(_) { Some(AuthoringDemoMsg::OpenDialog) })
        .text_child("Open dialog")
      h
      .el("ui:vstack")
      .children([
        h.text("Authoring demo"),
        h.text("Styled switch"),
        styled,
        h.text("System switch (NSSwitch)"),
        system,
        h.text("Count: \{model.count}"),
        open_btn,
        dialog,
      ])
    },
  )
}

///|
/// Build the demo app: a builtin-registry root env (all-Styled default) plus
/// a derived env with `Switch` bound to System for the subtree panel. Both
/// envs share one component registry (the derived env keeps the root's
/// hosts), so switching realizations remounts cleanly via the host-seq
/// mount key.
pub fn authoring_demo_app() -> @Ui.UiComp[
  Unit,
  AuthoringDemoModel,
  AuthoringDemoMsg,
  @Ui.NoEnv,
] {
  let design = @UiKitRecipes.kit_design_system(@UiKitRecipes.KitPreset::Default)
  let root_env = @UiKitAuthoring.builtin_env(design)
  let system_env = match
    root_env.with_binding("Switch", @UiKitAuthoring.Realization::System) {
    Ok(env) => env
    Err(_) => abort("Authoring demo: Switch System binding failed")
  }
  let model : AuthoringDemoModel = {
    env_ref: @UiKitAuthoring.KitEnvRef::new(root_env),
    system_panel: make_system_panel(
      @UiKitAuthoring.KitEnvRef::new(system_env),
      @Reactive.Signal::new(true),
    ),
    styled_sig: @Reactive.Signal::new(true),
    dialog_open: @Reactive.Signal::new(true),
    count: 0,
  }
  make_authoring_demo_comp(model)
}

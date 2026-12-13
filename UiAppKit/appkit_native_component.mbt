///|
/// Component Authoring spec (§5.4) macOS escape hatch on the AppKit side:
/// `define_native_component` is the System-realization registration point in
/// `UiAppKit`, plus the first sample built on it — an `NSSwitch`-backed
/// System `Switch` spec.
///
/// ## Naming
///
/// Custom-kind keys in this package are snake_case element names
/// (`"radio"`, `"stepper"`, `"date_picker"`, …, see
/// `appkit_extended_views.mbt`): the Switch spec registers as `"switch"`,
/// i.e. `NativeKind::Custom("switch")` / tag `ui:custom:switch`. This is
/// deliberately distinct from the built-in `NativeKind::Switch`
/// (`ui:switch`), which `HostAppKit` renders itself with a sibling title
/// field. The component-facing PascalCase name is `Switch` (§3.5); the
/// `Custom("switch")` ↔ `Switch` mapping is bridged by
/// `authoring_switch_system_env` at the bottom of this file (P1 gate ④),
/// which binds the `UiKitAuthoring` builtin `Switch` to its System impl —
/// the impl whose setup emits exactly this `ui:custom:switch` element and
/// applies the native value on its single `"change"` channel
/// (`switch_apply(next=payload)`), the only channel this spec emits on.
///
/// ## Scope
///
/// `define_native_component` is a thin, named registration API over the
/// existing `AppKitSurface::define_view` mechanism: it only forwards the
/// `HostCustomViewSpec` to the surface's custom-view table, and
/// `register_switch_system` additionally copies the (shared) spec onto a
/// `UiHostSession`, mirroring `register_system_extended_views`.
/// `authoring_switch_system_env` (ui-kit ≥ 0.7.3) is the integration
/// point on top: it ensures the session copy and builds the bound
/// `KitEnv` an application shares via `kit_env_share`.

///|
/// Register a native (System-realization) custom view implementation under
/// `name` on this surface.
///
/// This is the §5.4 registration point for the Component Authoring spec: a
/// built-in or third-party component's System realization is a
/// `@UiHostCore.HostCustomViewSpec` registered here under its custom-kind
/// key, while its Styled realization stays a plain composition function.
/// Unlike `define_view` (which takes a `@UiNativeReconciler.CustomViewSpec`
/// and converts it), this entry point accepts the host-core spec directly —
/// the shape the built-in extended specs in `appkit_extended_views.mbt` and
/// `make_switch_system_spec` below already produce — so nothing is lost in
/// conversion (e.g. `should_recycle` / `prepare_for_recycle` hooks survive).
/// Registration is by `name` into the surface's custom-view table; a later
/// registration under the same name replaces the previous spec, so callers
/// that must not clobber live view state should guard with
/// `surface.host_ops().custom_views.contains(name)` (as
/// `register_switch_system` does) or reuse the already-registered spec for
/// sessions (as `register_system_extended_views` does).
pub fn define_native_component(
  surface : @HostAppKit.AppKitSurface,
  name : String,
  spec : @UiHostCore.HostCustomViewSpec[Int32],
) -> Unit {
  surface.define_view(name, spec)
}

///|
priv struct AppKitSwitchState {
  sw : @AppKit.NSSwitch
  mut sub : @Objc2Runtime.Subscription?
  mut emit : ((@UiHostCore.HostEvent) -> Unit)?
  mut disabled : Bool
  mut checked : Bool
  mut controlled : Bool
  mut prop_w : Double
  mut prop_h : Double
}

///|
/// Deliver a toggle to the attached node on the single change channel:
/// `ChangeBool(b)` only (see the `create` note on
/// `make_switch_system_spec`). The reconciler maps `ChangeBool` on
/// `Custom` kinds to the `"change"` event with the payload value, which
/// is the one channel the `UiKitAuthoring` System `Switch` setup listens
/// on (`switch_apply(next=payload)`); direct §5.4 consumers listen via
/// `on_checked`, which the same event drives. Emitting a second
/// `Custom("click", …)` channel would double-deliver and force the
/// click handler to derive the next value from possibly-stale state, so
/// there is deliberately only one channel.
fn emit_switch_change(st : AppKitSwitchState, b : Bool) -> Unit {
  match st.emit {
    Some(f) => f(ChangeBool(b))
    None => ()
  }
}

///|
/// `HostCustomViewSpec` realizing a toggle switch with a real `NSSwitch`,
/// mirroring the `radio`/`stepper` specs in `appkit_extended_views.mbt`:
///
/// - `create` builds the `NSSwitch`, registers it on `surface`, and wires
///   its action to emit `ChangeBool(new_value)` — the *only* channel —
///   through the `attach` emit callback (suppressed while disabled, like
///   `stepper`'s `ChangeNum`). Direct §5.4 consumers listen via
///   `on_checked` (the reconciler maps `ChangeBool` on `Custom` kinds to
///   `"change"` with the payload value), and the `UiKitAuthoring` System
///   `Switch` setup listens on that same `"change"` event and applies the
///   payload value directly (`switch_apply(next=payload)`); no click
///   derivation is needed or emitted.
///   No `on_event` hook is provided: the session would invoke it *in
///   addition to* dispatching the emitted events to the node's handlers,
///   so re-emitting there would double-deliver.
/// - Controlled-rejection guard: once a `Checked` prop has been applied
///   the node is *controlled* and `checked` records the last accepted
///   value. On a native action the spec reads the new native state,
///   reverts the `NSSwitch` to the last accepted value, and only then
///   emits `ChangeBool(new)` — if the parent ignores the change, the
///   native switch is already back at the accepted value; if it accepts,
///   it re-applies the new value through `set_prop Checked`. Nodes that
///   never received a `Checked` prop are uncontrolled and keep the new
///   native state as their own.
/// - `set_prop` handles `Checked` (controlled value; records the last
///   accepted value and switches the node into controlled mode),
///   `Disabled`, `Title` (an `NSSwitch` has no visible title of its own
///   — unlike the built-in Switch kind's sibling label field — so the
///   title becomes the accessibility label), `nativeControlSize`, and
///   explicit `Width`/`Height`.
/// - `measure_leaf` reports the switch's intrinsic (`fitting_size`) size,
///   falling back to the AppKit switch's standard 38×22 when the fitting
///   size is degenerate, unless explicit width/height props were given.
/// - `run_command` supports `get_checked` / `set_checked` for agent/command
///   parity: in *uncontrolled* mode `set_checked` applies the new state
///   and emits `ChangeBool(next)` on the same single channel as the
///   action (unless disabled). In *controlled* mode it must NOT write
///   `checked` or the native state directly — that would bypass the
///   revert-then-emit guard above: a parent rejection would leave the
///   native switch wrong and pollute the guard's last-accepted value
///   (reconciliation prunes the unchanged `Checked` prop, so no later
///   `set_prop` would repair it). Instead it only emits
///   `ChangeBool(next)`; parent acceptance lands via `set_prop Checked`.
///   The return value is the actual checked state after the emit (the
///   requested value if accepted, the last accepted value if rejected).
///   It is idempotent — setting the value the switch already has still
///   emits `ChangeBool(current)` at the native layer, and Authoring
///   (ui-kit ≥ 0.7.4) short-circuits that same-value application.
///   `get_checked` returns the current `Bool`.
fn make_switch_system_spec(
  surface : @HostAppKit.AppKitSurface,
) -> @UiHostCore.HostCustomViewSpec[Int32] {
  let states : Map[Int32, AppKitSwitchState] = Map([])
  @UiHostCore.HostCustomViewSpec::make(
    create=fn() {
      let sw = @AppKit.NSSwitch::new()
      ignore(
        sw
        .as_nsview()
        .set_first_mouse_behavior(@AppKit.FirstMouseBehavior::Accept),
      )
      let id = surface.register_view(sw.as_nsview())
      let st : AppKitSwitchState = {
        sw,
        sub: None,
        emit: None,
        disabled: false,
        checked: false,
        controlled: false,
        prop_w: 0.0,
        prop_h: 0.0,
      }
      st.sub = Some(
        sw
        .as_nscontrol()
        .on_action(fn(_c) {
          if st.disabled {
            // `perform_click` (and programmatic action sends) toggle the
            // native switch even while disabled; revert to the last applied
            // controlled value, mirroring the stepper spec's target-value resync.
            st.sw.set_state(if st.checked { 1L } else { 0L })
          } else {
            let next = st.sw.state() == 1L
            if st.controlled {
              // Controlled-rejection guard: revert to the last accepted
              // value BEFORE emitting, so a parent that ignores the
              // change leaves the native switch already restored; an
              // accepting parent re-applies `next` via `set_prop`.
              st.sw.set_state(if st.checked { 1L } else { 0L })
            } else {
              st.checked = next
            }
            emit_switch_change(st, next)
          }
        }),
      )
      states[id] = st
      id
    },
    attach=fn(id, emit) {
      match states.get(id) {
        Some(st) => st.emit = Some(emit)
        None => ()
      }
    },
    measure_leaf=fn(id, _aw, _ah) {
      match states.get(id) {
        Some(st) => {
          let fs = st.sw.as_nsview().fitting_size()
          let w = if st.prop_w > 0.0 { st.prop_w } else { fs.width.max(38.0) }
          let h = if st.prop_h > 0.0 { st.prop_h } else { fs.height.max(22.0) }
          (w, h)
        }
        None => (38.0, 22.0)
      }
    },
    set_prop=fn(id, prop) {
      guard states.get(id) is Some(st) else { return }
      match prop {
        Checked(b) | CustomProp("checked", Bool(b)) => {
          st.checked = b
          st.controlled = true
          st.sw.set_state(if b { 1L } else { 0L })
        }
        Disabled(b) => {
          st.disabled = b
          st.sw.as_nscontrol().set_enabled(!b)
        }
        Title(t) =>
          st.sw
          .as_nsview()
          .as_nsaccessibility()
          .set_accessibility_label(
            if t.is_empty() {
              None
            } else {
              Some(@Foundation.NSString::of(t))
            },
          )
        CustomProp("nativeControlSize", Str(sz)) =>
          st.sw.as_nscontrol().set_control_size(parse_appkit_control_size(sz))
        Width(w) | CustomProp("width", Num(w)) => st.prop_w = w
        Height(h) | CustomProp("height", Num(h)) => st.prop_h = h
        _ => ()
      }
    },
    set_frame=fn(id, x, y, w, h) {
      guard states.get(id) is Some(st) else { return }
      st.sw.as_nsview().set_frame_rect(x, y, w.max(0.0), h.max(0.0))
    },
    run_command=fn(id, name, arg) {
      guard states.get(id) is Some(st) else {
        return Err("switch: unknown view id \{id}")
      }
      match name {
        "get_checked" => Ok(Bool(st.sw.state() == 1L))
        "set_checked" => {
          let b = match arg {
            Bool(v) => v
            _ => return Err("switch: set_checked expects a Bool argument")
          }
          if st.disabled {
            return Ok(Bool(st.checked))
          }
          if st.controlled {
            // Controlled-rejection guard (same as the native action):
            // never write `checked`/native state here — only emit the
            // proposal on the single channel. A rejecting parent leaves
            // the last-accepted value (and native switch) untouched; an
            // accepting parent lands the new value via `set_prop Checked`
            // during the emit dispatch. Return the actual post-emit state.
            emit_switch_change(st, b)
            Ok(Bool(st.sw.state() == 1L))
          } else {
            st.checked = b
            st.sw.set_state(if b { 1L } else { 0L })
            emit_switch_change(st, b)
            Ok(Bool(b))
          }
        }
        _ => Err("switch: unknown command \{name}")
      }
    },
    controlled_props=["checked"],
    unset_prop=fn(id, key) {
      if key == "checked" {
        match states.get(id) {
          Some(st) => {
            st.controlled = false
            st.checked = false
            st.sw.set_state(0L)
          }
          None => ()
        }
      }
    },
    destroy=fn(id) {
      match states.get(id) {
        Some(st) => {
          match st.sub {
            Some(s) => s.cancel()
            None => ()
          }
          st.sub = None
          st.emit = None
          states.remove(id)
        }
        None => ()
      }
    },
  )
}

///|
/// Register the System `Switch` spec (`Custom("switch")`, see the naming
/// note at the top of this file) on the raw AppKit surface if absent,
/// reusing any already-registered spec so live view states are never
/// clobbered on repeated registration.
fn register_switch_system_on_surface(
  surface : @HostAppKit.AppKitSurface,
) -> Unit {
  if !surface.host_ops().custom_views.contains("switch") {
    surface.define_view("switch", make_switch_system_spec(surface))
  }
}

///|
/// Register the System `Switch` realization on this surface (via
/// `define_native_component`) and onto `session`, reusing the surface's
/// registered spec so repeated registration never clobbers live view state.
pub fn register_switch_system(
  surface : @HostAppKit.AppKitSurface,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  if !surface.has_custom_view("switch") {
    @UiHost.define_native_component(
      surface,
      Some(session),
      "switch",
      make_switch_system_spec(surface),
    )
  } else {
    match surface.host_ops().custom_views.get("switch") {
      Some(spec) => session.define_view("switch", spec)
      None => ()
    }
  }
}

///|
/// Integration helper (Component Authoring Spec §8 gate ④, AppKit side):
/// ensure the System `Switch` spec is copied onto `session`, then build a
/// `UiKitAuthoring` `KitEnv` over the builtin registry (`Switch` +
/// `Dialog`) with `Switch` bound to `System` via
/// `KitEnv::with_binding` — the binding whose setup emits the
/// `ui:custom:switch` element backed by `make_switch_system_spec` above.
///
/// Typical wiring: keep a `@UiKitAuthoring.KitEnvRef` (created empty) in
/// the application model, share it with
/// `shares=[@UiKitAuthoring.kit_env_share(fn(m) { Some(m.env_ref) })]`,
/// and fill it from `setup_session` during mount:
///
/// ```moonbit nocheck
/// setup_session=fn(sess) {
///   env_ref.set_env_before_mount(
///     Some(@UiAppKit.authoring_switch_system_env(surface, sess)),
///   )
/// }
/// ```
///
/// (`setup_session` runs before the root component mounts, and
/// `set_env_before_mount` mutates the shared cell in place, so the
/// model-stored wrapper identity — and thus the slot's
/// physical-equality pruning — is preserved; it must not be used after
/// mount, when the slot would prune the env change.) `skin` defaults
/// to the SkinCore Default base skin. The `with_binding` failure
/// branch is unreachable for the builtin registry (its `Switch`
/// declares both impls) and aborts rather than silently falling back
/// to `Styled` (spec §3.5).
///
/// Single channel: the System setup applies the native value from the
/// `"change"` event payload (`switch_apply(next=payload)`), which is
/// exactly the `ChangeBool` this spec emits — there is no separate
/// click channel to keep in sync. And `slot_el` no longer stamps a
/// `chrome` prop (ui-kit 0.7.3), so the `Custom("switch")` element
/// carries no chrome at all and resolves purely by its kind.
pub fn authoring_switch_system_env(
  surface : @HostAppKit.AppKitSurface,
  session : @UiHost.UiHostSession[Int32],
  skin? : @UiKitSkinCore.Skin,
) -> @UiKitAuthoring.KitEnv {
  register_switch_system(surface, session)
  let base = @UiKitAuthoring.builtin_env(
    skin.unwrap_or(@UiKitSkinCore.default_skin()),
  )
  match base.with_binding("Switch", @UiKitAuthoring.Realization::System) {
    Ok(env) => env
    Err(_) =>
      abort("UiAppKit: builtin Switch System binding failed unexpectedly")
  }
}

///|
/// `nativeControlSize` wire value -> `NSControlSize` (private copy; the
/// extended views' helper moved to `HostAppKit` in ui-host 0.1.19).
fn parse_appkit_control_size(raw : String) -> @AppKit.NSControlSize {
  match raw {
    "mini" => @AppKit.NSControlSize::mini()
    "small" => @AppKit.NSControlSize::small()
    "large" => @AppKit.NSControlSize::large()
    _ => @AppKit.NSControlSize::regular()
  }
}

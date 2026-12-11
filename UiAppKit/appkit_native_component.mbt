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
/// the impl whose setup emits exactly this `ui:custom:switch` element.
///
/// ## Scope
///
/// `define_native_component` is a thin, named registration API over the
/// existing `AppKitSurface::define_view` mechanism: it only forwards the
/// `HostCustomViewSpec` to the surface's custom-view table, and
/// `register_switch_system` additionally copies the (shared) spec onto a
/// `UiHostSession`, mirroring `register_system_extended_views`.
/// `authoring_switch_system_env` (ui-kit ≥ 0.7.2) is the integration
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
pub fn AppKitSurface::define_native_component(
  self : AppKitSurface,
  name : String,
  spec : @UiHostCore.HostCustomViewSpec[Int32],
) -> Unit {
  self.raw.define_view(name, spec)
}

///|
priv struct AppKitSwitchState {
  sw : @AppKit.NSSwitch
  mut sub : @Objc2Runtime.Subscription?
  mut emit : ((@UiHostCore.HostEvent) -> Unit)?
  mut disabled : Bool
  mut checked : Bool
  mut prop_w : Double
  mut prop_h : Double
}

///|
/// Deliver a toggle to the attached node on both channels (see the
/// `create` note on `make_switch_system_spec`): `ChangeBool` for
/// `on_checked` consumers, `Custom("click", [])` for `on_ex("click", …)`
/// consumers (the `UiKitAuthoring` System `Switch` setup).
fn emit_switch_change(st : AppKitSwitchState, b : Bool) -> Unit {
  match st.emit {
    Some(f) => {
      f(ChangeBool(b))
      f(Custom("click", []))
    }
    None => ()
  }
}

///|
/// `HostCustomViewSpec` realizing a toggle switch with a real `NSSwitch`,
/// mirroring the `radio`/`stepper` specs in `appkit_extended_views.mbt`:
///
/// - `create` builds the `NSSwitch`, registers it on `surface`, and wires
///   its action to emit `ChangeBool(new_value)` *and* `Custom("click", [])`
///   through the `attach` emit callback (suppressed while disabled, like
///   `stepper`'s `ChangeNum`). Both channels are needed: direct §5.4
///   consumers listen via `on_checked` (the reconciler maps `ChangeBool`
///   on `Custom` kinds to `"change"`), while the `UiKitAuthoring` System
///   `Switch` setup listens via `on_ex("click", …)` and derives the next
///   value itself. A node registering *both* channels must not let its
///   `"change"` handler synchronously flip the controlled value, or the
///   click handler would derive the stale flip — pick one channel.
///   No `on_event` hook is provided: the session would invoke it *in
///   addition to* dispatching the emitted events to the node's handlers,
///   so re-emitting there would double-deliver.
/// - `set_prop` handles `Checked` (controlled value), `Disabled`, `Title`
///   (an `NSSwitch` has no visible title of its own — unlike the built-in
///   Switch kind's sibling label field — so the title becomes the
///   accessibility label), `nativeControlSize`, and explicit
///   `Width`/`Height`.
/// - `measure_leaf` reports the switch's intrinsic (`fitting_size`) size,
///   falling back to the AppKit switch's standard 38×22 when the fitting
///   size is degenerate, unless explicit width/height props were given.
/// - `run_command` supports `get_checked` / `set_checked` for agent/command
///   parity: `set_checked` applies the new state and emits the same change
///   pair as the action (unless disabled), `get_checked` returns the
///   current `Bool`.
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
            // controlled value, mirroring the stepper spec's target-value
            // resync. The session's controlled-prop guard only covers the
            // built-in kinds, not `Custom`, so the spec guards itself.
            st.sw.set_state(if st.checked { 1L } else { 0L })
          } else {
            st.checked = st.sw.state() == 1L
            emit_switch_change(st, st.checked)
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
        Checked(b) => {
          st.checked = b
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
          st.checked = b
          st.sw.set_state(if b { 1L } else { 0L })
          emit_switch_change(st, b)
          Ok(Bool(b))
        }
        _ => Err("switch: unknown command \{name}")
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
pub fn AppKitSurface::register_switch_system(
  self : AppKitSurface,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  if !self.raw.host_ops().custom_views.contains("switch") {
    self.define_native_component("switch", make_switch_system_spec(self.raw))
  }
  match self.raw.host_ops().custom_views.get("switch") {
    Some(spec) => session.define_view("switch", spec)
    None => ()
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
///   env_ref.set_env(Some(surface.authoring_switch_system_env(sess)))
/// }
/// ```
///
/// (`setup_session` runs before the root component mounts, and
/// `set_env` mutates the shared cell in place, so the model-stored
/// wrapper identity — and thus the slot's physical-equality pruning —
/// is preserved.) `design` defaults to the `UiKitRecipes` `Default`
/// preset. The `with_binding` failure branch is unreachable for the
/// builtin registry (its `Switch` declares both impls) and aborts
/// rather than silently falling back to `Styled` (spec §3.5).
///
/// Note on `slot_el`'s hard-coded `chrome="styled"` stamp: the Authoring
/// System `Switch` setup builds its element through `slot_el`, which
/// stamps that prop. On the `Custom("switch")` node this is benign —
/// the session decodes it to `Chrome(Styled)`, which is also the
/// default chrome for every kind (`default_chrome_for_kind`), and the
/// custom-view resolution/creation path keyed by `Custom("switch")`
/// does not consult `chrome_override`; the node still resolves to the
/// registered `NSSwitch` spec (asserted by the gate-④ test). Removing
/// the stamp belongs to `slot_el` in `opraying/ui-kit`, not here.
pub fn AppKitSurface::authoring_switch_system_env(
  self : AppKitSurface,
  session : @UiHost.UiHostSession[Int32],
  design? : @TailwindTokens.DesignSystemSpec,
) -> @UiKitAuthoring.KitEnv {
  self.register_switch_system(session)
  let base = @UiKitAuthoring.builtin_env(
    design.unwrap_or(
      @UiKitRecipes.kit_design_system(@UiKitRecipes.KitPreset::Default),
    ),
  )
  match base.with_binding("Switch", @UiKitAuthoring.Realization::System) {
    Ok(env) => env
    Err(_) =>
      abort("UiAppKit: builtin Switch System binding failed unexpectedly")
  }
}

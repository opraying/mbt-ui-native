///|
/// `ComponentHost` backed by `@UiKitHost.UiKitHostRegistry`.
pub struct KitComponentHost[Node] {
  registry : @UiKitHost.UiKitHostRegistry[Node]
}

///|
pub fn[Node] KitComponentHost::new(
  session : @UiHost.UiHostSession[Node],
) -> KitComponentHost[Node] {
  { registry: @UiKitHost.UiKitHostRegistry::new(session), }
}

///|
/// Create the kit host for `ui`'s session; component-name tags (`Button`,
/// `acme:Counter`, …) route through it.
pub fn[Node] install(ui : @UiGuest.HostGuestUi[Node]) -> KitComponentHost[Node] {
  let host = KitComponentHost::new(ui.session())
  ui.set_component_host(host)
  host
}

///|
/// `GuestSession::boot(components=...)` installer: route component-name tags
/// through ui-native's registry; the returned closure disposes it.
pub fn[Node] components(ui : @UiGuest.HostGuestUi[Node]) -> () -> Unit {
  let host = install(ui)
  fn() { host.dispose() }
}

///|
pub fn[Node] KitComponentHost::dispose(self : KitComponentHost[Node]) -> Unit {
  self.registry.dispose()
}

///|
/// Built-in component names the guest may mount (`Button`, …).
pub fn supported_tags() -> Array[String] {
  @UiKitHost.UiKitHostRegistry::supported_tags()
}

///|
fn lift(e : @UiKitHost.KitHostError) -> @HostValue.HostError {
  match e {
    UnknownTag(t) =>
      @HostValue.HostError::bad_args("unknown component tag: \{t}")
    NotFound(m) => @HostValue.HostError::not_found(m)
    BadArgs(m) => @HostValue.HostError::bad_args(m)
    UnsupportedAction(m) => @HostValue.HostError::unsupported_op(m)
  }
}

///|
fn[T] lift_result(
  r : Result[T, @UiKitHost.KitHostError],
) -> Result[T, @HostValue.HostError] {
  match r {
    Ok(v) => Ok(v)
    Err(e) => Err(lift(e))
  }
}

///|
fn to_prop(v : @HostValue.HostArg) -> @UiHostCore.HostPropValue? {
  match v {
    Str(s) => Some(Str(s))
    Number(n) => Some(Num(n))
    Bool(b) => Some(Bool(b))
    Bytes(b) => Some(Bytes(b))
    Undef | Null => None
  }
}

///|
fn to_arg(v : @UiHostCore.HostPropValue) -> @HostValue.HostArg {
  match v {
    Str(s) => Str(s)
    Num(n) => Number(n)
    Bool(b) => Bool(b)
    Bytes(b) => Bytes(b)
  }
}

///|
pub impl[Node] @UiGuest.ComponentHost for KitComponentHost[Node] with fn create(
  self,
  tag,
) {
  lift_result(self.registry.create(tag))
}

///|
pub impl[Node] @UiGuest.ComponentHost for KitComponentHost[Node] with fn is_component(
  self,
  id,
) {
  self.registry.is_component(id)
}

///|
pub impl[Node] @UiGuest.ComponentHost for KitComponentHost[Node] with fn set_prop(
  self,
  id,
  key,
  value,
) {
  match value {
    Undef | Null => lift_result(self.registry.unset_prop(id, key))
    _ =>
      match to_prop(value) {
        Some(v) => lift_result(self.registry.set_prop(id, key, v))
        None =>
          Err(@HostValue.HostError::bad_args("component prop \{key}: bytes"))
      }
  }
}

///|
pub impl[Node] @UiGuest.ComponentHost for KitComponentHost[Node] with fn unset_prop(
  self,
  id,
  key,
) {
  lift_result(self.registry.unset_prop(id, key))
}

///|
pub impl[Node] @UiGuest.ComponentHost for KitComponentHost[Node] with fn insert(
  self,
  comp,
  child,
  slot,
  before,
) {
  lift_result(self.registry.insert_child(comp, child, slot, before))
}

///|
pub impl[Node] @UiGuest.ComponentHost for KitComponentHost[Node] with fn remove(
  self,
  comp,
  child,
) {
  lift_result(self.registry.remove_child(comp, child))
}

///|
pub impl[Node] @UiGuest.ComponentHost for KitComponentHost[Node] with fn command(
  self,
  id,
  name,
  arg,
) {
  // Registry commands take and return strings. Scalars are passed in their
  // string form; bytes are rejected rather than silently dropped.
  let text = match arg {
    Str(s) => s
    Number(n) => n.to_string()
    Bool(b) => b.to_string()
    Undef | Null => ""
    Bytes(_) =>
      return Err(
        @HostValue.HostError::bad_args(
          "component command \{name}: bytes arguments are not supported",
        ),
      )
  }
  match self.registry.command(id, name, text) {
    Ok(s) => Ok(Str(s))
    Err(e) => Err(lift(e))
  }
}

///|
pub impl[Node] @UiGuest.ComponentHost for KitComponentHost[Node] with fn destroy(
  self,
  id,
) {
  self.registry.destroy(id)
}

///|
pub impl[Node] @UiGuest.ComponentHost for KitComponentHost[Node] with fn drain_events(
  self,
) {
  self.registry
  .drain_events()
  .map(fn(e) { { node: e.node, name: e.name, args: e.args.map(to_arg), } })
}

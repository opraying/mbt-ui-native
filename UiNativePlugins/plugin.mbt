///|
/// Errors returned by `PluginBundle` registration or installation.
#derive(Eq, Debug)
pub(all) enum PluginError {
  InvalidPluginName(String)
  DuplicatePlugin(String)
  InvalidCapNamespace(String, String)
  DuplicateCapNamespace(String)
  DuplicateTsNamespaceIdent(String, String, String)
  ConflictingEventChannel(String, String, String)
  InvalidNativeViewName(String)
  DuplicateNativeView(String)
  InvalidKitHandlerTag(String, @UiKitAuthoring.RegisterError)
  DuplicateKitHandler(String)
  CapMountFailed(String, String)
  KitEnvError(@UiKitAuthoring.RegisterError)
}

///|
pub impl Show for PluginError with fn output(self, logger) {
  let msg = match self {
    InvalidPluginName(n) => "InvalidPluginName(\{n})"
    DuplicatePlugin(n) => "DuplicatePlugin(\{n})"
    InvalidCapNamespace(ns, e) => "InvalidCapNamespace(\{ns}: \{e})"
    DuplicateCapNamespace(ns) => "DuplicateCapNamespace(\{ns})"
    DuplicateTsNamespaceIdent(a, b, id) =>
      "DuplicateTsNamespaceIdent(\{a}, \{b}, \{id})"
    ConflictingEventChannel(ns, owner, ch) =>
      "ConflictingEventChannel(\{ns}, \{owner}, \{ch})"
    InvalidNativeViewName(v) => "InvalidNativeViewName(\{v})"
    DuplicateNativeView(v) => "DuplicateNativeView(\{v})"
    InvalidKitHandlerTag(t, _) => "InvalidKitHandlerTag(\{t})"
    DuplicateKitHandler(t) => "DuplicateKitHandler(\{t})"
    CapMountFailed(ns, e) => "CapMountFailed(\{ns}: \{e})"
    KitEnvError(_) => "KitEnvError"
  }
  logger.write_string(msg)
}

///|
let reserved_system_views : Array[String] = [
  "switch", "canvas", "gpu", "webview", "video", "text_area", "radio", "stepper",
  "date_picker", "color_well", "glass_view",
]

///|
fn is_valid_view_char(c : Char) -> Bool {
  (c >= 'a' && c <= 'z') ||
  (c >= '0' && c <= '9') ||
  c == '_' ||
  c == '-' ||
  c == ':'
}

///|
/// Validate custom view name registered for `ui:custom:<name>`.
/// Rejects empty strings, redundant `"ui:custom:"` prefixes, invalid chars, and
/// built-in system view overrides unless `allow_system_override=true`.
pub fn validate_custom_view_name(
  name : String,
  allow_system_override~ : Bool = false,
) -> Result[Unit, PluginError] {
  if name.is_empty() || name.has_prefix("ui:custom:") {
    return Err(InvalidNativeViewName(name))
  }
  for c in name {
    if !is_valid_view_char(c) {
      return Err(InvalidNativeViewName(name))
    }
  }
  if name.has_prefix(":") || name.has_suffix(":") || name.contains("::") {
    return Err(InvalidNativeViewName(name))
  }
  if !allow_system_override && reserved_system_views.contains(name) {
    return Err(InvalidNativeViewName(name))
  }
  Ok(())
}

///|
/// A self-contained third-party or feature extension using stateless factories
/// so one `PluginBundle` installs cleanly across multiple windows and hosts:
/// - `caps`: `AnyCapDef` stateless capability definitions (`CapMount::def`)
/// - `views`: `(name, (UiHostSession[Node]) -> HostCustomViewSpec[Node])` leaf view factories (use `stateless_view` when session access is not needed)
/// - `allow_system_view_override`: opt-in to replace built-in system custom views
/// - `kit_defs`: authoring `ComponentDef` installers for `KitEnv`
/// - `kit_handlers`: `<ns>:<Name>` `KitComponentHandler`s for `UiKitHostRegistry`
/// - `system_components`: explicit `Realization::System` components required from the host
/// - `extensions`: open `CapMount::ExtensionBag` for optional domain metadata (such as N-API addon decls)
pub struct FeaturePlugin[Node] {
  name : String
  version : String
  caps : Array[@CapMount.AnyCapDef]
  views : Array[
    (String, (@UiHost.UiHostSession[Node]) -> @UiHostCore.HostCustomViewSpec[Node]),
  ]
  allow_system_view_override : Bool
  kit_defs : Array[
    (@UiKitAuthoring.ComponentRegistry) -> Result[
      Unit,
      @UiKitAuthoring.RegisterError,
    ],
  ]
  kit_handlers : Array[(String, @UiKitHost.KitComponentHandler)]
  system_components : Array[String]
  extensions : @CapMount.ExtensionBag
}

///|
/// Lift a stateless view factory `() -> HostCustomViewSpec[Node]` into `FeaturePlugin.views`.
pub fn[Node] stateless_view(
  name : String,
  make : () -> @UiHostCore.HostCustomViewSpec[Node],
) -> (
  String,
  (@UiHost.UiHostSession[Node]) -> @UiHostCore.HostCustomViewSpec[Node],
) {
  (name, fn(_) { make() })
}

///|
pub fn[Node] FeaturePlugin::new(
  name~ : String,
  version~ : String = "0.1.0",
  caps~ : Array[@CapMount.AnyCapDef] = [],
  views~ : Array[
    (String, (@UiHost.UiHostSession[Node]) -> @UiHostCore.HostCustomViewSpec[Node]),
  ] = [],
  allow_system_view_override~ : Bool = false,
  kit_defs~ : Array[
    (@UiKitAuthoring.ComponentRegistry) -> Result[
      Unit,
      @UiKitAuthoring.RegisterError,
    ],
  ] = [],
  kit_handlers~ : Array[(String, @UiKitHost.KitComponentHandler)] = [],
  system_components~ : Array[String] = [],
  extensions? : @CapMount.ExtensionBag,
) -> FeaturePlugin[Node] {
  let bag = match extensions {
    Some(b) => b.copy()
    None => @CapMount.ExtensionBag::new()
  }
  {
    name,
    version,
    caps,
    views,
    allow_system_view_override,
    kit_defs,
    kit_handlers,
    system_components,
    extensions: bag,
  }
}

///|
/// Return a copy of this plugin with `value` attached under typed `tag`.
pub fn[Node, T] FeaturePlugin::with_extension(
  self : FeaturePlugin[Node],
  tag : @CapMount.ExtensionTag[T],
  value : T,
) -> FeaturePlugin[Node] {
  let bag = self.extensions.copy()
  bag.add(tag, value)
  { ..self, extensions: bag }
}

///|
priv struct CapMetaSnapshot {
  ns : String
  ts_ident : String
  schema : @CapMount.CapSchema
}

///|
/// Composable, multi-window-safe, fail-fast registry of `FeaturePlugin[Node]`
/// packages across `CapSession`, `UiHostSession`, and `UiKitGuest::GuestKitOptions`.
pub struct PluginBundle[Node] {
  priv plugins : Array[FeaturePlugin[Node]]
  priv cap_snaps : Array[CapMetaSnapshot]
}

///|
pub fn[Node] PluginBundle::new() -> PluginBundle[Node] {
  { plugins: [], cap_snaps: [], }
}

///|
fn[Node] has_native_view(
  bundle : PluginBundle[Node],
  name : String,
  extra : Array[String],
) -> Bool {
  if extra.contains(name) {
    return true
  }
  for p in bundle.plugins {
    for v in p.views {
      if v.0 == name {
        return true
      }
    }
  }
  false
}

///|
fn[Node] has_kit_handler(
  bundle : PluginBundle[Node],
  tag : String,
  extra : Array[String],
) -> Bool {
  if extra.contains(tag) {
    return true
  }
  for p in bundle.plugins {
    for h in p.kit_handlers {
      if h.0 == tag {
        return true
      }
    }
  }
  false
}

///|

///|
/// Validate `plugin` atomically (name, cap namespaces & TS idents, intra-bundle
/// non-dotted event channels, custom view names, cumulative `kit_defs` dry-run,
/// and `kit_handlers` tags) BEFORE appending to `self`.
pub fn[Node] PluginBundle::add(
  self : PluginBundle[Node],
  plugin : FeaturePlugin[Node],
) -> Result[Unit, PluginError] {
  if plugin.name.is_empty() {
    return Err(InvalidPluginName(plugin.name))
  }
  for existing in self.plugins {
    if existing.name == plugin.name {
      return Err(DuplicatePlugin(plugin.name))
    }
  }
  let new_snaps : Array[CapMetaSnapshot] = []
  for def in plugin.caps {
    let schema = def.schema
    match @CapTable.validate_cap_ns(schema.ns) {
      Ok(_) => ()
      Err(msg) => return Err(InvalidCapNamespace(schema.ns, msg))
    }
    let ts_ident = @CapTable.ts_namespace_ident(schema.ns)
    for prev in self.cap_snaps {
      if prev.ns == schema.ns {
        return Err(DuplicateCapNamespace(schema.ns))
      }
      if prev.ts_ident == ts_ident {
        return Err(DuplicateTsNamespaceIdent(schema.ns, prev.ns, ts_ident))
      }
    }
    for seen in new_snaps {
      if seen.ns == schema.ns {
        return Err(DuplicateCapNamespace(schema.ns))
      }
      if seen.ts_ident == ts_ident {
        return Err(DuplicateTsNamespaceIdent(schema.ns, seen.ns, ts_ident))
      }
    }
    // Check un-namespaced channel collisions across non-dotted namespaces.
    if !schema.ns.contains(".") {
      for ev in schema.events {
        for prev in self.cap_snaps {
          if !prev.ns.contains(".") && prev.schema.event(ev.channel) is Some(_) {
            return Err(ConflictingEventChannel(schema.ns, prev.ns, ev.channel))
          }
        }
        for seen in new_snaps {
          if !seen.ns.contains(".") && seen.schema.event(ev.channel) is Some(_) {
            return Err(ConflictingEventChannel(schema.ns, seen.ns, ev.channel))
          }
        }
      }
    }
    new_snaps.push({ ns: schema.ns, ts_ident, schema, })
  }
  let seen_views : Array[String] = []
  for v in plugin.views {
    let name = v.0
    match
      validate_custom_view_name(
        name,
        allow_system_override=plugin.allow_system_view_override,
      ) {
      Ok(_) => ()
      Err(e) => return Err(e)
    }
    if has_native_view(self, name, seen_views) {
      return Err(DuplicateNativeView(name))
    }
    seen_views.push(name)
  }
  let seen_handlers : Array[String] = []
  for entry in plugin.kit_handlers {
    match @UiKitAuthoring.validate_component_name(entry.0) {
      Ok(_) => ()
      Err(e) => return Err(InvalidKitHandlerTag(entry.0, e))
    }
    if has_kit_handler(self, entry.0, seen_handlers) {
      return Err(DuplicateKitHandler(entry.0))
    }
    seen_handlers.push(entry.0)
  }
  // Dry-run cumulative `kit_defs` against a fresh host catalog to fail fast on conflicts.
  if !plugin.kit_defs.is_empty() {
    let reg = @UiKitHost.host_catalog_registry()
    for p in self.plugins {
      for installer in p.kit_defs {
        match installer(reg) {
          Ok(_) => ()
          Err(e) => return Err(KitEnvError(e))
        }
      }
    }
    for installer in plugin.kit_defs {
      match installer(reg) {
        Ok(_) => ()
        Err(e) => return Err(KitEnvError(e))
      }
    }
  }
  self.plugins.push(plugin)
  for s in new_snaps {
    self.cap_snaps.push(s)
  }
  Ok(())
}

///|
pub fn[Node] PluginBundle::plugin_names(
  self : PluginBundle[Node],
) -> Array[String] {
  self.plugins.map(fn(p) { p.name })
}

///|
pub fn[Node] PluginBundle::cap_namespaces(
  self : PluginBundle[Node],
) -> Array[String] {
  self.cap_snaps.map(fn(s) { s.ns })
}

///|
pub fn[Node] PluginBundle::native_view_names(
  self : PluginBundle[Node],
) -> Array[String] {
  let out : Array[String] = []
  for p in self.plugins {
    for v in p.views {
      out.push(v.0)
    }
  }
  out
}

///|
pub fn[Node] PluginBundle::kit_handler_tags(
  self : PluginBundle[Node],
) -> Array[String] {
  let out : Array[String] = []
  for p in self.plugins {
    for h in p.kit_handlers {
      out.push(h.0)
    }
  }
  out
}

///|
pub fn[Node, T] PluginBundle::extensions(
  self : PluginBundle[Node],
  tag : @CapMount.ExtensionTag[T],
) -> Array[T] {
  let out : Array[T] = []
  for p in self.plugins {
    for ext in p.extensions.get_all(tag) {
      out.push(ext)
    }
  }
  out
}

///|
/// Atomically pre-flight and mount fresh capability instances into `caps`.
/// Safe to invoke across multiple independent `CapSession`s. When
/// `skip_existing=true`, namespaces already present on `caps` are left untouched
/// while invalid namespaces or colliding bare event channels still fail fast.
pub fn[Node] PluginBundle::install_caps(
  self : PluginBundle[Node],
  caps : @CapSession.CapSession,
  replace~ : Bool = false,
  skip_existing~ : Bool = false,
) -> Result[Unit, PluginError] {
  if caps.is_closed() {
    return Err(CapMountFailed("", "session is closed"))
  }
  let skipped : Map[String, Bool] = Map([])
  for snap in self.cap_snaps {
    if caps.mount_by_ns(snap.ns) is Some(_) {
      if skip_existing && !replace {
        skipped[snap.ns] = true
        continue
      }
      if !replace {
        return Err(
          CapMountFailed(snap.ns, "capability already registered: \{snap.ns}"),
        )
      }
    }
    if !snap.ns.contains(".") {
      for ev in snap.schema.events {
        match caps.has_bare_event_channel(ev.channel) {
          Some(owner) if !(replace && owner == snap.ns) =>
            return Err(ConflictingEventChannel(snap.ns, owner, ev.channel))
          _ => ()
        }
      }
    }
  }
  for p in self.plugins {
    for def in p.caps {
      if skipped.contains(def.schema.ns) {
        continue
      }
      let c = def.instantiate()
      match caps.try_mount_erased(c, replace~) {
        Ok(_) => ()
        Err(msg) => return Err(CapMountFailed(c.ns, msg))
      }
    }
  }
  Ok(())
}

///|
/// Register fresh custom view specs (`ui:custom:<name>`) onto `session`.
pub fn[Node] PluginBundle::install_views(
  self : PluginBundle[Node],
  session : @UiHost.UiHostSession[Node],
) -> Unit {
  for p in self.plugins {
    for v in p.views {
      session.define_view(v.0, (v.1)(session))
    }
  }
}

///|
/// Register fresh custom view specs onto a concrete `NativeViewHost` surface
/// and live `UiHostSession[Int32]`.
pub fn[H : @UiHostCore.NativeViewHost] PluginBundle::install_views_on_host(
  self : PluginBundle[Int32],
  host : H,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  for p in self.plugins {
    for v in p.views {
      @UiHost.define_native_component(host, Some(session), v.0, (v.1)(session))
    }
  }
}

///|
/// Build a `KitEnv` over `host_catalog_registry()` plus all plugin `ComponentDef`
/// installers. Upgrades `"Switch"` opportunistically when `session` has a native
/// `"switch"` view, while honoring explicit `plugin.system_components` under `strict`.
pub fn[Node] PluginBundle::build_kit_env(
  self : PluginBundle[Node],
  session : @UiHost.UiHostSession[Node],
  skin? : @UiKitSkinCore.Skin,
  strict~ : Bool = true,
) -> Result[@UiKitAuthoring.KitEnv, PluginError] {
  let reg = @UiKitHost.host_catalog_registry()
  for p in self.plugins {
    for installer in p.kit_defs {
      match installer(reg) {
        Ok(_) => ()
        Err(e) => return Err(KitEnvError(e))
      }
    }
  }
  let explicit_sys : Array[String] = []
  for p in self.plugins {
    for c in p.system_components {
      if !explicit_sys.contains(c) {
        explicit_sys.push(c)
      }
    }
  }
  let mut env = match
    @UiKitHost.authoring_system_env(
      session,
      skin?,
      registry=reg,
      components=explicit_sys,
      strict~,
    ) {
    Ok(e) => e
    Err(e) => return Err(KitEnvError(e))
  }
  if !explicit_sys.contains("Switch") && session.has_native_view("switch") {
    match env.with_binding("Switch", @UiKitAuthoring.Realization::System) {
      Ok(upgraded) => env = upgraded
      Err(_) => ()
    }
  }
  Ok(env)
}

///|
/// Assemble `GuestKitOptions` for `UiKitGuest::try_components_with`.
pub fn[Node] PluginBundle::guest_kit_options(
  self : PluginBundle[Node],
  session : @UiHost.UiHostSession[Node],
  skin? : @UiKitSkinCore.Skin,
  strict~ : Bool = true,
) -> Result[@UiKitGuest.GuestKitOptions, PluginError] {
  let kit_env = match self.build_kit_env(session, skin?, strict~) {
    Ok(env) => env
    Err(e) => return Err(e)
  }
  let custom_handlers : Array[(String, @UiKitHost.KitComponentHandler)] = []
  for p in self.plugins {
    for h in p.kit_handlers {
      custom_handlers.push(h)
    }
  }
  Ok(@UiKitGuest.GuestKitOptions::new(kit_env~, custom_handlers~))
}

///|
/// Generate combined TypeScript declarations (`HostCaps` + namespaces) for all
/// plugin capabilities in registration order without instantiating OS hosts.
pub fn[Node] PluginBundle::to_host_caps_dts(
  self : PluginBundle[Node],
  header? : String,
) -> String {
  let schemas = self.cap_snaps.map(fn(s) { s.schema })
  @CapMount.render_host_caps_dts_from_schemas(schemas, header?)
}

///|
/// Generate `(ns, source)` MoonBit `--target js` guest facades for all plugin
/// capabilities in registration order without instantiating OS hosts.
pub fn[Node] PluginBundle::to_mbt_js_facades(
  self : PluginBundle[Node],
  zero_copy_input_bytes~ : Bool = false,
) -> Array[(String, String)] {
  self.cap_snaps.map(fn(s) {
    (s.ns, s.schema.to_mbt_js_facade(zero_copy_input_bytes~))
  })
}

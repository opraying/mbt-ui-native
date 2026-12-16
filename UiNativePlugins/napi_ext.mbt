///|
/// Re-export `NapiAddonDecl` and `napi_addon_ext` from `opraying/caps-ui/PluginSpec`.
pub using @PluginSpec {type NapiAddonDecl, napi_addon_ext}

///|
/// Return all N-API addon declarations attached across plugins in registration order.
pub fn[Node] PluginBundle::napi_addons(
  self : PluginBundle[Node],
) -> Array[NapiAddonDecl] {
  self.extensions(napi_addon_ext)
}

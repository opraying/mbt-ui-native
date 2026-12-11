///|
/// Portable `opraying/ui-kit` component re-exports & styled wrappers layered over
/// `UiNative` + `DesignSystemSpec`. Use these when building cross-platform
/// Tailwind-styled UIs (`ChromeMode::Styled`), alongside OS-native controls in
/// `widgets.mbt` / `UiNativeSystem`.

///|
pub using @UiKitBehaviors {
  type PresencePhase,
  type OpenChangeReason,
  type OverlayKind,
}

///|
pub using @UiKitSkinCore {
  type Skin,
  type SkinPalette,
  type SemanticPalette,
  part_class,
  default_skin,
  default_design,
  resolve_palette,
  with_base_parts,
}

///|
pub using @UiKitSpec {type ComponentSpec, type SlotSpec, component_catalog_json}

///|
/// The component facade (P3/P4b): prefix-free thin functions from
/// `opraying/ui-kit/UiKitComponents`, one registry entry each (the binding
/// in the nearest `KitEnv` selects the realization). Components whose
/// names are taken by the OS-native element builders of this package
/// (`button`, `switch`, `checkbox`, `slider`, `progress`, `popover`,
/// `menu`) are used as `@UiKitComponents.<name>` directly.
pub using @UiKitComponents {
  badge,
  card,
  tabs,
  input,
  text_area,
  field,
  separator,
  callout,
  skeleton,
  avatar,
  kbd,
  radio_group,
  toggle_group,
  accordion,
  sheet,
  tooltip,
  select,
  toast,
  breadcrumb,
  pagination,
  empty_state,
  combobox,
  command_palette,
  data_table,
  tree_view,
  dialog,
}

///|
/// Workbench shells (not catalog components).
pub using @UiKit {
  type SidebarNavSection,
  split_view,
  sidebar_shell,
  toast_region,
}

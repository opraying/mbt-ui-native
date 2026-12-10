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
pub using @UiKitRecipes {
  type KitPreset,
  type SemanticPalette,
  kit_design_system,
  kit_design_system_by_name,
  with_kit_parts,
  part_class,
  active_design_system,
  active_design_system_peek,
  set_active_design_system,
  active_dark,
  active_dark_peek,
  set_active_dark,
  active_window_active,
  active_window_active_peek,
  set_active_window_active,
  reset_active_theme,
  active_part_class,
}

///|
pub using @UiKitSpec {type ComponentSpec, type SlotSpec, component_catalog_json}

///|
pub using @UiKit {
  type AccordionItem,
  type MenuItemSpec,
  type DataTableColumn,
  type DataTableRow,
  type TreeViewRow,
  type SidebarNavSection,
  badge,
  card,
  tabs,
  callout,
  skeleton,
  avatar,
  kbd,
  accordion,
  dialog,
  sheet,
  tooltip,
  select,
  toast,
  toast_region,
  breadcrumb,
  pagination,
  empty_state,
  combobox,
  command_palette,
  data_table,
  tree_view,
  split_view,
  sidebar_shell,
  radio_group,
  toggle_group,
  field,
  textarea,
  separator,
}

///|
/// Styled cross-platform Button (`@UiKit.button` wrapper; avoids collision with OS-native `@UiNative.button`).
pub fn[Msg, R] kit_button(
  label : String,
  design~ : DesignSystemSpec = active_design_system(),
  variant~ : String = "primary",
  size~ : String = "md",
  disabled~ : Bool = false,
  on_press? : Msg,
  label_class~ : String = "",
  trailing~ : String = "",
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiKit.button(
    label,
    design~,
    variant~,
    size~,
    disabled~,
    on_press?,
    label_class~,
    trailing~,
    extra_class~,
    testid?,
    key?,
  )
}

///|
/// Styled single-line input (`@UiKit.input` wrapper; avoids collision with OS-native `@UiNative.text_field`).
pub fn[Msg, R] kit_input(
  value~ : String = "",
  placeholder~ : String = "",
  input_type~ : String = "text",
  design~ : DesignSystemSpec = active_design_system(),
  disabled~ : Bool = false,
  invalid~ : Bool = false,
  on_input? : (String) -> Msg,
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiKit.input(
    value~,
    placeholder~,
    input_type~,
    design~,
    disabled~,
    invalid~,
    on_input?,
    extra_class~,
    testid?,
    key?,
  )
}

///|
/// Styled Slider (`@UiKit.slider` wrapper; avoids collision with OS-native `@UiNative.slider`).
pub fn[Msg, R] kit_slider(
  value~ : Double,
  min~ : Double = 0.0,
  max~ : Double = 100.0,
  step? : Double,
  design~ : DesignSystemSpec = active_design_system(),
  disabled~ : Bool = false,
  label~ : String = "",
  on_change? : (Double) -> Msg,
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiKit.slider(
    value~,
    min~,
    max~,
    step?,
    design~,
    disabled~,
    label~,
    on_change?,
    extra_class~,
    testid?,
    key?,
  )
}

///|
/// Styled Progress bar (`@UiKit.progress` wrapper; avoids collision with OS-native `@UiNative.progress`).
pub fn[Msg, R] kit_progress(
  value~ : Double = 0.0,
  indeterminate~ : Bool = false,
  label~ : String = "",
  design~ : DesignSystemSpec = active_design_system(),
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiKit.progress(
    value~,
    indeterminate~,
    label~,
    design~,
    extra_class~,
    testid?,
    key?,
  )
}

///|
/// Styled Switch toggle (`@UiKit.switch_toggle` wrapper).
pub fn[Msg, R] kit_switch(
  checked~ : Bool,
  design~ : DesignSystemSpec = active_design_system(),
  disabled~ : Bool = false,
  label~ : String = "",
  on_toggle? : Msg,
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiKit.switch_toggle(
    checked~,
    design~,
    disabled~,
    label~,
    on_toggle?,
    extra_class~,
    testid?,
    key?,
  )
}

///|
/// Styled Checkbox (`@UiKit.checkbox` wrapper).
pub fn[Msg, R] kit_checkbox(
  checked~ : Bool,
  label~ : String,
  design~ : DesignSystemSpec = active_design_system(),
  disabled~ : Bool = false,
  on_toggle? : Msg,
  label_class~ : String = "",
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiKit.checkbox(
    checked~,
    label~,
    design~,
    disabled~,
    on_toggle?,
    label_class~,
    extra_class~,
    testid?,
    key?,
  )
}

///|
/// Styled Popover (`@UiKit.popover` wrapper; avoids collision with OS-native `@UiNative.popover`).
pub fn[Msg, R] kit_popover(
  children : ArrayView[@Ui.ViewNode[Msg, R]],
  open~ : Bool,
  phase? : PresencePhase,
  design~ : DesignSystemSpec = active_design_system(),
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiKit.popover(children, open~, phase?, design~, extra_class~, testid?, key?)
}

///|
/// Styled Menu popup (`@UiKit.menu` wrapper; avoids collision with `@UiNative.menu_button`).
pub fn[Msg, R] kit_menu(
  items : ArrayView[MenuItemSpec],
  open~ : Bool = true,
  highlighted~ : String = "",
  design~ : DesignSystemSpec = active_design_system(),
  on_select? : (String) -> Msg,
  extra_class~ : String = "",
  testid? : String,
  key? : String,
) -> @Ui.ViewNode[Msg, R] {
  @UiKit.menu(
    items,
    open~,
    highlighted~,
    design~,
    on_select?,
    extra_class~,
    testid?,
    key?,
  )
}

///|
/// Thin re-export bridge delegating all OS-native system controls & layout descriptors
/// to Layer 4 `opraying/ui-kit/UiKitSystem` (zero duplicate implementation).

///|
pub using @UiKitSystem {
  type Align,
  type ColorToken,
  type Insets,
  type Justify,
  type NativeDateMode,
  type SurfaceToken,
  type SystemBezel,
  type SystemControlSize,
  activity_indicator,
  button,
  checkbox,
  color_well,
  date_picker,
  divider,
  dyn_progress,
  glass_view,
  link,
  menu_button,
  popover,
  popup_select,
  progress,
  radio,
  refresh_control,
  search_field,
  secure_field,
  segmented,
  slider,
  stepper,
  switch,
  switch_toggle,
  text_area,
  text_field,
}

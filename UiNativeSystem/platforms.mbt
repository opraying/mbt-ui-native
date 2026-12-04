///|
/// Per-OS idiomatic standalone native widget presets (`macOS AppKit`, `iOS UIKit`,
/// `Android Views`, `Linux GTK4`, `Windows Win32`). All schedule directly through
/// `UiNativeReconciler` + Taffy with `ChromeMode::System` and zero Tailwind classes.

// --- macOS AppKit ---

///|
pub fn[Msg, R] macos_push_button(
  title : String,
  on_press~ : Msg,
  control_size? : SystemControlSize,
  accent~ : Bool = false,
  symbol? : String,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  button(
    title,
    on_press~,
    bezel=if accent { AccentPush } else { Push },
    control_size?,
    symbol?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] macos_glass_button(
  title : String,
  on_press~ : Msg,
  control_size? : SystemControlSize,
  tint? : @UiNative.ColorToken,
  symbol? : String,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  button(
    title,
    on_press~,
    bezel=Glass,
    control_size?,
    symbol?,
    tint?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] macos_toolbar_button(
  title : String,
  on_press~ : Msg,
  symbol? : String,
  control_size? : SystemControlSize,
  disabled? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  button(
    title,
    on_press~,
    bezel=Toolbar,
    control_size?,
    symbol?,
    disabled?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] macos_inline_button(
  title : String,
  on_press~ : Msg,
  control_size? : SystemControlSize,
  disabled? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  button(
    title,
    on_press~,
    bezel=Inline,
    control_size?,
    disabled?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] macos_switch(
  checked~ : Bool,
  on_change~ : (Bool) -> Msg,
  title? : String,
  control_size? : SystemControlSize,
  disabled? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  switch(checked~, on_change~, title?, control_size?, disabled?, key?, testid?)
}

///|
pub fn[Msg, R] macos_checkbox(
  title : String,
  checked~ : Bool,
  on_change~ : (Bool) -> Msg,
  control_size? : SystemControlSize,
  disabled? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  checkbox(title, checked~, on_change~, control_size?, disabled?, key?, testid?)
}

///|
pub fn[Msg, R] macos_slider(
  value~ : Double,
  on_change~ : (Double) -> Msg,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  step? : Double,
  control_size? : SystemControlSize,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  slider(
    value~,
    on_change~,
    min~,
    max~,
    step?,
    control_size?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] macos_segmented(
  items : ArrayView[(String, String)],
  selected~ : String,
  on_change~ : (String) -> Msg,
  control_size? : SystemControlSize,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  segmented(
    items,
    selected~,
    on_change~,
    control_size?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] macos_pop_up_button(
  title : String,
  items : ArrayView[(String, String)],
  on_select~ : (String) -> Msg,
  control_size? : SystemControlSize,
  disabled? : Bool,
  width? : Double,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  menu_button(
    title,
    items,
    on_select~,
    control_size?,
    disabled?,
    width?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] macos_search_field(
  value~ : String,
  on_edit~ : (String) -> Msg,
  placeholder? : String,
  on_submit? : (String) -> Msg,
  control_size? : SystemControlSize,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  search_field(
    value~,
    on_edit~,
    placeholder?,
    on_submit?,
    control_size?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] macos_progress_indicator(
  value? : Double,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  indeterminate~ : Bool = false,
  control_size? : SystemControlSize,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  progress(
    value?,
    min~,
    max~,
    indeterminate~,
    control_size?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

// --- iOS UIKit ---

///|
pub fn[Msg, R] ios_button(
  title : String,
  on_press~ : Msg,
  bezel~ : SystemBezel = Plain,
  tint? : @UiNative.ColorToken,
  symbol? : String,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  button(
    title,
    on_press~,
    bezel~,
    symbol?,
    tint?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ios_filled_button(
  title : String,
  on_press~ : Msg,
  tint? : @UiNative.ColorToken,
  symbol? : String,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  button(
    title,
    on_press~,
    bezel=Filled,
    symbol?,
    tint?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ios_tinted_button(
  title : String,
  on_press~ : Msg,
  tint? : @UiNative.ColorToken,
  symbol? : String,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  button(
    title,
    on_press~,
    bezel=Tinted,
    symbol?,
    tint?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ios_switch(
  checked~ : Bool,
  on_change~ : (Bool) -> Msg,
  tint? : @UiNative.ColorToken,
  disabled? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  switch(checked~, on_change~, tint?, disabled?, key?, testid?)
}

///|
pub fn[Msg, R] ios_slider(
  value~ : Double,
  on_change~ : (Double) -> Msg,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  tint? : @UiNative.ColorToken,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  slider(
    value~,
    on_change~,
    min~,
    max~,
    tint?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ios_segmented(
  items : ArrayView[(String, String)],
  selected~ : String,
  on_change~ : (String) -> Msg,
  tint? : @UiNative.ColorToken,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  segmented(
    items,
    selected~,
    on_change~,
    tint?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ios_search_bar(
  value~ : String,
  on_edit~ : (String) -> Msg,
  placeholder? : String,
  on_submit? : (String) -> Msg,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  search_field(
    value~,
    on_edit~,
    placeholder?,
    on_submit?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] ios_activity_indicator(
  animating~ : Bool = true,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  activity_indicator(animating~, key?, testid?)
}

///|
pub fn[Msg, R] ios_refresh_control(
  refreshing~ : Bool,
  on_refresh~ : Msg,
  title? : String,
  tint? : @UiNative.ColorToken,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  refresh_control(refreshing~, on_refresh~, title?, tint?, key?, testid?)
}

///|
pub fn[Msg, R] ios_progress_view(
  value? : Double,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  tint? : @UiNative.ColorToken,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  progress(value?, min~, max~, tint?, width?, grow?, key?, testid?)
}

// --- Android Views / Material ---

///|
pub fn[Msg, R] android_button(
  title : String,
  on_press~ : Msg,
  tint? : @UiNative.ColorToken,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  button(
    title,
    on_press~,
    bezel=Filled,
    tint?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] android_switch(
  checked~ : Bool,
  on_change~ : (Bool) -> Msg,
  title? : String,
  tint? : @UiNative.ColorToken,
  disabled? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  switch(checked~, on_change~, title?, tint?, disabled?, key?, testid?)
}

///|
pub fn[Msg, R] android_checkbox(
  title : String,
  checked~ : Bool,
  on_change~ : (Bool) -> Msg,
  tint? : @UiNative.ColorToken,
  disabled? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  checkbox(title, checked~, on_change~, tint?, disabled?, key?, testid?)
}

///|
pub fn[Msg, R] android_seek_bar(
  value~ : Double,
  on_change~ : (Double) -> Msg,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  step? : Double,
  tint? : @UiNative.ColorToken,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  slider(
    value~,
    on_change~,
    min~,
    max~,
    step?,
    tint?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] android_spinner(
  title : String,
  items : ArrayView[(String, String)],
  on_select~ : (String) -> Msg,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  menu_button(title, items, on_select~, disabled?, width?, grow?, key?, testid?)
}

///|
pub fn[Msg, R] android_search_view(
  value~ : String,
  on_edit~ : (String) -> Msg,
  placeholder? : String,
  on_submit? : (String) -> Msg,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  search_field(
    value~,
    on_edit~,
    placeholder?,
    on_submit?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] android_progress_bar(
  value? : Double,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  indeterminate~ : Bool = false,
  tint? : @UiNative.ColorToken,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  progress(
    value?,
    min~,
    max~,
    indeterminate~,
    tint?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

// --- Linux GTK4 & Windows Win32 ---

///|
pub fn[Msg, R] gtk_button(
  title : String,
  on_press~ : Msg,
  bezel~ : SystemBezel = Push,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  button(title, on_press~, bezel~, disabled?, width?, grow?, key?, testid?)
}

///|
pub fn[Msg, R] gtk_switch(
  checked~ : Bool,
  on_change~ : (Bool) -> Msg,
  disabled? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  switch(checked~, on_change~, disabled?, key?, testid?)
}

///|
pub fn[Msg, R] gtk_check_button(
  title : String,
  checked~ : Bool,
  on_change~ : (Bool) -> Msg,
  disabled? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  checkbox(title, checked~, on_change~, disabled?, key?, testid?)
}

///|
pub fn[Msg, R] gtk_scale(
  value~ : Double,
  on_change~ : (Double) -> Msg,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  step? : Double,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  slider(
    value~,
    on_change~,
    min~,
    max~,
    step?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] gtk_drop_down(
  title : String,
  items : ArrayView[(String, String)],
  on_select~ : (String) -> Msg,
  disabled? : Bool,
  width? : Double,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  menu_button(title, items, on_select~, disabled?, width?, key?, testid?)
}

///|
pub fn[Msg, R] gtk_search_entry(
  value~ : String,
  on_edit~ : (String) -> Msg,
  placeholder? : String,
  on_submit? : (String) -> Msg,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  search_field(
    value~,
    on_edit~,
    placeholder?,
    on_submit?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] gtk_progress_bar(
  value? : Double,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  indeterminate~ : Bool = false,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  progress(value?, min~, max~, indeterminate~, width?, grow?, key?, testid?)
}

///|
pub fn[Msg, R] win32_button(
  title : String,
  on_press~ : Msg,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  button(title, on_press~, bezel=Push, disabled?, width?, grow?, key?, testid?)
}

///|
pub fn[Msg, R] win32_check_box(
  title : String,
  checked~ : Bool,
  on_change~ : (Bool) -> Msg,
  disabled? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  checkbox(title, checked~, on_change~, disabled?, key?, testid?)
}

///|
pub fn[Msg, R] win32_track_bar(
  value~ : Double,
  on_change~ : (Double) -> Msg,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  step? : Double,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  slider(
    value~,
    on_change~,
    min~,
    max~,
    step?,
    disabled?,
    width?,
    grow?,
    key?,
    testid?,
  )
}

///|
pub fn[Msg, R] win32_combo_box(
  title : String,
  items : ArrayView[(String, String)],
  on_select~ : (String) -> Msg,
  disabled? : Bool,
  width? : Double,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  menu_button(title, items, on_select~, disabled?, width?, key?, testid?)
}

///|
pub fn[Msg, R] win32_progress_bar(
  value? : Double,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  indeterminate~ : Bool = false,
  width? : Double,
  grow? : Bool,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  progress(value?, min~, max~, indeterminate~, width?, grow?, key?, testid?)
}

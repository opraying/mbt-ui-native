// ---------------------------------------------------------------------------
// Platform-guarded low-level Win32 HWND helpers (user32 / kernel32).
// All non-Windows targets compile clean no-op stubs so host `moon check` /
// `moon test` succeed on macOS and Linux with 0 warnings.
// ---------------------------------------------------------------------------

///|
#cfg(platform="windows")
extern "C" fn w32_get_module_handle_w(name : UInt64) -> UInt64 = "GetModuleHandleW"

///|
#cfg(platform="windows")
extern "C" fn w32_create_window_ex_w(
  ex_style : UInt32,
  class_name : UInt64,
  window_name : UInt64,
  style : UInt32,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  parent : UInt64,
  menu : UInt64,
  hinstance : UInt64,
  param : UInt64,
) -> UInt64 = "CreateWindowExW"

///|
#cfg(platform="windows")
extern "C" fn w32_destroy_window(hwnd : UInt64) -> Int32 = "DestroyWindow"

///|
#cfg(platform="windows")
extern "C" fn w32_move_window(
  hwnd : UInt64,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  repaint : Int32,
) -> Int32 = "MoveWindow"

///|
#cfg(platform="windows")
extern "C" fn w32_set_window_pos(
  hwnd : UInt64,
  hwnd_insert_after : UInt64,
  x : Int32,
  y : Int32,
  cx : Int32,
  cy : Int32,
  flags : UInt32,
) -> Int32 = "SetWindowPos"

///|
#cfg(platform="windows")
extern "C" fn w32_set_parent(child : UInt64, new_parent : UInt64) -> UInt64 = "SetParent"

///|
#cfg(platform="windows")
extern "C" fn w32_enable_window(hwnd : UInt64, enable : Int32) -> Int32 = "EnableWindow"

///|
#cfg(platform="windows")
extern "C" fn w32_set_focus(hwnd : UInt64) -> UInt64 = "SetFocus"

///|
#cfg(platform="windows")
extern "C" fn w32_send_message_w(
  hwnd : UInt64,
  msg : UInt32,
  wp : UInt64,
  lp : Int64,
) -> Int64 = "SendMessageW"

///|
#cfg(platform="windows")
extern "C" fn w32_invalidate_rect(
  hwnd : UInt64,
  rect : UInt64,
  erase : Int32,
) -> Int32 = "InvalidateRect"

///|
#cfg(platform="windows")
extern "C" fn w32_create_round_rect_rgn(
  x1 : Int32,
  y1 : Int32,
  x2 : Int32,
  y2 : Int32,
  cx : Int32,
  cy : Int32,
) -> UInt64 = "CreateRoundRectRgn"

///|
#cfg(platform="windows")
extern "C" fn w32_set_window_rgn(
  hwnd : UInt64,
  hrgn : UInt64,
  redraw : Int32,
) -> Int32 = "SetWindowRgn"

///|
#cfg(platform="windows")
extern "C" fn w32_delete_object(ho : UInt64) -> Int32 = "DeleteObject"

///|
#cfg(platform="windows")
extern "C" fn w32_get_window_long_ptr_w(hwnd : UInt64, index : Int32) -> Int64 = "GetWindowLongPtrW"

///|
#cfg(platform="windows")
extern "C" fn w32_set_window_long_ptr_w(
  hwnd : UInt64,
  index : Int32,
  new_val : Int64,
) -> Int64 = "SetWindowLongPtrW"

///|
#cfg(platform="windows")
#borrow(pt_buf)
extern "C" fn w32_screen_to_client(
  hwnd : UInt64,
  pt_buf : FixedArray[Byte],
) -> Int32 = "ScreenToClient"

///|
#cfg(platform="windows")
fn win32_create_child_hwnd(
  ex_style : UInt32,
  class_name : String,
  text : String,
  style : UInt32,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  parent : UInt64,
  cmd_id : Int32,
) -> UInt64 {
  if parent == 0UL {
    return 0UL
  }
  let hinst = w32_get_module_handle_w(0UL)
  @Win32Runtime.with_wide_cstr(class_name, fn(cls_ptr) {
    @Win32Runtime.with_wide_cstr(text, fn(txt_ptr) {
      w32_create_window_ex_w(
        ex_style,
        cls_ptr,
        txt_ptr,
        style,
        x,
        y,
        w,
        h,
        parent,
        cmd_id.to_uint64(),
        hinst,
        0UL,
      )
    })
  })
}

///|
#cfg(not(platform="windows"))
fn win32_create_child_hwnd(
  ex_style : UInt32,
  class_name : String,
  text : String,
  style : UInt32,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  parent : UInt64,
  cmd_id : Int32,
) -> UInt64 {
  ignore(ex_style)
  ignore(class_name)
  ignore(text)
  ignore(style)
  ignore(x)
  ignore(y)
  ignore(w)
  ignore(h)
  ignore(parent)
  ignore(cmd_id)
  0UL
}

///|
#cfg(platform="windows")
fn win32_destroy_hwnd(hwnd : UInt64) -> Unit {
  if hwnd != 0UL {
    ignore(w32_destroy_window(hwnd))
  }
}

///|
#cfg(not(platform="windows"))
fn win32_destroy_hwnd(hwnd : UInt64) -> Unit {
  ignore(hwnd)
}

///|
#cfg(platform="windows")
fn win32_move_hwnd(
  hwnd : UInt64,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
) -> Unit {
  if hwnd != 0UL {
    ignore(w32_move_window(hwnd, x, y, w, h, 1))
  }
}

///|
#cfg(not(platform="windows"))
fn win32_move_hwnd(
  hwnd : UInt64,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
) -> Unit {
  ignore(hwnd)
  ignore(x)
  ignore(y)
  ignore(w)
  ignore(h)
}

///|
#cfg(platform="windows")
fn win32_bring_hwnd_to_front(hwnd : UInt64) -> Unit {
  if hwnd != 0UL {
    // HWND_TOP = 0, SWP_NOSIZE (0x0001) | SWP_NOMOVE (0x0002) | SWP_NOACTIVATE (0x0010)
    ignore(w32_set_window_pos(hwnd, 0UL, 0, 0, 0, 0, 0x0013U))
  }
}

///|
#cfg(not(platform="windows"))
fn win32_bring_hwnd_to_front(hwnd : UInt64) -> Unit {
  ignore(hwnd)
}

///|
#cfg(platform="windows")
fn win32_set_parent_hwnd(child : UInt64, parent : UInt64) -> Unit {
  if child != 0UL && parent != 0UL {
    ignore(w32_set_parent(child, parent))
  }
}

///|
#cfg(not(platform="windows"))
fn win32_set_parent_hwnd(child : UInt64, parent : UInt64) -> Unit {
  ignore(child)
  ignore(parent)
}

///|
#cfg(platform="windows")
fn win32_enable_hwnd(hwnd : UInt64, enabled : Bool) -> Unit {
  if hwnd != 0UL {
    ignore(w32_enable_window(hwnd, if enabled { 1 } else { 0 }))
  }
}

///|
#cfg(not(platform="windows"))
fn win32_enable_hwnd(hwnd : UInt64, enabled : Bool) -> Unit {
  ignore(hwnd)
  ignore(enabled)
}

///|
#cfg(platform="windows")
fn win32_focus_hwnd(hwnd : UInt64) -> Unit {
  if hwnd != 0UL {
    ignore(w32_set_focus(hwnd))
  }
}

///|
#cfg(not(platform="windows"))
fn win32_focus_hwnd(hwnd : UInt64) -> Unit {
  ignore(hwnd)
}

///|
#cfg(platform="windows")
fn win32_send_msg(
  hwnd : UInt64,
  msg : UInt32,
  wp : UInt64,
  lp : Int64,
) -> Int64 {
  if hwnd != 0UL {
    w32_send_message_w(hwnd, msg, wp, lp)
  } else {
    0L
  }
}

///|
#cfg(not(platform="windows"))
fn win32_send_msg(
  hwnd : UInt64,
  msg : UInt32,
  wp : UInt64,
  lp : Int64,
) -> Int64 {
  ignore(hwnd)
  ignore(msg)
  ignore(wp)
  ignore(lp)
  0L
}

///|
#cfg(platform="windows")
fn win32_set_cue_banner(hwnd : UInt64, text : String) -> Unit {
  if hwnd != 0UL {
    // EM_SETCUEBANNER = 0x1501, wParam = TRUE (show even when focused)
    @Win32Runtime.with_wide_cstr(text, fn(ptr) {
      ignore(w32_send_message_w(hwnd, 0x1501U, 1UL, ptr.reinterpret_as_int64()))
    })
  }
}

///|
#cfg(not(platform="windows"))
fn win32_set_cue_banner(hwnd : UInt64, text : String) -> Unit {
  ignore(hwnd)
  ignore(text)
}

///|
#cfg(platform="windows")
fn win32_invalidate_hwnd(hwnd : UInt64) -> Unit {
  if hwnd != 0UL {
    ignore(w32_invalidate_rect(hwnd, 0UL, 1))
  }
}

///|
#cfg(not(platform="windows"))
fn win32_invalidate_hwnd(hwnd : UInt64) -> Unit {
  ignore(hwnd)
}

///|
#cfg(platform="windows")
fn win32_apply_round_rgn(
  hwnd : UInt64,
  w_px : Int32,
  h_px : Int32,
  radius_px : Int32,
) -> Unit {
  if hwnd == 0UL {
    return
  }
  if radius_px > 0 && w_px > 0 && h_px > 0 {
    let diam = radius_px * 2
    let hrgn = w32_create_round_rect_rgn(0, 0, w_px + 1, h_px + 1, diam, diam)
    if hrgn != 0UL {
      if w32_set_window_rgn(hwnd, hrgn, 1) == 0 {
        ignore(w32_delete_object(hrgn))
      }
    }
  } else {
    ignore(w32_set_window_rgn(hwnd, 0UL, 1))
  }
}

///|
#cfg(not(platform="windows"))
fn win32_apply_round_rgn(
  hwnd : UInt64,
  w_px : Int32,
  h_px : Int32,
  radius_px : Int32,
) -> Unit {
  ignore(hwnd)
  ignore(w_px)
  ignore(h_px)
  ignore(radius_px)
}

///|
#cfg(platform="windows")
fn win32_set_border_style(hwnd : UInt64, has_border : Bool) -> Unit {
  if hwnd == 0UL {
    return
  }
  // GWL_STYLE = -16, WS_BORDER = 0x00800000
  let cur = w32_get_window_long_ptr_w(hwnd, -16)
  let ws_border : Int64 = 0x0080_0000L
  let next = if has_border { cur | ws_border } else { cur & ws_border.lnot() }
  if next != cur {
    ignore(w32_set_window_long_ptr_w(hwnd, -16, next))
    // SWP_NOMOVE | SWP_NOSIZE | SWP_NOZORDER | SWP_NOACTIVATE | SWP_FRAMECHANGED
    ignore(w32_set_window_pos(hwnd, 0UL, 0, 0, 0, 0, 0x0037U))
  }
}

///|
#cfg(not(platform="windows"))
fn win32_set_border_style(hwnd : UInt64, has_border : Bool) -> Unit {
  ignore(hwnd)
  ignore(has_border)
}

///|
#cfg(platform="windows")
fn win32_screen_to_client_pt(
  hwnd : UInt64,
  sx : Int32,
  sy : Int32,
) -> (Int32, Int32) {
  if hwnd == 0UL {
    return (sx, sy)
  }
  let buf = FixedArray::make(8, b'\x00')
  @Win32Runtime.write_i32_le(buf, 0, sx)
  @Win32Runtime.write_i32_le(buf, 4, sy)
  ignore(w32_screen_to_client(hwnd, buf))
  let cx = @Win32Runtime.read_i32_le_fixed(buf, 0)
  let cy = @Win32Runtime.read_i32_le_fixed(buf, 4)
  @Win32Runtime.keep_alive_fixed(buf)
  (cx, cy)
}

///|
#cfg(not(platform="windows"))
fn win32_screen_to_client_pt(
  hwnd : UInt64,
  sx : Int32,
  sy : Int32,
) -> (Int32, Int32) {
  ignore(hwnd)
  (sx, sy)
}

// ---------------------------------------------------------------------------
// Win32 control style & message constants
// ---------------------------------------------------------------------------

///|
const W32_WM_SETFONT : UInt32 = 0x0030U

///|
const W32_WM_CTLCOLORBTN : UInt32 = 0x0135U

///|
const W32_WM_CTLCOLORSTATIC : UInt32 = 0x0138U

///|
const W32_WM_FLUSH : UInt32 = 0x8001U // WM_APP + 1

///|
const W32_FRAME_TIMER_ID : UInt64 = 0x5733_3201UL

///|
const W32_BS_AUTOCHECKBOX : UInt32 = 0x0003U

///|
const W32_BM_GETCHECK : UInt32 = 0x00F0U

///|
const W32_BM_SETCHECK : UInt32 = 0x00F1U

///|
const W32_BST_UNCHECKED : UInt64 = 0UL

///|
const W32_BST_CHECKED : UInt64 = 1UL

///|
const W32_SS_NOTIFY : UInt32 = 0x0100U

///|
const W32_SS_ETCHEDHORZ : UInt32 = 0x0010U

///|
const W32_SS_ETCHEDVERT : UInt32 = 0x0011U

///|
fn divider_etched_style(vertical : Bool) -> UInt32 {
  if vertical {
    W32_SS_ETCHEDVERT
  } else {
    W32_SS_ETCHEDHORZ
  }
}

///|
const W32_TBS_HORZ : UInt32 = 0x0000U

///|
const W32_TBS_AUTOTICKS : UInt32 = 0x0001U

///|
const W32_TBM_GETPOS : UInt32 = 0x0400U // WM_USER

///|
const W32_TBM_SETPOS : UInt32 = 0x0405U // WM_USER + 5

///|
const W32_TBM_SETRANGEMIN : UInt32 = 0x0407U // WM_USER + 7

///|
const W32_TBM_SETRANGEMAX : UInt32 = 0x0408U // WM_USER + 8

///|
const W32_PBS_SMOOTH : UInt32 = 0x01U

///|
const W32_PBS_MARQUEE : UInt32 = 0x08U

///|
const W32_PBM_SETPOS : UInt32 = 0x0402U // WM_USER + 2

///|
const W32_PBM_SETRANGE32 : UInt32 = 0x0406U // WM_USER + 6

///|
const W32_PBM_SETMARQUEE : UInt32 = 0x040AU // WM_USER + 10

///|
const W32_SLIDER_STEPS : Int32 = 1000

///|
const W32_PROGRESS_STEPS : Int32 = 1000

// ---------------------------------------------------------------------------
// Widget & Node state
// ---------------------------------------------------------------------------

///|
priv enum Win32WidgetKind {
  WRoot(UInt64)
  WPanel(UInt64)
  WScroll(UInt64)
  WDivider(UInt64)
  WPopover(@Winuser.Control, UInt64)
  WLabel(@Winuser.Control)
  WParagraph(@Winuser.Control)
  WIcon(@Winuser.Control)
  WImage(UInt64)
  WButton(@Winuser.Control)
  WRowButton(UInt64, Int32)
  WCheckbox(UInt64, Int32)
  WSwitch(UInt64, Int32)
  WSegmented(UInt64, Array[(String, @Winuser.Control)])
  WMenuButton(@Winuser.Control)
  WTextField(@Winuser.Control)
  WSearchField(@Winuser.Control)
  WSlider(UInt64)
  WProgress(UInt64)
  WRefresh(UInt64)
  WCustom(String, Int32)
}

///|
priv struct Win32Node {
  id : Int32
  kind : @UiNative.NativeKind
  widget : Win32WidgetKind
  mut parent_id : Int32?
  children : Array[Int32]
  mut listener : ((@UiNativeReconciler.NativeEvent) -> Unit)?
  mut syncing : Bool
  mut disposed : Bool
  // Layout frame (dp) & animation transforms (dp)
  mut frame_x : Double
  mut frame_y : Double
  mut frame_w : Double
  mut frame_h : Double
  mut translate_x : Double
  mut translate_y : Double
  mut scale_x : Double
  mut scale_y : Double
  mut opacity : Double
  mut leaf_pad_w : Double
  mut leaf_pad_h : Double
  // Scroll container state (dp)
  mut scroll_x : Double
  mut scroll_y : Double
  mut content_w : Double
  mut content_h : Double
  mut scroll_horizontal : Bool
  mut scroll_vertical : Bool
  // Typography & visual styling
  mut text : String
  mut title : String
  mut symbol : String
  mut placeholder : String
  mut selected : String
  mut checked : Bool
  mut disabled : Bool
  mut variant : String
  mut text_role : @UiNative.TextRole
  mut font_size : Double
  mut font_weight : @UiNative.FontWeight
  mut color : @UiNative.ColorToken
  mut surface : @UiNative.SurfaceToken
  mut pressed_surface : @UiNative.SurfaceToken
  mut hover_surface : @UiNative.SurfaceToken
  mut pressed_opacity : Double
  mut border : Bool
  mut corner_radius : Double
  mut chrome_mode : @FabricStyle.ChromeMode
  mut hidden : Bool
  mut visual_bg : @TailwindTokens.RgbaColor?
  mut visual_text_color : @TailwindTokens.RgbaColor?
  mut visual_tint_color : @TailwindTokens.RgbaColor?
  mut wrap : @UiNative.WrapMode
  mut selectable : Bool
  mut vertical : Bool
  // Numeric controls
  mut min_val : Double
  mut max_val : Double
  mut step_val : Double
  mut num_val : Double
  mut indeterminate : Bool
  // Menu / Segmented items
  mut items : Array[(String, String)]
  // Popover state
  mut popover_open : Bool
  mut popover_w : Double
  mut popover_h : Double
  mut anchor_w : Double
  // Image state
  mut image_dims : (Int32, Int32)?
  mut image_dc : @Wingdi.MemoryDC?
  // Gesture / Hover state
  mut pan_enabled : Bool
  mut pan_threshold : Double
  mut pan_axis : @UiNative.PanAxis
  mut pan_capture : Bool
  mut pan_cancelable : Bool
  mut pan_recognizer : @UiNative.PanRecognizer?
  mut hover_enabled : Bool
  mut hovered : Bool
  mut pressed : Bool
  mut tracked_states : UInt32
  // Testing metadata
  mut testid : String
  mut tooltip : String
}

///|
fn Win32Node::outer_hwnd(self : Win32Node) -> UInt64 {
  match self.widget {
    WRoot(h) => h
    WPanel(h) => h
    WScroll(h) => h
    WDivider(h) => h
    WPopover(btn, _) => btn.hwnd()
    WLabel(c) => c.hwnd()
    WParagraph(c) => c.hwnd()
    WIcon(c) => c.hwnd()
    WImage(h) => h
    WButton(c) => c.hwnd()
    WRowButton(h, _) => h
    WCheckbox(h, _) => h
    WSwitch(h, _) => h
    WSegmented(h, _) => h
    WMenuButton(c) => c.hwnd()
    WTextField(c) => c.hwnd()
    WSearchField(c) => c.hwnd()
    WSlider(h) => h
    WProgress(h) => h
    WRefresh(h) => h
    WCustom(_, _) => 0UL
  }
}

///|
fn Win32Node::container_hwnd(self : Win32Node) -> UInt64 {
  match self.widget {
    WPopover(_, pop_hwnd) => pop_hwnd
    _ => self.outer_hwnd()
  }
}

///|
fn Win32Node::emit(
  self : Win32Node,
  ev : @UiNativeReconciler.NativeEvent,
) -> Unit {
  if self.disposed || self.syncing {
    return
  }
  match self.listener {
    Some(cb) => cb(ev)
    None => ()
  }
}

///|
fn new_win32_node(
  id : Int32,
  kind : @UiNative.NativeKind,
  widget : Win32WidgetKind,
) -> Win32Node {
  {
    id,
    kind,
    widget,
    parent_id: None,
    children: [],
    listener: None,
    syncing: false,
    disposed: false,
    frame_x: 0.0,
    frame_y: 0.0,
    frame_w: 0.0,
    frame_h: 0.0,
    translate_x: 0.0,
    translate_y: 0.0,
    scale_x: 1.0,
    scale_y: 1.0,
    opacity: 1.0,
    leaf_pad_w: 0.0,
    leaf_pad_h: 0.0,
    scroll_x: 0.0,
    scroll_y: 0.0,
    content_w: 0.0,
    content_h: 0.0,
    scroll_horizontal: false,
    scroll_vertical: true,
    text: "",
    title: "",
    symbol: "",
    placeholder: "",
    selected: "",
    checked: false,
    disabled: false,
    variant: "",
    text_role: Body,
    font_size: 13.0,
    font_weight: Regular,
    color: Primary,
    surface: None,
    pressed_surface: None,
    hover_surface: None,
    pressed_opacity: 1.0,
    border: false,
    corner_radius: 0.0,
    chrome_mode: Styled,
    hidden: false,
    visual_bg: None,
    visual_text_color: None,
    visual_tint_color: None,
    wrap: NoWrap,
    selectable: false,
    vertical: false,
    min_val: 0.0,
    max_val: 1.0,
    step_val: 0.0,
    num_val: 0.0,
    indeterminate: false,
    items: [],
    popover_open: false,
    popover_w: 280.0,
    popover_h: 200.0,
    anchor_w: 0.0,
    image_dims: None,
    image_dc: None,
    pan_enabled: false,
    pan_threshold: 6.0,
    pan_axis: Any,
    pan_capture: false,
    pan_cancelable: true,
    pan_recognizer: None,
    hover_enabled: false,
    hovered: false,
    pressed: false,
    tracked_states: 0U,
    testid: "",
    tooltip: "",
  }
}

///|
fn clamp_double(v : Double, lo : Double, hi : Double) -> Double {
  if v < lo {
    lo
  } else if v > hi {
    hi
  } else {
    v
  }
}

///|
fn format_button_caption(title : String, symbol : String) -> String {
  let glyph = sf_symbol_to_unicode_fallback(symbol)
  if !glyph.is_empty() && !title.is_empty() {
    "\{glyph} \{title}"
  } else if !glyph.is_empty() {
    glyph
  } else {
    title
  }
}

// ---------------------------------------------------------------------------
// Win32Surface
// ---------------------------------------------------------------------------

///|
/// Native Windows Desktop `HWND` / Common Controls host surface for
/// `opraying/ui-native`.
///
/// Maps all 25 `@UiNative.NativeKind` widgets and all `NativeProp`s onto real
/// Win32 `Window` / `Control` / Common Controls `HWND`s positioned in physical
/// pixels (`dpi_scale` from `GetDpiForWindow(hwnd) / 96.0`) by
/// `UiNativeReconciler`'s `@Taffy.LayoutTree` engine (`engine_layout = true`).
pub struct Win32Surface {
  priv window : @Winuser.Window
  priv mut next_id : Int32
  priv mut next_cmd_id : Int32
  priv nodes : Map[Int32, Win32Node]
  priv hwnd_to_node : Map[UInt64, Int32]
  priv cmd_to_node : Map[Int32, Int32]
  priv testids : Map[String, Int32]
  priv custom_views : Map[String, @UiNativeReconciler.CustomViewSpec[Int32]]
  priv fonts : Map[String, @Wingdi.GdiObject]
  priv brushes : Map[UInt32, @Wingdi.GdiObject]
  priv subs : Array[@Win32Runtime.Subscription]
  priv mut flush_queue : Array[() -> Unit]
  priv mut flush_scheduled : Bool
  priv mut frame_queue : Array[() -> Unit]
  priv mut frame_timer_active : Bool
  priv mut dpi_scale : Double
  priv mut dark_mode : Bool
  priv mut focused_node : Int32?
  priv mut active_pan_node : Int32?
  priv mut hovered_node : Int32?
  priv mut device_hub : @UiNative.DeviceHub?
  priv mut share_handler : ((String) -> Bool)?
  priv mut relayout_cb : (() -> Unit)?
  priv mut last_clipboard : String
  priv mut last_shared : String
  priv mut vibrate_count : Int32
  priv mut closed : Bool
}

///|
/// Create a `Win32Surface` attached to an existing `@Winuser.Window`.
///
/// Initializes Windows Common Controls (`msctls_trackbar32`,
/// `msctls_progress32`), enables Per-Monitor V2 DPI awareness and DWM
/// immersive dark mode matching `@Winuser.system_is_dark_mode()`, and wires
/// resize, DPI, theme, scroll-wheel, keyboard, mouse/pan, and timer hooks.
pub fn Win32Surface::new(
  window : @Winuser.Window,
  device_hub? : @UiNative.DeviceHub,
) -> Win32Surface {
  ignore(@Winuser.set_process_dpi_awareness_per_monitor_v2())
  ignore(
    @Commctrl.init_common_controls(
      @Commctrl.ICC_BAR_CLASSES |
      @Commctrl.ICC_PROGRESS_CLASS |
      @Commctrl.ICC_STANDARD_CLASSES,
    ),
  )
  let dark = @Winuser.system_is_dark_mode()
  ignore(window.set_immersive_dark_mode(dark))
  let scale = window.dpi_scale() catch { _ => 1.0 }
  let root_hwnd = window.hwnd()
  let root_node = new_win32_node(0, Root, WRoot(root_hwnd))
  root_node.surface = Window
  let nodes : Map[Int32, Win32Node] = Map([])
  nodes[0] = root_node
  let hwnd_to_node : Map[UInt64, Int32] = Map([])
  if root_hwnd != 0UL {
    hwnd_to_node[root_hwnd] = 0
  }
  let surface : Win32Surface = {
    window,
    next_id: 1,
    next_cmd_id: 40000,
    nodes,
    hwnd_to_node,
    cmd_to_node: Map([]),
    testids: Map([]),
    custom_views: Map([]),
    fonts: Map([]),
    brushes: Map([]),
    subs: [],
    flush_queue: [],
    flush_scheduled: false,
    frame_queue: [],
    frame_timer_active: false,
    dpi_scale: if scale > 0.0 {
      scale
    } else {
      1.0
    },
    dark_mode: dark,
    focused_node: None,
    active_pan_node: None,
    hovered_node: None,
    device_hub,
    share_handler: None,
    relayout_cb: None,
    last_clipboard: "",
    last_shared: "",
    vibrate_count: 0,
    closed: false,
  }
  surface.install_window_hooks()
  match device_hub {
    Some(hub) => surface.sync_device_hub(hub)
    None => ()
  }
  surface
}

///|
/// Return the underlying `@Winuser.Window`.
pub fn Win32Surface::window(self : Win32Surface) -> @Winuser.Window {
  self.window
}

///|
/// Return the root node identifier (`0`).
pub fn Win32Surface::root_id(self : Win32Surface) -> Int32 {
  ignore(self)
  0
}

///|
/// Return whether DWM dark mode is currently active on this surface.
pub fn Win32Surface::is_dark_mode(self : Win32Surface) -> Bool {
  self.dark_mode
}

///|
/// Explicitly toggle DWM immersive dark mode and refresh semantic brushes.
pub fn Win32Surface::set_dark_mode(self : Win32Surface, dark : Bool) -> Bool {
  self.dark_mode = dark
  let ok = self.window.set_immersive_dark_mode(dark)
  self.clear_brushes()
  match self.device_hub {
    Some(hub) => hub.set_color_scheme(if dark { Dark } else { Light })
    None => ()
  }
  self.window.invalidate(erase=true) catch {
    _ => ()
  }
  ok
}

///|
/// Attach a `@UiNative.DeviceHub` to receive live Windows dark-mode,
/// viewport/DPI, accessibility (`reduce_motion`), and app lifecycle updates.
pub fn Win32Surface::attach_device_hub(
  self : Win32Surface,
  hub : @UiNative.DeviceHub,
) -> Unit {
  self.device_hub = Some(hub)
  self.sync_device_hub(hub)
}

///|
/// Register a custom native view implementation (`define_view`) for
/// `NativeKind::Custom(name)`.
pub fn Win32Surface::define_view(
  self : Win32Surface,
  name : String,
  spec : @UiNativeReconciler.CustomViewSpec[Int32],
) -> Unit {
  self.custom_views[name] = spec
}

///|
/// Register an optional share callback for `share` host effects on Windows.
pub fn Win32Surface::set_share_handler(
  self : Win32Surface,
  handler : ((String) -> Bool)?,
) -> Unit {
  self.share_handler = handler
}

///|
/// Look up a mounted node ID by its `testid` attribute.
pub fn Win32Surface::node_by_testid(
  self : Win32Surface,
  testid : String,
) -> Int32? {
  self.testids.get(testid)
}

///|
/// Return the Win32 `HWND` (`UInt64`) backing `id`, if any.
pub fn Win32Surface::hwnd_of(self : Win32Surface, id : Int32) -> UInt64? {
  match self.nodes.get(id) {
    Some(node) => {
      let h = node.outer_hwnd()
      if h != 0UL {
        Some(h)
      } else {
        None
      }
    }
    None => None
  }
}

///|
/// Return the last clipboard string written via `copy_clipboard`.
pub fn Win32Surface::last_clipboard(self : Win32Surface) -> String {
  self.last_clipboard
}

///|
/// Return the last share payload sent via `share`.
pub fn Win32Surface::last_shared(self : Win32Surface) -> String {
  self.last_shared
}

///|
/// Return the number of `vibrate` host effects triggered.
pub fn Win32Surface::vibrate_count(self : Win32Surface) -> Int32 {
  self.vibrate_count
}

///|
/// Dispose all window hooks, child `HWND`s, timers, and cached GDI resources.
/// Idempotent.
pub fn Win32Surface::close(self : Win32Surface) -> Unit {
  if self.closed {
    return
  }
  self.closed = true
  self.relayout_cb = None
  if self.frame_timer_active {
    self.frame_timer_active = false
    self.window.kill_timer(W32_FRAME_TIMER_ID) catch {
      _ => ()
    }
  }
  for sub in self.subs {
    sub.cancel()
  }
  self.subs.clear()
  let ids : Array[Int32] = []
  for id, _ in self.nodes {
    if id != 0 {
      ids.push(id)
    }
  }
  for id in ids {
    self.destroy_node(id)
  }
  self.nodes.clear()
  self.hwnd_to_node.clear()
  self.cmd_to_node.clear()
  self.testids.clear()
  self.clear_brushes()
  for _, font in self.fonts {
    font.close() catch {
      _ => ()
    }
  }
  self.fonts.clear()
}

///|
fn Win32Surface::clear_brushes(self : Win32Surface) -> Unit {
  for _, brush in self.brushes {
    brush.close() catch {
      _ => ()
    }
  }
  self.brushes.clear()
}

///|
fn Win32Surface::sync_device_hub(
  self : Win32Surface,
  hub : @UiNative.DeviceHub,
) -> Unit {
  let (vw, vh, scale) = self.viewport_size()
  hub.set_color_scheme(if self.dark_mode { Dark } else { Light })
  hub.set_dimensions({ width: vw, height: vh, scale, })
  hub.set_accessibility({
    ..@UiNative.AccessibilityState::default(),
    reduce_motion: @Winuser.is_reduce_motion_enabled(),
  })
}

///|
fn Win32Surface::get_or_create_brush(
  self : Win32Surface,
  colorref : UInt32,
) -> UInt64 {
  match self.brushes.get(colorref) {
    Some(b) => b.raw()
    None => {
      let created : @Wingdi.GdiObject? = Some(
        @Wingdi.GdiObject::solid_brush(colorref),
      ) catch {
        _ => None
      }
      match created {
        Some(b) => {
          self.brushes[colorref] = b
          b.raw()
        }
        None => 0UL
      }
    }
  }
}

///|
fn Win32Surface::get_or_create_font(
  self : Win32Surface,
  face : String,
  size_dp : Double,
  weight : @UiNative.FontWeight,
) -> UInt64 {
  let px_h = dpi_scale_px(size_dp, self.dpi_scale).max(8)
  let w_int = win32_font_weight(weight)
  let key = "\{face}:\{px_h}:\{w_int}"
  match self.fonts.get(key) {
    Some(f) => f.raw()
    None => {
      let created : @Wingdi.GdiObject? = Some(
        @Wingdi.GdiObject::font(
          face,
          -px_h,
          weight=w_int,
          quality=@Wingdi.CLEARTYPE_QUALITY,
        ),
      ) catch {
        _ => None
      }
      match created {
        Some(f) => {
          self.fonts[key] = f
          f.raw()
        }
        None => 0UL
      }
    }
  }
}

///|
fn Win32Surface::apply_node_font(self : Win32Surface, node : Win32Node) -> Unit {
  let hwnd = node.outer_hwnd()
  if hwnd == 0UL {
    return
  }
  let face = match node.widget {
    WIcon(_) => "Segoe UI Symbol"
    _ =>
      match node.text_role {
        Mono => "Cascadia Mono"
        _ => "Segoe UI"
      }
  }
  let hfont = self.get_or_create_font(face, node.font_size, node.font_weight)
  if hfont != 0UL {
    ignore(win32_send_msg(hwnd, W32_WM_SETFONT, hfont, 1L))
  }
}

///|
fn Win32Surface::effective_surface(
  self : Win32Surface,
  node : Win32Node,
) -> @UiNative.SurfaceToken {
  ignore(self)
  if node.pressed && node.pressed_surface != None {
    node.pressed_surface
  } else if node.hovered && node.hover_surface != None {
    node.hover_surface
  } else {
    node.surface
  }
}

///|
fn Win32Surface::install_window_hooks(self : Win32Surface) -> Unit {
  // 1. Coalesced dirty-flush dispatch via WM_APP + 1
  self.subs.push(
    self.window.on_message(W32_WM_FLUSH, fn(_wp, _lp) {
      self.drain_flush_queue()
      Some(0L)
    }),
  )
  // 2. WM_COMMAND for Checkbox, Switch, and clickable RowButton
  self.subs.push(
    self.window.on_message(@Winuser.WM_COMMAND, fn(wp, lp) {
      let cmd_id = (wp & 0xFFFFUL).to_int()
      let notify = ((wp >> 16) & 0xFFFFUL).to_int()
      if notify == 0 {
        match self.cmd_to_node.get(cmd_id) {
          Some(node_id) =>
            match self.nodes.get(node_id) {
              Some(node) if !node.disposed =>
                match node.widget {
                  WCheckbox(h, _) | WSwitch(h, _) => {
                    let st = win32_send_msg(h, W32_BM_GETCHECK, 0UL, 0L)
                    let is_checked = st != 0L
                    node.checked = is_checked
                    node.emit(ChangeBool(is_checked))
                    return Some(0L)
                  }
                  WRowButton(_, _) => {
                    if !node.disabled {
                      node.emit(PressIn)
                      node.emit(Press)
                      node.emit(PressOut)
                    }
                    return Some(0L)
                  }
                  _ => ()
                }
              _ => ()
            }
          None => ()
        }
      }
      ignore(lp)
      None
    }),
  )
  // 3. WM_HSCROLL for Slider (msctls_trackbar32)
  self.subs.push(
    self.window.on_message(@Winuser.WM_HSCROLL, fn(_wp, lp) {
      if lp != 0UL {
        match self.hwnd_to_node.get(lp) {
          Some(node_id) =>
            match self.nodes.get(node_id) {
              Some(node) if !node.disposed && !node.syncing =>
                match node.widget {
                  WSlider(h) => {
                    let pos = win32_send_msg(h, W32_TBM_GETPOS, 0UL, 0L).to_int()
                    let frac = clamp_double(
                      pos.to_double() / W32_SLIDER_STEPS.to_double(),
                      0.0,
                      1.0,
                    )
                    let raw = node.min_val +
                      frac * (node.max_val - node.min_val)
                    let val = if node.step_val > 0.0 {
                      let k = ((raw - node.min_val) / node.step_val).round()
                      clamp_double(
                        node.min_val + k * node.step_val,
                        node.min_val,
                        node.max_val,
                      )
                    } else {
                      clamp_double(raw, node.min_val, node.max_val)
                    }
                    node.num_val = val
                    node.emit(ChangeNum(val))
                    return Some(0L)
                  }
                  _ => ()
                }
              _ => ()
            }
          None => ()
        }
      }
      None
    }),
  )
  // 4. WM_CTLCOLORSTATIC / WM_CTLCOLORBTN for semantic Light/Dark surfaces & text colors
  let color_handler : (UInt64, UInt64) -> Int64? = fn(wp, lp) {
    let hdc = wp
    let ctrl_hwnd = lp
    match self.hwnd_to_node.get(ctrl_hwnd) {
      Some(node_id) =>
        match self.nodes.get(node_id) {
          Some(node) if !node.disposed => {
            let fg = match node.visual_text_color {
              Some(tc) if tc.a() > 0 => @Wingdi.rgb(tc.r(), tc.g(), tc.b())
              _ =>
                match node.visual_tint_color {
                  Some(tc) if tc.a() > 0 => @Wingdi.rgb(tc.r(), tc.g(), tc.b())
                  _ =>
                    win32_color_token_colorref(node.color, dark=self.dark_mode)
                }
            }
            ignore(@Wingdi.text_color(hdc, fg))
            ignore(
              @Wingdi.bk_mode(hdc, @Wingdi.TRANSPARENT.reinterpret_as_int()),
            )
            let bg = match (node.chrome_mode, node.visual_bg) {
              (Styled, Some(vbg)) if vbg.a() > 0 =>
                @Wingdi.rgb(vbg.r(), vbg.g(), vbg.b())
              _ => {
                let surf = self.effective_surface(node)
                match win32_surface_colorref(surf, dark=self.dark_mode) {
                  Some(c) => c
                  None =>
                    win32_surface_colorref(Window, dark=self.dark_mode).unwrap_or(
                      @Wingdi.rgb(243, 243, 243),
                    )
                }
              }
            }
            let hbrush = self.get_or_create_brush(bg)
            if hbrush != 0UL {
              return Some(hbrush.reinterpret_as_int64())
            }
          }
          _ => ()
        }
      None => ()
    }
    None
  }
  self.subs.push(self.window.on_message(W32_WM_CTLCOLORSTATIC, color_handler))
  self.subs.push(self.window.on_message(W32_WM_CTLCOLORBTN, color_handler))
  // 5. Resize & DPI changes -> relayout + DeviceHub dimensions sync
  self.subs.push(
    self.window.on_resize(fn(_w, _h) {
      if self.closed {
        return
      }
      self.trigger_relayout()
      match self.device_hub {
        Some(hub) => self.sync_device_hub(hub)
        None => ()
      }
    }),
  )
  self.subs.push(
    self.window.on_dpi_changed(fn(new_dpi, _rect) {
      if self.closed {
        return
      }
      if new_dpi > 0 {
        self.dpi_scale = new_dpi.to_double() / 96.0
      }
      self.trigger_relayout()
      match self.device_hub {
        Some(hub) => self.sync_device_hub(hub)
        None => ()
      }
    }),
  )
  // 6. System setting / theme change -> DWM immersive dark mode + DeviceHub sync
  self.subs.push(
    self.window.on_setting_change(fn() {
      if self.closed {
        return
      }
      let dark = @Winuser.system_is_dark_mode()
      if dark != self.dark_mode {
        ignore(self.set_dark_mode(dark))
      }
      match self.device_hub {
        Some(hub) => self.sync_device_hub(hub)
        None => ()
      }
    }),
  )
  // 7. WM_ACTIVATE -> AppLifecycleState sync
  self.subs.push(
    self.window.on_message(@Winuser.WM_ACTIVATE, fn(wp, _lp) {
      let active = (wp & 0xFFFFUL) != 0UL
      match self.device_hub {
        Some(hub) => hub.set_app_state(if active { Active } else { Inactive })
        None => ()
      }
      None
    }),
  )
  // 8. Mouse wheel -> deepest Scroll container dispatch
  self.subs.push(
    self.window.on_mouse_wheel(fn(delta, sx, sy) {
      if self.closed {
        return
      }
      let (cx, cy) = win32_screen_to_client_pt(self.window.hwnd(), sx, sy)
      let dp_x = px_to_dp(cx, self.dpi_scale)
      let dp_y = px_to_dp(cy, self.dpi_scale)
      self.handle_mouse_wheel(dp_x, dp_y, delta)
    }),
  )
  // 9. Mouse down / move / up -> Pan gesture recognition + Hover + Pressable
  self.subs.push(
    self.window.on_mouse_down(fn(btn, x, y) {
      if self.closed || btn != @Winuser.MOUSE_BUTTON_LEFT {
        return false
      }
      let dp_x = px_to_dp(x, self.dpi_scale)
      let dp_y = px_to_dp(y, self.dpi_scale)
      self.handle_pointer_down(dp_x, dp_y, @Win32Runtime.monotonic_ms())
    }),
  )
  self.subs.push(
    self.window.on_mouse_move(fn(x, y) {
      if self.closed {
        return
      }
      let dp_x = px_to_dp(x, self.dpi_scale)
      let dp_y = px_to_dp(y, self.dpi_scale)
      self.handle_pointer_move(dp_x, dp_y, @Win32Runtime.monotonic_ms())
    }),
  )
  self.subs.push(
    self.window.on_mouse_up(fn(btn, x, y) {
      if self.closed || btn != @Winuser.MOUSE_BUTTON_LEFT {
        return false
      }
      let dp_x = px_to_dp(x, self.dpi_scale)
      let dp_y = px_to_dp(y, self.dpi_scale)
      self.handle_pointer_up(dp_x, dp_y, @Win32Runtime.monotonic_ms())
    }),
  )
  // 10. KeyDown -> Escape dismisses open Popover, otherwise forward to focused node
  self.subs.push(
    self.window.on_key_down(fn(vk, _lp) {
      if self.closed {
        return false
      }
      let key = normalize_win32_vk(vk)
      if key.is_empty() {
        return false
      }
      if key == "Escape" {
        for _, node in self.nodes {
          if !node.disposed && node.popover_open {
            node.emit(Dismiss)
            return true
          }
        }
      }
      match self.focused_node {
        Some(fid) =>
          match self.nodes.get(fid) {
            Some(node) if !node.disposed => {
              node.emit(KeyDown(key))
              true
            }
            _ => false
          }
        None => false
      }
    }),
  )
}

///|
fn Win32Surface::trigger_relayout(self : Win32Surface) -> Unit {
  match self.relayout_cb {
    Some(cb) => cb()
    None => ()
  }
}

///|
fn Win32Surface::drain_flush_queue(self : Win32Surface) -> Unit {
  self.flush_scheduled = false
  if self.closed {
    self.flush_queue.clear()
    return
  }
  let queue = self.flush_queue
  self.flush_queue = []
  for cb in queue {
    if !self.closed {
      cb()
    }
  }
}

///|
fn Win32Surface::schedule_flush(
  self : Win32Surface,
  flush_cb : () -> Unit,
) -> Unit {
  if self.closed {
    return
  }
  self.flush_queue.push(flush_cb)
  if !self.flush_scheduled {
    self.flush_scheduled = true
    self.window.post_message(W32_WM_FLUSH) catch {
      _ => @Win32Runtime.dispatch_main(fn() { self.drain_flush_queue() })
    }
  }
}

///|
fn Win32Surface::drain_frame_queue(self : Win32Surface) -> Unit {
  self.frame_timer_active = false
  self.window.kill_timer(W32_FRAME_TIMER_ID) catch {
    _ => ()
  }
  if self.closed {
    self.frame_queue.clear()
    return
  }
  let queue = self.frame_queue
  self.frame_queue = []
  for cb in queue {
    if !self.closed {
      cb()
    }
  }
}

///|
fn Win32Surface::schedule_frame(
  self : Win32Surface,
  frame_cb : () -> Unit,
) -> Unit {
  if self.closed {
    return
  }
  self.frame_queue.push(frame_cb)
  if !self.frame_timer_active {
    self.frame_timer_active = true
    self.window.set_timer(W32_FRAME_TIMER_ID, 16U, on_tick=fn() {
      self.drain_frame_queue()
    }) catch {
      _ => {
        let sub = @Win32Runtime.on_timeout(
          16,
          fn() { self.drain_frame_queue() },
          once=true,
        )
        self.subs.push(sub)
      }
    }
  }
}

// ---------------------------------------------------------------------------
// Hit-testing for Scroll, Pan, and Hover in device-independent coordinates
// ---------------------------------------------------------------------------

///|
fn Win32Surface::node_screen_origin_dp(
  self : Win32Surface,
  id : Int32,
) -> (Double, Double) {
  let mut ox = 0.0
  let mut oy = 0.0
  let mut cur : Int32? = Some(id)
  let mut depth = 0
  while depth < 64 {
    depth += 1
    match cur {
      Some(nid) =>
        match self.nodes.get(nid) {
          Some(node) => {
            ox += node.frame_x + node.translate_x
            oy += node.frame_y + node.translate_y
            match node.parent_id {
              Some(pid) => {
                match self.nodes.get(pid) {
                  Some(parent) =>
                    match parent.widget {
                      WScroll(_) => {
                        ox -= parent.scroll_x
                        oy -= parent.scroll_y
                      }
                      _ => ()
                    }
                  None => ()
                }
                cur = Some(pid)
              }
              None => break
            }
          }
          None => break
        }
      None => break
    }
  }
  (ox, oy)
}

///|
fn Win32Surface::hit_test_matching(
  self : Win32Surface,
  id : Int32,
  dp_x : Double,
  dp_y : Double,
  origin_x : Double,
  origin_y : Double,
  pred : (Win32Node) -> Bool,
) -> Int32? {
  let node = match self.nodes.get(id) {
    Some(n) if !n.disposed => n
    _ => return None
  }
  let nx = origin_x + node.frame_x + node.translate_x
  let ny = origin_y + node.frame_y + node.translate_y
  let inside = id == 0 ||
    (
      dp_x >= nx &&
      dp_y >= ny &&
      dp_x <= nx + node.frame_w &&
      dp_y <= ny + node.frame_h
    )
  if !inside {
    return None
  }
  let child_ox = match node.widget {
    WScroll(_) => nx - node.scroll_x
    _ => nx
  }
  let child_oy = match node.widget {
    WScroll(_) => ny - node.scroll_y
    _ => ny
  }
  // Search children in reverse z-order (front-most first)
  let len = node.children.length()
  let mut i = len - 1
  while i >= 0 {
    let cid = node.children[i]
    match self.hit_test_matching(cid, dp_x, dp_y, child_ox, child_oy, pred) {
      Some(found) => return Some(found)
      None => ()
    }
    i -= 1
  }
  if pred(node) {
    Some(id)
  } else {
    None
  }
}

///|
fn Win32Surface::handle_mouse_wheel(
  self : Win32Surface,
  dp_x : Double,
  dp_y : Double,
  delta : Int32,
) -> Unit {
  match
    self.hit_test_matching(0, dp_x, dp_y, 0.0, 0.0, fn(n) {
      match n.widget {
        WScroll(_) => true
        _ => false
      }
    }) {
    Some(scroll_id) =>
      match self.nodes.get(scroll_id) {
        Some(node) => {
          // Standard Win32 WHEEL_DELTA is 120 -> ~48 dp per notch
          let step_dp = -delta.to_double() / 120.0 * 48.0
          let prev_x = node.scroll_x
          let prev_y = node.scroll_y
          if node.scroll_horizontal && !node.scroll_vertical {
            node.scroll_x = clamp_scroll_offset(
              node.scroll_x + step_dp,
              node.content_w,
              node.frame_w,
            )
          } else {
            node.scroll_y = clamp_scroll_offset(
              node.scroll_y + step_dp,
              node.content_h,
              node.frame_h,
            )
          }
          if node.scroll_x != prev_x || node.scroll_y != prev_y {
            self.reposition_scroll_children(node)
            node.emit(Scroll(node.scroll_x, node.scroll_y))
          }
        }
        None => ()
      }
    None => ()
  }
}

///|
fn Win32Surface::handle_pointer_down(
  self : Win32Surface,
  dp_x : Double,
  dp_y : Double,
  ts : Double,
) -> Bool {
  match
    self.hit_test_matching(0, dp_x, dp_y, 0.0, 0.0, fn(n) {
      n.pan_enabled ||
      (match n.widget {
        WRowButton(_, _) => !n.disabled
        _ => false
      })
    }) {
    Some(target_id) =>
      match self.nodes.get(target_id) {
        Some(node) => {
          node.pressed = true
          if node.pressed_surface != None {
            win32_invalidate_hwnd(node.outer_hwnd())
          }
          node.emit(PointerDown(dp_x, dp_y, ts))
          if node.pan_enabled {
            let rec = match node.pan_recognizer {
              Some(r) => r
              None => {
                let r = @UiNative.PanRecognizer::new(
                  config=@UiNative.PanConfig::make(
                    threshold=node.pan_threshold,
                    axis=node.pan_axis,
                    capture=node.pan_capture,
                    cancelable=node.pan_cancelable,
                  ),
                )
                node.pan_recognizer = Some(r)
                r
              }
            }
            self.active_pan_node = Some(target_id)
            match rec.on_down(dp_x, dp_y, ts) {
              Some((phase, g)) => node.emit(Pan(phase, g))
              None => ()
            }
          }
          match node.widget {
            WRowButton(_, _) => node.emit(PressIn)
            _ => ()
          }
          true
        }
        None => false
      }
    None => false
  }
}

///|
fn Win32Surface::handle_pointer_move(
  self : Win32Surface,
  dp_x : Double,
  dp_y : Double,
  ts : Double,
) -> Unit {
  match self.active_pan_node {
    Some(pid) =>
      match self.nodes.get(pid) {
        Some(node) if !node.disposed => {
          node.emit(PointerMove(dp_x, dp_y, ts))
          match node.pan_recognizer {
            Some(rec) =>
              match rec.on_move(dp_x, dp_y, ts) {
                Some((phase, g)) => node.emit(Pan(phase, g))
                None => ()
              }
            None => ()
          }
        }
        _ => self.active_pan_node = None
      }
    None => ()
  }
  let next_hover = self.hit_test_matching(0, dp_x, dp_y, 0.0, 0.0, fn(n) {
    n.hover_enabled ||
    n.hover_surface != None ||
    (n.tracked_states & @UiNativeReconciler.TRACKED_STATE_HOVERED) != 0U
  })
  if next_hover != self.hovered_node {
    match self.hovered_node {
      Some(prev_id) =>
        match self.nodes.get(prev_id) {
          Some(prev) if !prev.disposed => {
            prev.hovered = false
            if prev.hover_surface != None {
              win32_invalidate_hwnd(prev.outer_hwnd())
            }
            prev.emit(Hover(false))
          }
          _ => ()
        }
      None => ()
    }
    self.hovered_node = next_hover
    match next_hover {
      Some(nid) =>
        match self.nodes.get(nid) {
          Some(node) if !node.disposed => {
            node.hovered = true
            if node.hover_surface != None {
              win32_invalidate_hwnd(node.outer_hwnd())
            }
            node.emit(Hover(true))
          }
          _ => ()
        }
      None => ()
    }
  }
}

///|
fn Win32Surface::handle_pointer_up(
  self : Win32Surface,
  dp_x : Double,
  dp_y : Double,
  ts : Double,
) -> Bool {
  match self.active_pan_node {
    Some(pid) => {
      self.active_pan_node = None
      match self.nodes.get(pid) {
        Some(node) if !node.disposed => {
          node.pressed = false
          if node.pressed_surface != None {
            win32_invalidate_hwnd(node.outer_hwnd())
          }
          node.emit(PointerUp(dp_x, dp_y, ts))
          match node.pan_recognizer {
            Some(rec) =>
              match rec.on_up(dp_x, dp_y, ts) {
                Some((phase, g)) => node.emit(Pan(phase, g))
                None => ()
              }
            None => ()
          }
          return true
        }
        _ => return false
      }
    }
    None => false
  }
}

// ---------------------------------------------------------------------------
// Node creation, tree mutations, and destruction
// ---------------------------------------------------------------------------

///|
fn Win32Surface::alloc_cmd_id(self : Win32Surface) -> Int32 {
  let id = self.next_cmd_id
  self.next_cmd_id = id + 1
  id
}

///|
fn Win32Surface::register_hwnd(
  self : Win32Surface,
  hwnd : UInt64,
  node_id : Int32,
) -> Unit {
  if hwnd != 0UL {
    self.hwnd_to_node[hwnd] = node_id
  }
}

///|
fn Win32Surface::create_node(
  self : Win32Surface,
  kind : @UiNative.NativeKind,
) -> Int32 {
  let id = self.next_id
  self.next_id = id + 1
  let root_hwnd = self.window.hwnd()
  let panel_style = @Winuser.WS_CHILD |
    @Winuser.WS_VISIBLE |
    @Winuser.WS_CLIPCHILDREN |
    @Winuser.WS_CLIPSIBLINGS
  let widget : Win32WidgetKind = match kind {
    Root | VStack | HStack | ZStack | Grid | Spacer => {
      let h = win32_create_child_hwnd(
        0U, "STATIC", "", panel_style, 0, 0, 0, 0, root_hwnd, 0,
      )
      WPanel(h)
    }
    Scroll => {
      let h = win32_create_child_hwnd(
        0U, "STATIC", "", panel_style, 0, 0, 0, 0, root_hwnd, 0,
      )
      WScroll(h)
    }
    Divider => {
      let h = win32_create_child_hwnd(
        0U,
        "STATIC",
        "",
        @Winuser.WS_CHILD | @Winuser.WS_VISIBLE | divider_etched_style(false),
        0,
        0,
        1,
        1,
        root_hwnd,
        0,
      )
      WDivider(h)
    }
    Popover => {
      let btn_opt : @Winuser.Control? = Some(
        self.window.add_button("", on_click=fn() {
          match self.nodes.get(id) {
            Some(n) => n.emit(Press)
            None => ()
          }
        }),
      ) catch {
        _ => None
      }
      let pop_hwnd = win32_create_child_hwnd(
        0U,
        "STATIC",
        "",
        @Winuser.WS_CHILD |
        @Winuser.WS_CLIPCHILDREN |
        @Winuser.WS_CLIPSIBLINGS |
        @Winuser.WS_BORDER,
        0,
        0,
        280,
        200,
        root_hwnd,
        0,
      )
      match btn_opt {
        Some(btn) => WPopover(btn, pop_hwnd)
        None => WPanel(pop_hwnd)
      }
    }
    Label => {
      let lbl_opt : @Winuser.Control? = Some(self.window.add_label("")) catch {
        _ => None
      }
      match lbl_opt {
        Some(lbl) => WLabel(lbl)
        None => WPanel(0UL)
      }
    }
    Paragraph => {
      let lbl_opt : @Winuser.Control? = Some(self.window.add_label("")) catch {
        _ => None
      }
      match lbl_opt {
        Some(lbl) => WParagraph(lbl)
        None => WPanel(0UL)
      }
    }
    Icon => {
      let lbl_opt : @Winuser.Control? = Some(self.window.add_label("")) catch {
        _ => None
      }
      match lbl_opt {
        Some(lbl) => WIcon(lbl)
        None => WPanel(0UL)
      }
    }
    Image => {
      let h = win32_create_child_hwnd(
        0U,
        "STATIC",
        "",
        @Winuser.WS_CHILD | @Winuser.WS_VISIBLE | @Winuser.WS_CLIPSIBLINGS,
        0,
        0,
        0,
        0,
        root_hwnd,
        0,
      )
      WImage(h)
    }
    Button => {
      let btn_opt : @Winuser.Control? = Some(
        self.window.add_button("", on_click=fn() {
          match self.nodes.get(id) {
            Some(n) if !n.disabled => n.emit(Press)
            _ => ()
          }
        }),
      ) catch {
        _ => None
      }
      match btn_opt {
        Some(btn) => WButton(btn)
        None => WPanel(0UL)
      }
    }
    RowButton => {
      let cmd_id = self.alloc_cmd_id()
      let h = win32_create_child_hwnd(
        0U,
        "STATIC",
        "",
        panel_style | W32_SS_NOTIFY,
        0,
        0,
        0,
        0,
        root_hwnd,
        cmd_id,
      )
      self.cmd_to_node[cmd_id] = id
      WRowButton(h, cmd_id)
    }
    Checkbox => {
      let cmd_id = self.alloc_cmd_id()
      let h = win32_create_child_hwnd(
        0U,
        "BUTTON",
        "",
        @Winuser.WS_CHILD |
        @Winuser.WS_VISIBLE |
        @Winuser.WS_TABSTOP |
        W32_BS_AUTOCHECKBOX,
        0,
        0,
        120,
        24,
        root_hwnd,
        cmd_id,
      )
      self.cmd_to_node[cmd_id] = id
      WCheckbox(h, cmd_id)
    }
    Switch => {
      let cmd_id = self.alloc_cmd_id()
      let h = win32_create_child_hwnd(
        0U,
        "BUTTON",
        "",
        @Winuser.WS_CHILD |
        @Winuser.WS_VISIBLE |
        @Winuser.WS_TABSTOP |
        W32_BS_AUTOCHECKBOX,
        0,
        0,
        80,
        24,
        root_hwnd,
        cmd_id,
      )
      self.cmd_to_node[cmd_id] = id
      WSwitch(h, cmd_id)
    }
    Segmented => {
      let h = win32_create_child_hwnd(
        0U, "STATIC", "", panel_style, 0, 0, 120, 28, root_hwnd, 0,
      )
      WSegmented(h, [])
    }
    MenuButton => {
      let btn_opt : @Winuser.Control? = Some(
        self.window.add_button("", on_click=fn() { self.open_menu_button(id) }),
      ) catch {
        _ => None
      }
      match btn_opt {
        Some(btn) => WMenuButton(btn)
        None => WPanel(0UL)
      }
    }
    TextField => {
      let edit_opt : @Winuser.Control? = Some(
        self.window.add_edit(
          text="",
          on_change=fn(s) {
            match self.nodes.get(id) {
              Some(n) if !n.syncing => {
                n.text = s
                n.emit(Edit(s))
              }
              _ => ()
            }
          },
          on_submit=fn() {
            match self.nodes.get(id) {
              Some(n) => n.emit(KeyDown("Enter"))
              None => ()
            }
          },
          on_focus_change=fn(focused) {
            if focused {
              self.focused_node = Some(id)
            } else if self.focused_node == Some(id) {
              self.focused_node = None
            }
            match self.nodes.get(id) {
              Some(n) => n.emit(Focus(focused))
              None => ()
            }
          },
        ),
      ) catch {
        _ => None
      }
      match edit_opt {
        Some(ed) => WTextField(ed)
        None => WPanel(0UL)
      }
    }
    SearchField => {
      let edit_opt : @Winuser.Control? = Some(
        self.window.add_edit(
          text="",
          on_change=fn(s) {
            match self.nodes.get(id) {
              Some(n) if !n.syncing => {
                n.text = s
                n.emit(Edit(s))
              }
              _ => ()
            }
          },
          on_submit=fn() {
            match self.nodes.get(id) {
              Some(n) => n.emit(KeyDown("Enter"))
              None => ()
            }
          },
          on_focus_change=fn(focused) {
            if focused {
              self.focused_node = Some(id)
            } else if self.focused_node == Some(id) {
              self.focused_node = None
            }
            match self.nodes.get(id) {
              Some(n) => n.emit(Focus(focused))
              None => ()
            }
          },
        ),
      ) catch {
        _ => None
      }
      match edit_opt {
        Some(ed) => WSearchField(ed)
        None => WPanel(0UL)
      }
    }
    Slider => {
      let h = win32_create_child_hwnd(
        0U,
        "msctls_trackbar32",
        "",
        @Winuser.WS_CHILD |
        @Winuser.WS_VISIBLE |
        @Winuser.WS_TABSTOP |
        W32_TBS_HORZ |
        W32_TBS_AUTOTICKS,
        0,
        0,
        160,
        28,
        root_hwnd,
        0,
      )
      ignore(win32_send_msg(h, W32_TBM_SETRANGEMIN, 0UL, 0L))
      ignore(
        win32_send_msg(h, W32_TBM_SETRANGEMAX, 1UL, W32_SLIDER_STEPS.to_int64()),
      )
      WSlider(h)
    }
    Progress => {
      let h = win32_create_child_hwnd(
        0U,
        "msctls_progress32",
        "",
        @Winuser.WS_CHILD | @Winuser.WS_VISIBLE | W32_PBS_SMOOTH,
        0,
        0,
        160,
        10,
        root_hwnd,
        0,
      )
      ignore(
        win32_send_msg(
          h,
          W32_PBM_SETRANGE32,
          0UL,
          W32_PROGRESS_STEPS.to_int64(),
        ),
      )
      WProgress(h)
    }
    RefreshControl => {
      let h = win32_create_child_hwnd(
        0U,
        "msctls_progress32",
        "",
        @Winuser.WS_CHILD |
        @Winuser.WS_VISIBLE |
        W32_PBS_SMOOTH |
        W32_PBS_MARQUEE,
        0,
        0,
        24,
        24,
        root_hwnd,
        0,
      )
      ignore(win32_send_msg(h, W32_PBM_SETMARQUEE, 1UL, 30L))
      WRefresh(h)
    }
    Custom(name) =>
      match self.custom_views.get(name) {
        Some(spec) => {
          let custom_id = (spec.create)()
          WCustom(name, custom_id)
        }
        None => WPanel(0UL)
      }
  }
  let node = new_win32_node(id, kind, widget)
  if kind == Paragraph {
    node.wrap = Wrap
  } else if kind == Icon {
    node.font_size = 16.0
  } else if kind == Popover {
    node.surface = Popover
  }
  self.nodes[id] = node
  self.register_hwnd(node.outer_hwnd(), id)
  match widget {
    WPopover(_, pop_hwnd) => self.register_hwnd(pop_hwnd, id)
    _ => ()
  }
  self.apply_node_font(node)
  id
}

///|
fn Win32Surface::open_menu_button(self : Win32Surface, id : Int32) -> Unit {
  let node = match self.nodes.get(id) {
    Some(n) if !n.disposed && !n.disabled => n
    _ => return
  }
  if node.items.is_empty() {
    return
  }
  let menu_items : Array[@Winuser.PopupMenuItem] = []
  for pair in node.items {
    let (item_id, item_label) = pair
    menu_items.push(
      @Winuser.PopupMenuItem::item(
        item_label,
        item_id,
        checked=item_id == node.selected,
      ),
    )
  }
  let (ox, oy) = self.node_screen_origin_dp(id)
  let px_x = dpi_scale_px(ox, self.dpi_scale)
  let px_y = dpi_scale_px(oy + node.frame_h, self.dpi_scale)
  let chosen : String? = self.window.popup_menu_tree(menu_items, px_x, px_y) catch {
    _ => None
  }
  match chosen {
    Some(choice) => {
      node.selected = choice
      node.emit(ChangeStr(choice))
    }
    None => ()
  }
}

///|
fn Win32Surface::insert_before(
  self : Win32Surface,
  parent_id : Int32,
  child_id : Int32,
  anchor_id : Int32?,
) -> Unit {
  let parent = match self.nodes.get(parent_id) {
    Some(p) => p
    None => return
  }
  let child = match self.nodes.get(child_id) {
    Some(c) => c
    None => return
  }
  self.detach_node(child_id)
  child.parent_id = Some(parent_id)
  let insert_idx = match anchor_id {
    Some(aid) =>
      match parent.children.search(aid) {
        Some(idx) => idx
        None => parent.children.length()
      }
    None => parent.children.length()
  }
  parent.children.insert(insert_idx, child_id)
  // Reparent child HWND into parent container HWND (for Scroll clipping & Popover overlays)
  let target_parent_hwnd = parent.container_hwnd()
  let child_hwnd = child.outer_hwnd()
  if target_parent_hwnd != 0UL && child_hwnd != 0UL {
    win32_set_parent_hwnd(child_hwnd, target_parent_hwnd)
  }
  self.apply_node_frame(child)
}

///|
fn Win32Surface::detach_node(self : Win32Surface, child_id : Int32) -> Unit {
  let child = match self.nodes.get(child_id) {
    Some(c) => c
    None => return
  }
  match child.parent_id {
    Some(pid) => {
      match self.nodes.get(pid) {
        Some(parent) =>
          match parent.children.search(child_id) {
            Some(idx) => ignore(parent.children.remove(idx))
            None => ()
          }
        None => ()
      }
      child.parent_id = None
    }
    None => ()
  }
}

///|
fn Win32Surface::destroy_node(self : Win32Surface, id : Int32) -> Unit {
  if id == 0 {
    return
  }
  let node = match self.nodes.get(id) {
    Some(n) => n
    None => return
  }
  node.disposed = true
  self.detach_node(id)
  if !node.testid.is_empty() {
    match self.testids.get(node.testid) {
      Some(tid_owner) if tid_owner == id => self.testids.remove(node.testid)
      _ => ()
    }
  }
  if self.focused_node == Some(id) {
    self.focused_node = None
  }
  if self.active_pan_node == Some(id) {
    self.active_pan_node = None
  }
  if self.hovered_node == Some(id) {
    self.hovered_node = None
  }
  match node.image_dc {
    Some(dc) => {
      dc.close() catch {
        _ => ()
      }
      node.image_dc = None
    }
    None => ()
  }
  let outer = node.outer_hwnd()
  if outer != 0UL {
    self.hwnd_to_node.remove(outer)
  }
  match node.widget {
    WRoot(_) => ()
    WPanel(h)
    | WScroll(h)
    | WDivider(h)
    | WImage(h)
    | WSlider(h)
    | WProgress(h)
    | WRefresh(h) => win32_destroy_hwnd(h)
    WRowButton(h, cmd_id) | WCheckbox(h, cmd_id) | WSwitch(h, cmd_id) => {
      self.cmd_to_node.remove(cmd_id)
      win32_destroy_hwnd(h)
    }
    WPopover(btn, pop_hwnd) => {
      self.hwnd_to_node.remove(pop_hwnd)
      btn.close()
      win32_destroy_hwnd(pop_hwnd)
    }
    WLabel(c)
    | WParagraph(c)
    | WIcon(c)
    | WButton(c)
    | WMenuButton(c)
    | WTextField(c)
    | WSearchField(c) => c.close()
    WSegmented(h, btns) => {
      for pair in btns {
        pair.1.close()
      }
      btns.clear()
      win32_destroy_hwnd(h)
    }
    WCustom(name, custom_id) =>
      match self.custom_views.get(name) {
        Some(spec) => (spec.destroy)(custom_id)
        None => ()
      }
  }
  self.nodes.remove(id)
}

// ---------------------------------------------------------------------------
// Property application
// ---------------------------------------------------------------------------

///|
fn Win32Surface::sync_segmented_buttons(
  self : Win32Surface,
  node : Win32Node,
) -> Unit {
  let (container_hwnd, btns) = match node.widget {
    WSegmented(h, arr) => (h, arr)
    _ => return
  }
  for pair in btns {
    pair.1.close()
  }
  btns.clear()
  let node_id = node.id
  for item in node.items {
    let (item_id, item_label) = item
    let caption = if item_id == node.selected {
      "\u{25CF} \{item_label}"
    } else {
      item_label
    }
    let btn_opt : @Winuser.Control? = Some(
      self.window.add_button(caption, on_click=fn() {
        match self.nodes.get(node_id) {
          Some(n) if !n.disposed && !n.disabled => {
            n.selected = item_id
            self.refresh_segmented_captions(n)
            n.emit(ChangeStr(item_id))
          }
          _ => ()
        }
      }),
    ) catch {
      _ => None
    }
    match btn_opt {
      Some(btn) => {
        if container_hwnd != 0UL && btn.hwnd() != 0UL {
          win32_set_parent_hwnd(btn.hwnd(), container_hwnd)
        }
        btn.set_enabled(!node.disabled)
        btns.push((item_id, btn))
      }
      None => ()
    }
  }
  self.layout_segmented_buttons(node)
}

///|
fn Win32Surface::refresh_segmented_captions(
  self : Win32Surface,
  node : Win32Node,
) -> Unit {
  ignore(self)
  match node.widget {
    WSegmented(_, btns) => {
      let mut idx = 0
      for pair in btns {
        let (item_id, btn) = pair
        let label = if idx < node.items.length() {
          node.items[idx].1
        } else {
          item_id
        }
        let caption = if item_id == node.selected {
          "\u{25CF} \{label}"
        } else {
          label
        }
        btn.set_text(caption) catch {
          _ => ()
        }
        idx += 1
      }
    }
    _ => ()
  }
}

///|
fn Win32Surface::layout_segmented_buttons(
  self : Win32Surface,
  node : Win32Node,
) -> Unit {
  match node.widget {
    WSegmented(_, btns) => {
      let n = btns.length()
      if n == 0 {
        return
      }
      let total_w = dpi_scale_px(node.frame_w, self.dpi_scale).max(n)
      let total_h = dpi_scale_px(node.frame_h, self.dpi_scale).max(24)
      let seg_w = total_w / n
      let mut i = 0
      for pair in btns {
        let x = i * seg_w
        let w = if i == n - 1 { total_w - x } else { seg_w }
        pair.1.set_bounds(x, 0, w, total_h)
        i += 1
      }
    }
    _ => ()
  }
}

///|
fn Win32Surface::sync_slider_position(
  self : Win32Surface,
  node : Win32Node,
) -> Unit {
  ignore(self)
  match node.widget {
    WSlider(h) => {
      let span = node.max_val - node.min_val
      let frac = if span <= 0.0 {
        0.0
      } else {
        clamp_double((node.num_val - node.min_val) / span, 0.0, 1.0)
      }
      let pos = (frac * W32_SLIDER_STEPS.to_double()).round().to_int()
      let prev = node.syncing
      node.syncing = true
      ignore(win32_send_msg(h, W32_TBM_SETPOS, 1UL, pos.to_int64()))
      node.syncing = prev
    }
    _ => ()
  }
}

///|
fn Win32Surface::sync_progress_bar(
  self : Win32Surface,
  node : Win32Node,
) -> Unit {
  ignore(self)
  match node.widget {
    WProgress(h) =>
      if node.indeterminate {
        ignore(win32_send_msg(h, W32_PBM_SETMARQUEE, 1UL, 30L))
      } else {
        ignore(win32_send_msg(h, W32_PBM_SETMARQUEE, 0UL, 0L))
        let span = node.max_val - node.min_val
        let frac = if span <= 0.0 {
          0.0
        } else {
          clamp_double((node.num_val - node.min_val) / span, 0.0, 1.0)
        }
        let pos = (frac * W32_PROGRESS_STEPS.to_double()).round().to_int()
        ignore(win32_send_msg(h, W32_PBM_SETPOS, pos.to_uint64(), 0L))
      }
    _ => ()
  }
}

///|
fn Win32Surface::sync_popover_visibility(
  self : Win32Surface,
  node : Win32Node,
) -> Unit {
  match node.widget {
    WPopover(_, pop_hwnd) =>
      if node.popover_open {
        let (ox, oy) = self.node_screen_origin_dp(node.id)
        let (px_x, px_y, px_w, px_h) = compute_win32_frame_px(
          x=ox,
          y=oy + node.frame_h + 4.0,
          w=node.popover_w,
          h=node.popover_h,
          dpi_scale=self.dpi_scale,
        )
        win32_move_hwnd(pop_hwnd, px_x, px_y, px_w, px_h)
        ignore(@Winuser.show(pop_hwnd, @Winuser.SW_SHOW))
        win32_bring_hwnd_to_front(pop_hwnd)
      } else {
        ignore(@Winuser.show(pop_hwnd, @Winuser.SW_HIDE))
      }
    _ => ()
  }
}

///|
fn Win32Surface::set_prop(
  self : Win32Surface,
  id : Int32,
  prop : @UiNativeReconciler.NativeProp,
) -> Unit {
  let node = match self.nodes.get(id) {
    Some(n) if !n.disposed => n
    _ => return
  }
  match node.widget {
    WCustom(name, custom_id) =>
      match self.custom_views.get(name) {
        Some(spec) => {
          (spec.set_prop)(custom_id, prop)
          return
        }
        None => return
      }
    _ => ()
  }
  match prop {
    // Layout props handled by Taffy engine; track padding for leaf measurement and scroll axis
    Padding(ins) => {
      node.leaf_pad_w = ins.left + ins.right
      node.leaf_pad_h = ins.top + ins.bottom
    }
    Vertical(v) => {
      node.vertical = v
      node.scroll_vertical = v
    }
    Horizontal(h) => {
      node.scroll_horizontal = h
      if h {
        node.scroll_vertical = false
      }
    }
    ScrollOffsetX(x) => self.set_scroll_offset(id, x, node.scroll_y)
    ScrollOffsetY(y) => self.set_scroll_offset(id, node.scroll_x, y)
    Spacing(_)
    | Grow(_)
    | FlexGrow(_)
    | FlexShrink(_)
    | FillCross(_)
    | Align(_)
    | Justify(_)
    | Width(_)
    | Height(_)
    | MinWidth(_)
    | MaxWidth(_)
    | MinHeight(_)
    | MaxHeight(_)
    | GridColumns(_)
    | GridRows(_)
    | RowGap(_)
    | ColumnGap(_)
    | TitlebarSafeArea(_)
    | Sticky(_) => ()
    Wrap(w) => node.wrap = w
    // Surface, chrome & animation transforms
    Surface(tok) => {
      node.surface = tok
      win32_invalidate_hwnd(node.outer_hwnd())
    }
    CornerRadius(r) => node.corner_radius = r
    Border(b) => {
      node.border = b
      win32_invalidate_hwnd(node.outer_hwnd())
    }
    Variant(v) => node.variant = v
    Opacity(op) => {
      node.opacity = clamp_double(op, 0.0, 1.0)
      let hwnd = node.outer_hwnd()
      if hwnd != 0UL {
        ignore(
          @Winuser.show(
            hwnd,
            if node.opacity <= 0.001 {
              @Winuser.SW_HIDE
            } else {
              @Winuser.SW_SHOW
            },
          ),
        )
      }
    }
    TranslateX(tx) => {
      node.translate_x = tx
      self.apply_node_frame(node)
    }
    TranslateY(ty) => {
      node.translate_y = ty
      self.apply_node_frame(node)
    }
    ScaleX(sx) => {
      node.scale_x = sx
      self.apply_node_frame(node)
    }
    ScaleY(sy) => {
      node.scale_y = sy
      self.apply_node_frame(node)
    }
    // Typography & color
    TextRole(role) => {
      node.text_role = role
      node.font_size = role.default_font_size()
      node.font_weight = role.default_weight()
      self.apply_node_font(node)
    }
    FontSize(sz) => {
      node.font_size = sz
      self.apply_node_font(node)
    }
    FontWeight(w) => {
      node.font_weight = w
      self.apply_node_font(node)
    }
    Color(c) => {
      node.color = c
      win32_invalidate_hwnd(node.outer_hwnd())
    }
    Selectable(sel) => node.selectable = sel
    // Content & controlled values
    Text(s) => {
      node.text = s
      match node.widget {
        WLabel(c) | WParagraph(c) => c.set_text(s) catch { _ => () }
        WCheckbox(h, _) | WSwitch(h, _) =>
          @Winuser.set_window_text(h, s) catch {
            _ => ()
          }
        _ => ()
      }
    }
    Title(t) => {
      node.title = t
      match node.widget {
        WButton(c) | WMenuButton(c) | WPopover(c, _) =>
          c.set_text(format_button_caption(node.title, node.symbol)) catch {
            _ => ()
          }
        WCheckbox(h, _) | WSwitch(h, _) =>
          @Winuser.set_window_text(h, t) catch {
            _ => ()
          }
        _ => ()
      }
    }
    Symbol(sym) => {
      node.symbol = sym
      match node.widget {
        WIcon(c) =>
          c.set_text(sf_symbol_to_unicode_fallback(sym)) catch {
            _ => ()
          }
        WButton(c) | WMenuButton(c) | WPopover(c, _) =>
          c.set_text(format_button_caption(node.title, node.symbol)) catch {
            _ => ()
          }
        _ => ()
      }
    }
    Value(v) => {
      node.text = v
      match node.widget {
        WTextField(c) | WSearchField(c) => {
          let current = c.text() catch { _ => "" }
          if current != v {
            let prev = node.syncing
            node.syncing = true
            c.set_text(v) catch {
              _ => ()
            }
            node.syncing = prev
          }
        }
        _ => ()
      }
    }
    Placeholder(p) => {
      node.placeholder = p
      match node.widget {
        WTextField(c) | WSearchField(c) => win32_set_cue_banner(c.hwnd(), p)
        _ => ()
      }
    }
    Checked(b) => {
      node.checked = b
      match node.widget {
        WCheckbox(h, _) | WSwitch(h, _) => {
          let prev = node.syncing
          node.syncing = true
          ignore(
            win32_send_msg(
              h,
              W32_BM_SETCHECK,
              if b {
                W32_BST_CHECKED
              } else {
                W32_BST_UNCHECKED
              },
              0L,
            ),
          )
          node.syncing = prev
        }
        WRowButton(_, _) => {
          if b && node.surface == None {
            node.surface = SelectedRow
          } else if !b && node.surface == SelectedRow {
            node.surface = None
          }
          win32_invalidate_hwnd(node.outer_hwnd())
        }
        _ => ()
      }
    }
    Selected(sel) => {
      node.selected = sel
      match node.widget {
        WSegmented(_, _) => self.refresh_segmented_captions(node)
        _ => ()
      }
    }
    Min(v) => {
      node.min_val = v
      self.sync_slider_position(node)
      self.sync_progress_bar(node)
    }
    Max(v) => {
      node.max_val = v
      self.sync_slider_position(node)
      self.sync_progress_bar(node)
    }
    Step(v) => node.step_val = v
    NumValue(v) => {
      node.num_val = v
      self.sync_slider_position(node)
      self.sync_progress_bar(node)
    }
    Indeterminate(ind) => {
      node.indeterminate = ind
      self.sync_progress_bar(node)
    }
    Items(arr) => {
      node.items = arr
      match node.widget {
        WSegmented(_, _) => self.sync_segmented_buttons(node)
        _ => ()
      }
    }
    Open(is_open) => {
      node.popover_open = is_open
      self.sync_popover_visibility(node)
    }
    AnchorWidth(aw) => node.anchor_w = aw
    ImageSource(src) =>
      match node.widget {
        WImage(h) => {
          match node.image_dc {
            Some(old_dc) => {
              old_dc.close() catch {
                _ => ()
              }
              node.image_dc = None
            }
            None => ()
          }
          match src {
            RawBytes(bytes) => {
              node.image_dims = parse_image_dimensions(bytes)
              match node.image_dims {
                Some((iw, ih)) => {
                  let dc_opt : @Wingdi.MemoryDC? = Some(
                    @Wingdi.MemoryDC::new(iw, ih),
                  ) catch {
                    _ => None
                  }
                  match dc_opt {
                    Some(dc) => {
                      dc.clear(
                        win32_surface_colorref(SubtleCard, dark=self.dark_mode).unwrap_or(
                          @Wingdi.rgb(220, 224, 230),
                        ),
                      ) catch {
                        _ => ()
                      }
                      node.image_dc = Some(dc)
                    }
                    None => ()
                  }
                }
                None => ()
              }
              win32_invalidate_hwnd(h)
            }
            FilePath(p) => {
              node.text = p
              win32_invalidate_hwnd(h)
            }
            Symbol(sym) => {
              node.symbol = sym
              @Winuser.set_window_text(h, sf_symbol_to_unicode_fallback(sym)) catch {
                _ => ()
              }
            }
          }
        }
        _ => ()
      }
    ImageFit(_) => ()
    // Gestures & Pressable states
    PanEnabled(en) => {
      node.pan_enabled = en
      if !en {
        node.pan_recognizer = None
      }
    }
    PanThreshold(th) => {
      node.pan_threshold = th
      node.pan_recognizer = None
    }
    PanAxis(ax) => {
      node.pan_axis = ax
      node.pan_recognizer = None
    }
    PanCapture(cap) => {
      node.pan_capture = cap
      node.pan_recognizer = None
    }
    PanCancelable(can) => {
      node.pan_cancelable = can
      node.pan_recognizer = None
    }
    HoverEnabled(en) => node.hover_enabled = en
    PressedSurface(s) => node.pressed_surface = s
    HoverSurface(s) => node.hover_surface = s
    PressedOpacity(op) => node.pressed_opacity = clamp_double(op, 0.0, 1.0)
    // State & metadata
    Disabled(dis) => {
      node.disabled = dis
      match node.widget {
        WButton(c)
        | WMenuButton(c)
        | WPopover(c, _)
        | WTextField(c)
        | WSearchField(c) => c.set_enabled(!dis)
        WSegmented(_, btns) =>
          for pair in btns {
            pair.1.set_enabled(!dis)
          }
        _ => win32_enable_hwnd(node.outer_hwnd(), !dis)
      }
    }
    TestId(tid) => {
      if !node.testid.is_empty() && node.testid != tid {
        match self.testids.get(node.testid) {
          Some(owner) if owner == id => self.testids.remove(node.testid)
          _ => ()
        }
      }
      node.testid = tid
      if !tid.is_empty() {
        self.testids[tid] = id
      }
    }
    Tooltip(tip) => node.tooltip = tip
    ClassName(_) | Chrome(_) | CustomProp(_, _) => ()
  }
}

///|
fn win32_css_weight_to_font_weight(weight : Int32) -> @UiNative.FontWeight {
  if weight >= 700 {
    Bold
  } else if weight >= 600 {
    Semibold
  } else if weight >= 500 {
    Medium
  } else {
    Regular
  }
}

///|
fn win32_border_from_visuals(
  border_sides : @TailwindTokens.BorderSides?,
) -> (Double, @TailwindTokens.RgbaColor)? {
  match border_sides {
    Some(bs) => {
      let w = bs.top_width
        .max(bs.right_width)
        .max(bs.bottom_width)
        .max(bs.left_width)
      if w > 0.0 {
        let color_u32 = if bs.top_width > 0.0 {
          bs.top_color
        } else if bs.right_width > 0.0 {
          bs.right_color
        } else if bs.bottom_width > 0.0 {
          bs.bottom_color
        } else {
          bs.left_color
        }
        Some((w, @TailwindTokens.RgbaColor::from_u32(color_u32)))
      } else {
        None
      }
    }
    None => None
  }
}

///|
fn Win32Surface::sync_node_round_rgn(
  self : Win32Surface,
  node : Win32Node,
) -> Unit {
  let hwnd = node.outer_hwnd()
  if hwnd == 0UL {
    return
  }
  let radius_px = if node.chrome_mode == Styled && node.corner_radius > 0.0 {
    dpi_scale_px(node.corner_radius, self.dpi_scale)
  } else {
    0
  }
  let w_px = dpi_scale_px(node.frame_w * node.scale_x, self.dpi_scale)
  let h_px = dpi_scale_px(node.frame_h * node.scale_y, self.dpi_scale)
  win32_apply_round_rgn(hwnd, w_px, h_px, radius_px)
}

///|
fn Win32Surface::apply_visuals(
  self : Win32Surface,
  id : Int32,
  visuals : @FabricStyle.NodeVisuals,
  _patch : @FabricStyle.VisualPatch,
) -> Unit {
  guard self.nodes.get(id) is Some(node) else { return }
  node.chrome_mode = visuals.chrome_mode
  node.hidden = visuals.view.hidden
  let op = clamp_double(visuals.view.opacity, 0.0, 1.0)
  node.opacity = op
  let hwnd = node.outer_hwnd()
  if hwnd != 0UL {
    ignore(
      @Winuser.show(
        hwnd,
        if node.hidden || node.opacity <= 0.001 {
          @Winuser.SW_HIDE
        } else {
          @Winuser.SW_SHOW
        },
      ),
    )
  }
  let tr = visuals.view.transform
  if node.translate_x != tr.tx ||
    node.translate_y != tr.ty ||
    node.scale_x != tr.sx ||
    node.scale_y != tr.sy {
    node.translate_x = tr.tx
    node.translate_y = tr.ty
    node.scale_x = tr.sx
    node.scale_y = tr.sy
    self.apply_node_frame(node)
  }
  match visuals.chrome_mode {
    Styled => {
      node.visual_bg = if visuals.view.background.a() > 0 {
        Some(visuals.view.background)
      } else {
        None
      }
      node.visual_tint_color = None
      let rad = match visuals.view.corner_radii {
        Some(cr) => cr.tl.max(0.0)
        None => 0.0
      }
      node.corner_radius = rad
      match win32_border_from_visuals(visuals.view.border_sides) {
        Some((bw, _bc)) if bw > 0.0 => {
          node.border = true
          win32_set_border_style(hwnd, true)
        }
        _ => {
          node.border = false
          win32_set_border_style(hwnd, false)
        }
      }
      let mut font_changed = false
      if visuals.text.font_size > 0.0 &&
        node.font_size != visuals.text.font_size {
        node.font_size = visuals.text.font_size
        font_changed = true
      }
      if visuals.text.font_weight > 0 {
        let next_fw = win32_css_weight_to_font_weight(visuals.text.font_weight)
        if node.font_weight != next_fw {
          node.font_weight = next_fw
          font_changed = true
        }
      }
      node.visual_text_color = if visuals.text.color_explicit ||
        visuals.text.color.a() > 0 {
        Some(visuals.text.color)
      } else {
        None
      }
      if font_changed {
        self.apply_node_font(node)
      }
    }
    System(_) => {
      // Suppress styled container box fill/border so Win32 controls retain system chrome.
      node.visual_bg = None
      node.border = false
      node.corner_radius = 0.0
      win32_set_border_style(hwnd, false)
      match visuals.system {
        Some(sys) => {
          node.visual_tint_color = sys.tint_color
          node.visual_text_color = sys.text_color
          let mut font_changed = false
          if sys.font_size > 0.0 && node.font_size != sys.font_size {
            node.font_size = sys.font_size
            font_changed = true
          }
          if sys.font_weight > 0 {
            let next_fw = win32_css_weight_to_font_weight(sys.font_weight)
            if node.font_weight != next_fw {
              node.font_weight = next_fw
              font_changed = true
            }
          }
          if font_changed {
            self.apply_node_font(node)
          }
        }
        None => {
          node.visual_tint_color = None
          node.visual_text_color = None
        }
      }
    }
  }
  self.sync_node_round_rgn(node)
  win32_invalidate_hwnd(hwnd)
}

///|
fn Win32Surface::set_listener(
  self : Win32Surface,
  id : Int32,
  listener : ((@UiNativeReconciler.NativeEvent) -> Unit)?,
) -> Unit {
  match self.nodes.get(id) {
    Some(node) => node.listener = listener
    None => ()
  }
}

///|
fn Win32Surface::set_window_title(self : Win32Surface, title : String) -> Unit {
  self.window.set_title(title) catch {
    _ => ()
  }
}

// ---------------------------------------------------------------------------
// Host effects
// ---------------------------------------------------------------------------

///|
fn Win32Surface::run_host_effect(
  self : Win32Surface,
  kind : String,
  target : Int32?,
  arg : String,
) -> String {
  match kind {
    "window_title" => {
      self.set_window_title(arg)
      "ok"
    }
    "copy_clipboard" => {
      self.last_clipboard = arg
      @Winuser.clipboard_set_text(arg) catch {
        _ => ()
      }
      "ok"
    }
    "open_url" =>
      if arg.is_empty() {
        "false"
      } else {
        let mut ok = true
        @Shellapi.shell_execute_checked(
          arg,
          hwnd=self.window.hwnd(),
          operation="open",
        ) catch {
          _ => ok = false
        }
        if ok {
          "true"
        } else {
          "false"
        }
      }
    "native_alert" => {
      let mut title = arg
      let mut body = ""
      let parts : Array[StringView] = []
      for p in arg.split("\n") {
        parts.push(p)
      }
      if parts.length() >= 2 {
        title = parts[0].to_owned()
        body = parts[1].to_owned()
      }
      let _ = @Winuser.message_box(
        body,
        title,
        style=@Winuser.MB_OK,
        owner=self.window.hwnd(),
      ) catch {
        _ => 0
      }
      "ok"
    }
    "native_focus" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) if !node.disposed => {
              match node.widget {
                WTextField(c) | WSearchField(c) | WButton(c) | WMenuButton(c) =>
                  c.set_focus()
                _ => win32_focus_hwnd(node.outer_hwnd())
              }
              self.focused_node = Some(id)
              "true"
            }
            _ => "false"
          }
        None => "false"
      }
    "native_blur" => {
      win32_focus_hwnd(self.window.hwnd())
      self.focused_node = None
      "true"
    }
    "set_selection" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) if !node.disposed => {
              let parts : Array[StringView] = []
              for p in arg.split(",") {
                parts.push(p)
              }
              if parts.length() == 2 {
                match
                  (
                    @UiNative.parse_double_wire(parts[0]),
                    @UiNative.parse_double_wire(parts[1]),
                  ) {
                  (Some(s), Some(e)) => {
                    let start = s.to_int().max(0)
                    let end = e.to_int().max(start)
                    match node.widget {
                      WTextField(c) | WSearchField(c) => {
                        c.set_selection(start, end)
                        "true"
                      }
                      _ => "false"
                    }
                  }
                  _ => "false"
                }
              } else {
                "false"
              }
            }
            _ => "false"
          }
        None => "false"
      }
    "clear_text" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) if !node.disposed =>
              match node.widget {
                WTextField(c) | WSearchField(c) => {
                  let prev = node.syncing
                  node.syncing = true
                  node.text = ""
                  c.set_text("") catch {
                    _ => ()
                  }
                  node.syncing = prev
                  node.emit(Edit(""))
                  "true"
                }
                _ => "false"
              }
            _ => "false"
          }
        None => "false"
      }
    "dismiss_keyboard" => {
      win32_focus_hwnd(self.window.hwnd())
      self.focused_node = None
      "true"
    }
    "native_share" => {
      self.last_shared = arg
      match self.share_handler {
        Some(cb) => if cb(arg) { "true" } else { "false" }
        None => {
          @Winuser.clipboard_set_text(arg) catch {
            _ => ()
          }
          "true"
        }
      }
    }
    "native_vibrate" => {
      self.vibrate_count += 1
      @Winuser.message_beep(0U) catch {
        _ => ()
      }
      "true"
    }
    "status_bar_style" | "accessibility_announce" | "back_exit" => "true"
    _ => ""
  }
}

// ---------------------------------------------------------------------------
// Layout measurement, positioning, scroll, z-order, popover frames
// ---------------------------------------------------------------------------

///|
fn Win32Surface::viewport_size(self : Win32Surface) -> (Double, Double, Double) {
  let scale = self.window.dpi_scale() catch { _ => self.dpi_scale }
  if scale > 0.0 {
    self.dpi_scale = scale
  }
  let rc_opt : @Win32Runtime.Rect? = Some(self.window.client_rect()) catch {
    _ => None
  }
  match rc_opt {
    Some(rc) if rc.width() > 0 && rc.height() > 0 =>
      (
        px_to_dp(rc.width(), self.dpi_scale),
        px_to_dp(rc.height(), self.dpi_scale),
        self.dpi_scale,
      )
    _ => (1280.0, 820.0, self.dpi_scale)
  }
}

///|
fn Win32Surface::measure_text_gdi_or_fallback(
  self : Win32Surface,
  text : String,
  font_size : Double,
  weight : @UiNative.FontWeight,
  max_width : Double?,
  multiline : Bool,
) -> (Double, Double) {
  let (fw, fh) = measure_text_fallback(
    text, font_size, weight, max_width, multiline,
  )
  // On Windows, refine single-line/wrapped text extent using a GDI MemoryDC
  let dc_opt : @Wingdi.MemoryDC? = Some(@Wingdi.MemoryDC::new(1, 1)) catch {
    _ => None
  }
  match dc_opt {
    Some(dc) => {
      defer (dc.close() catch { _ => () })
      let font_px = dpi_scale_px(font_size, self.dpi_scale).max(8)
      let font_opt : @Wingdi.GdiObject? = Some(
        @Wingdi.GdiObject::font(
          "Segoe UI",
          -font_px,
          weight=win32_font_weight(weight),
          quality=@Wingdi.CLEARTYPE_QUALITY,
        ),
      ) catch {
        _ => None
      }
      let prev_obj = match font_opt {
        Some(f) => dc.select(f) catch { _ => 0UL }
        None => 0UL
      }
      defer (if prev_obj != 0UL { dc.restore(prev_obj) catch { _ => () } })
      defer (match font_opt {
        Some(f) => f.close() catch { _ => () }
        None => ()
      })
      if multiline {
        let max_px = match max_width {
          Some(mw) if mw > 0.0 => dpi_scale_px(mw, self.dpi_scale).max(1)
          _ => dpi_scale_px(fw.max(40.0), self.dpi_scale).max(1)
        }
        let rect = @Win32Runtime.Rect::new(0, 0, max_px, 0)
        let res : (Int32, @Win32Runtime.Rect)? = Some(
          dc.draw_text(
            text,
            rect,
            @Winuser.DT_CALCRECT | @Winuser.DT_WORDBREAK | @Winuser.DT_NOPREFIX,
          ),
        ) catch {
          _ => None
        }
        match res {
          Some((_, out_rc)) if out_rc.width() > 0 && out_rc.height() > 0 =>
            (
              px_to_dp(out_rc.width(), self.dpi_scale),
              px_to_dp(out_rc.height(), self.dpi_scale),
            )
          _ => (fw, fh)
        }
      } else {
        let ext_opt : (Int32, Int32)? = Some(dc.text_extent(text)) catch {
          _ => None
        }
        match ext_opt {
          Some((cx, cy)) if cx > 0 && cy > 0 => {
            let w = px_to_dp(cx, self.dpi_scale)
            let h = px_to_dp(cy, self.dpi_scale)
            let clamped_w = match max_width {
              Some(mw) if mw > 0.0 && w > mw => mw
              _ => w
            }
            (clamped_w, h)
          }
          _ => (fw, fh)
        }
      }
    }
    None => (fw, fh)
  }
}

///|
fn Win32Surface::measure_leaf(
  self : Win32Surface,
  id : Int32,
  avail_w : Double?,
  avail_h : Double?,
) -> (Double, Double) {
  let node = match self.nodes.get(id) {
    Some(n) if !n.disposed => n
    _ => return (0.0, 0.0)
  }
  match node.widget {
    WCustom(name, custom_id) =>
      match self.custom_views.get(name) {
        Some(spec) => (spec.measure_leaf)(custom_id, avail_w, avail_h)
        None => (0.0, 0.0)
      }
    WLabel(_) => {
      let inner_max = match avail_w {
        Some(aw) => Some((aw - node.leaf_pad_w).max(0.0))
        None => None
      }
      let (tw, th) = self.measure_text_gdi_or_fallback(
        node.text,
        node.font_size,
        node.font_weight,
        inner_max,
        node.wrap == Wrap,
      )
      (tw + node.leaf_pad_w, th + node.leaf_pad_h)
    }
    WParagraph(_) => {
      let inner_max = match avail_w {
        Some(aw) => Some((aw - node.leaf_pad_w).max(0.0))
        None => None
      }
      let (tw, th) = self.measure_text_gdi_or_fallback(
        node.text,
        node.font_size,
        node.font_weight,
        inner_max,
        true,
      )
      (tw + node.leaf_pad_w, th + node.leaf_pad_h)
    }
    WIcon(_) => {
      let sz = if node.font_size > 0.0 { node.font_size } else { 16.0 }
      (sz + node.leaf_pad_w, sz + node.leaf_pad_h)
    }
    WImage(_) =>
      match node.image_dims {
        Some((iw, ih)) => (iw.to_double(), ih.to_double())
        None => (32.0, 32.0)
      }
    WButton(_) | WMenuButton(_) => {
      let caption = format_button_caption(node.title, node.symbol)
      let (tw, th) = self.measure_text_gdi_or_fallback(
        caption,
        node.font_size,
        Medium,
        None,
        false,
      )
      ((tw + 20.0).max(28.0), (th + 10.0).max(26.0))
    }
    WPopover(_, _) => {
      let caption = format_button_caption(node.title, node.symbol)
      let (tw, th) = self.measure_text_gdi_or_fallback(
        caption,
        node.font_size,
        Medium,
        None,
        false,
      )
      let w = if node.anchor_w > 0.0 {
        node.anchor_w
      } else {
        (tw + 20.0).max(28.0)
      }
      (w, (th + 10.0).max(26.0))
    }
    WCheckbox(_, _) | WSwitch(_, _) => {
      let label = if !node.title.is_empty() { node.title } else { node.text }
      let (tw, th) = self.measure_text_gdi_or_fallback(
        label,
        node.font_size,
        node.font_weight,
        avail_w,
        false,
      )
      (tw + 26.0, th.max(22.0))
    }
    WSegmented(_, _) => {
      let mut total_w = 0.0
      for pair in node.items {
        let (tw, _) = self.measure_text_gdi_or_fallback(
          pair.1,
          node.font_size,
          Medium,
          None,
          false,
        )
        total_w += (tw + 20.0).max(44.0)
      }
      (total_w.max(80.0), 28.0)
    }
    WTextField(_) | WSearchField(_) => (180.0, 28.0)
    WSlider(_) => (140.0, 28.0)
    WProgress(_) => (140.0, 8.0)
    WRefresh(_) => (24.0, 24.0)
    WDivider(_) => if node.vertical { (1.0, 16.0) } else { (16.0, 1.0) }
    _ => (0.0, 0.0)
  }
}

///|
fn Win32Surface::apply_node_frame(
  self : Win32Surface,
  node : Win32Node,
) -> Unit {
  let (scroll_x, scroll_y) = match node.parent_id {
    Some(pid) =>
      match self.nodes.get(pid) {
        Some(parent) =>
          match parent.widget {
            WScroll(_) => (parent.scroll_x, parent.scroll_y)
            _ => (0.0, 0.0)
          }
        None => (0.0, 0.0)
      }
    None => (0.0, 0.0)
  }
  let (px_x, px_y, px_w, px_h) = compute_win32_frame_px(
    x=node.frame_x,
    y=node.frame_y,
    w=node.frame_w,
    h=node.frame_h,
    translate_x=node.translate_x,
    translate_y=node.translate_y,
    scale_x=node.scale_x,
    scale_y=node.scale_y,
    scroll_x~,
    scroll_y~,
    dpi_scale=self.dpi_scale,
  )
  match node.widget {
    WRoot(_) | WCustom(_, _) => ()
    WLabel(c)
    | WParagraph(c)
    | WIcon(c)
    | WButton(c)
    | WMenuButton(c)
    | WTextField(c)
    | WSearchField(c) => c.set_bounds(px_x, px_y, px_w, px_h)
    WPopover(btn, _) => {
      btn.set_bounds(px_x, px_y, px_w, px_h)
      if node.popover_open {
        self.sync_popover_visibility(node)
      }
    }
    WSegmented(h, _) => {
      win32_move_hwnd(h, px_x, px_y, px_w, px_h)
      self.layout_segmented_buttons(node)
    }
    _ => win32_move_hwnd(node.outer_hwnd(), px_x, px_y, px_w, px_h)
  }
  if node.chrome_mode == Styled && node.corner_radius > 0.0 {
    self.sync_node_round_rgn(node)
  }
}

///|
fn Win32Surface::set_frame(
  self : Win32Surface,
  id : Int32,
  x : Double,
  y : Double,
  w : Double,
  h : Double,
) -> Unit {
  let node = match self.nodes.get(id) {
    Some(n) if !n.disposed => n
    _ => return
  }
  node.frame_x = x
  node.frame_y = y
  node.frame_w = w
  node.frame_h = h
  self.apply_node_frame(node)
}

///|
fn Win32Surface::reposition_scroll_children(
  self : Win32Surface,
  scroll_node : Win32Node,
) -> Unit {
  for cid in scroll_node.children {
    match self.nodes.get(cid) {
      Some(child) if !child.disposed => self.apply_node_frame(child)
      _ => ()
    }
  }
}

///|
fn Win32Surface::set_scroll_content_size(
  self : Win32Surface,
  id : Int32,
  w : Double,
  h : Double,
) -> Unit {
  match self.nodes.get(id) {
    Some(node) if !node.disposed => {
      node.content_w = w.max(0.0)
      node.content_h = h.max(0.0)
      let nx = clamp_scroll_offset(node.scroll_x, node.content_w, node.frame_w)
      let ny = clamp_scroll_offset(node.scroll_y, node.content_h, node.frame_h)
      if nx != node.scroll_x || ny != node.scroll_y {
        node.scroll_x = nx
        node.scroll_y = ny
        self.reposition_scroll_children(node)
      }
    }
    _ => ()
  }
}

///|
fn Win32Surface::set_scroll_offset(
  self : Win32Surface,
  id : Int32,
  x : Double,
  y : Double,
) -> Unit {
  match self.nodes.get(id) {
    Some(node) if !node.disposed =>
      match node.widget {
        WScroll(_) => {
          let prev = node.syncing
          node.syncing = true
          node.scroll_x = clamp_scroll_offset(x, node.content_w, node.frame_w)
          node.scroll_y = clamp_scroll_offset(y, node.content_h, node.frame_h)
          self.reposition_scroll_children(node)
          node.syncing = prev
        }
        _ => ()
      }
    _ => ()
  }
}

///|
fn Win32Surface::bring_to_front(
  self : Win32Surface,
  parent_id : Int32,
  child_id : Int32,
) -> Unit {
  match (self.nodes.get(parent_id), self.nodes.get(child_id)) {
    (Some(parent), Some(child)) if !parent.disposed && !child.disposed => {
      match parent.children.search(child_id) {
        Some(idx) => {
          ignore(parent.children.remove(idx))
          parent.children.push(child_id)
        }
        None => ()
      }
      win32_bring_hwnd_to_front(child.outer_hwnd())
    }
    _ => ()
  }
}

///|
fn Win32Surface::set_popover_frame(
  self : Win32Surface,
  id : Int32,
  w : Double,
  h : Double,
) -> Unit {
  match self.nodes.get(id) {
    Some(node) if !node.disposed => {
      node.popover_w = w.max(0.0)
      node.popover_h = h.max(0.0)
      if node.popover_open {
        self.sync_popover_visibility(node)
      }
    }
    _ => ()
  }
}

// ---------------------------------------------------------------------------
// E2E / Smoke test helpers (matching AppKitSurface conventions)
// ---------------------------------------------------------------------------

///|
/// Return the visible text or title of the widget matching `testid`.
pub fn Win32Surface::text_by_testid(
  self : Win32Surface,
  testid : String,
) -> String? {
  match self.testids.get(testid) {
    Some(id) =>
      match self.nodes.get(id) {
        Some(node) if !node.disposed =>
          match node.widget {
            WLabel(_) | WParagraph(_) | WTextField(_) | WSearchField(_) =>
              Some(node.text)
            WIcon(_) => Some(sf_symbol_to_unicode_fallback(node.symbol))
            WButton(_) | WMenuButton(_) | WPopover(_, _) => Some(node.title)
            WCheckbox(_, _) | WSwitch(_, _) =>
              Some(if !node.title.is_empty() { node.title } else { node.text })
            _ => Some(node.text)
          }
        _ => None
      }
    None => None
  }
}

///|
/// Return the last laid-out `@Taffy.Rect` frame (in `dp`) for `testid`.
pub fn Win32Surface::frame_by_testid(
  self : Win32Surface,
  testid : String,
) -> @Taffy.Rect? {
  match self.testids.get(testid) {
    Some(id) =>
      match self.nodes.get(id) {
        Some(node) if !node.disposed =>
          Some(
            @Taffy.Rect::new(
              x=node.frame_x,
              y=node.frame_y,
              w=node.frame_w,
              h=node.frame_h,
            ),
          )
        _ => None
      }
    None => None
  }
}

///|
fn Win32Surface::snapshot_node_json(self : Win32Surface, id : Int32) -> Json {
  match self.nodes.get(id) {
    Some(node) if !node.disposed => {
      let kids : Array[Json] = []
      for cid in node.children {
        kids.push(self.snapshot_node_json(cid))
      }
      Json::object({
        "id": Json::number(node.id.to_double()),
        "kind": Json::string(node.kind.tag()),
        "testid": Json::string(node.testid),
        "text": Json::string(node.text),
        "title": Json::string(node.title),
        "placeholder": Json::string(node.placeholder),
        "checked": Json::boolean(node.checked),
        "variant": Json::string(node.variant),
        "border": Json::boolean(node.border),
        "corner_radius": Json::number(node.corner_radius),
        "selectable": Json::boolean(node.selectable),
        "pressed_opacity": Json::number(node.pressed_opacity),
        "tooltip": Json::string(node.tooltip),
        "x": Json::number(node.frame_x),
        "y": Json::number(node.frame_y),
        "w": Json::number(node.frame_w),
        "h": Json::number(node.frame_h),
        "children": Json::array(kids),
      })
    }
    _ => Json::null()
  }
}

///|
/// Export a deterministic JSON tree snapshot of this Win32 surface for E2E tests.
pub fn Win32Surface::snapshot_json(self : Win32Surface) -> Json {
  self.snapshot_node_json(0)
}

///|
/// Programmatically click the button/row/popover matching `testid` and flush.
pub fn Win32Surface::click_testid(self : Win32Surface, testid : String) -> Bool {
  match self.testids.get(testid) {
    Some(id) =>
      match self.nodes.get(id) {
        Some(node) if !node.disposed && !node.disabled => {
          match node.widget {
            WButton(c) | WPopover(c, _) =>
              c.click() catch {
                _ => node.emit(Press)
              }
            WRowButton(_, _) => {
              node.emit(PressIn)
              node.emit(Press)
              node.emit(PressOut)
            }
            _ => node.emit(Press)
          }
          self.drain_flush_queue()
          true
        }
        _ => false
      }
    None => false
  }
}

///|
/// Programmatically edit a `TextField` or `SearchField` matching `testid`.
pub fn Win32Surface::edit_testid(
  self : Win32Surface,
  testid : String,
  value : String,
) -> Bool {
  match self.testids.get(testid) {
    Some(id) =>
      match self.nodes.get(id) {
        Some(node) if !node.disposed && !node.disabled => {
          node.text = value
          match node.widget {
            WTextField(c) | WSearchField(c) => {
              let prev = node.syncing
              node.syncing = true
              c.set_text(value) catch {
                _ => ()
              }
              node.syncing = prev
            }
            _ => ()
          }
          node.emit(Edit(value))
          self.drain_flush_queue()
          true
        }
        _ => false
      }
    None => false
  }
}

///|
/// Programmatically toggle a `Checkbox` or `Switch` matching `testid`.
pub fn Win32Surface::toggle_testid(
  self : Win32Surface,
  testid : String,
  checked : Bool,
) -> Bool {
  match self.testids.get(testid) {
    Some(id) =>
      match self.nodes.get(id) {
        Some(node) if !node.disposed && !node.disabled => {
          node.checked = checked
          match node.widget {
            WCheckbox(h, _) | WSwitch(h, _) => {
              let prev = node.syncing
              node.syncing = true
              ignore(
                win32_send_msg(
                  h,
                  W32_BM_SETCHECK,
                  if checked {
                    W32_BST_CHECKED
                  } else {
                    W32_BST_UNCHECKED
                  },
                  0L,
                ),
              )
              node.syncing = prev
            }
            _ => ()
          }
          node.emit(ChangeBool(checked))
          self.drain_flush_queue()
          true
        }
        _ => false
      }
    None => false
  }
}

///|
/// Programmatically select an option on a `Segmented` or `MenuButton` matching `testid`.
pub fn Win32Surface::select_testid(
  self : Win32Surface,
  testid : String,
  item_id : String,
) -> Bool {
  match self.testids.get(testid) {
    Some(id) =>
      match self.nodes.get(id) {
        Some(node) if !node.disposed && !node.disabled => {
          node.selected = item_id
          self.refresh_segmented_captions(node)
          node.emit(ChangeStr(item_id))
          self.drain_flush_queue()
          true
        }
        _ => false
      }
    None => false
  }
}

///|
/// Programmatically set the numeric value on a `Slider` matching `testid`.
pub fn Win32Surface::set_num_testid(
  self : Win32Surface,
  testid : String,
  value : Double,
) -> Bool {
  match self.testids.get(testid) {
    Some(id) =>
      match self.nodes.get(id) {
        Some(node) if !node.disposed && !node.disabled => {
          node.num_val = clamp_double(value, node.min_val, node.max_val)
          self.sync_slider_position(node)
          node.emit(ChangeNum(node.num_val))
          self.drain_flush_queue()
          true
        }
        _ => false
      }
    None => false
  }
}

///|
/// Programmatically scroll a `Scroll` container matching `testid`.
pub fn Win32Surface::scroll_testid(
  self : Win32Surface,
  testid : String,
  x : Double,
  y : Double,
) -> Bool {
  match self.testids.get(testid) {
    Some(id) =>
      match self.nodes.get(id) {
        Some(node) if !node.disposed => {
          node.scroll_x = clamp_scroll_offset(x, node.content_w, node.frame_w)
          node.scroll_y = clamp_scroll_offset(y, node.content_h, node.frame_h)
          self.reposition_scroll_children(node)
          node.emit(Scroll(node.scroll_x, node.scroll_y))
          self.drain_flush_queue()
          true
        }
        _ => false
      }
    None => false
  }
}

///|
/// Programmatically dismiss an open `Popover` matching `testid`.
pub fn Win32Surface::dismiss_testid(
  self : Win32Surface,
  testid : String,
) -> Bool {
  match self.testids.get(testid) {
    Some(id) =>
      match self.nodes.get(id) {
        Some(node) if !node.disposed => {
          node.emit(Dismiss)
          self.drain_flush_queue()
          true
        }
        _ => false
      }
    None => false
  }
}

// ---------------------------------------------------------------------------
// HostOps[Int32] & mount helpers
// ---------------------------------------------------------------------------

fn Win32Surface::set_tracked_states(
  self : Win32Surface,
  id : Int32,
  mask : UInt32,
) -> Unit {
  match self.nodes.get(id) {
    Some(node) => node.tracked_states = mask
    None => ()
  }
}

///|
/// Build a `@UiNativeReconciler.HostOps[Int32]` table backed by this Win32 surface.
pub fn Win32Surface::host_ops(
  self : Win32Surface,
) -> @UiNativeReconciler.HostOps[Int32] {
  @UiNativeReconciler.HostOps::make(
    root_node=fn() { 0 },
    create_node=fn(kind) { self.create_node(kind) },
    insert_before=fn(parent, child, anchor) {
      self.insert_before(parent, child, anchor)
    },
    detach_node=fn(child) { self.detach_node(child) },
    destroy_node=fn(id) { self.destroy_node(id) },
    set_prop=fn(id, prop) { self.set_prop(id, prop) },
    set_listener=fn(id, cb) { self.set_listener(id, cb) },
    run_host_effect=fn(kind, target, arg) {
      self.run_host_effect(kind, target, arg)
    },
    set_window_title=fn(title) { self.set_window_title(title) },
    schedule_flush=fn(flush_cb) { self.schedule_flush(flush_cb) },
    schedule_frame=fn(frame_cb) { self.schedule_frame(frame_cb) },
    commit=fn() {
      if !self.closed {
        self.window.invalidate(erase=false) catch {
          _ => ()
        }
      }
    },
    engine_layout=true,
    viewport_size=fn() { self.viewport_size() },
    titlebar_safe_insets=fn() { @UiNative.Insets::zero() },
    measure_leaf=fn(id, avail_w, avail_h) {
      self.measure_leaf(id, avail_w, avail_h)
    },
    set_frame=fn(id, x, y, w, h) { self.set_frame(id, x, y, w, h) },
    set_scroll_content_size=fn(id, w, h) {
      self.set_scroll_content_size(id, w, h)
    },
    set_scroll_offset=fn(id, x, y) { self.set_scroll_offset(id, x, y) },
    bring_to_front=fn(parent_id, child_id) {
      self.bring_to_front(parent_id, child_id)
    },
    set_popover_frame=fn(id, w, h) { self.set_popover_frame(id, w, h) },
    apply_visuals=fn(id, vis, patch) { self.apply_visuals(id, vis, patch) },
    set_tracked_states=fn(id, mask) { self.set_tracked_states(id, mask) },
    custom_views=self.custom_views,
  )
}

///|
/// Mount a requirement-free `@Ui.UiComp` onto a `@Winuser.Window` via `Win32Surface`.
pub fn[Props, Model, Msg] mount_window(
  window : @Winuser.Window,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  device_hub? : @UiNative.DeviceHub,
  initial_url~ : String = "/",
  hydrated_state? : Json,
  graph? : @Reactive.Graph,
) -> (Win32Surface, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  let surface = Win32Surface::new(window, device_hub?)
  let mounted = @UiNativeReconciler.mount_root(
    surface.host_ops(),
    comp,
    props,
    initial_url~,
    hydrated_state?,
    graph?,
  )
  surface.relayout_cb = Some(fn() { mounted.relayout() })
  (surface, mounted)
}

///|
/// Pure-MoonBit Windows 11 WinUI 3 Fluent 2 native host surface for
/// `opraying/ui-native`. Uses WinUI 3 `Canvas` + `Border` containers driven by
/// Taffy absolute frames and native Fluent 2 controls (`Button`, `CheckBox`,
/// `ToggleSwitch`, `TextBox`, `Slider`, `ProgressBar`, `TextBlock`, `ScrollViewer`).

///|
extern "C" fn c_scb_set_color(
  scb_raw : UInt64,
  a : Byte,
  r : Byte,
  g : Byte,
  b : Byte,
) -> Unit = "uin_winui3_scb_set_color"

///|
extern "C" fn c_tb_set_fw(tb_raw : UInt64, weight : UInt16) -> Unit = "uin_winui3_textblock_set_font_weight"

///|
extern "C" fn c_set_event_dispatch(f : FuncRef[(Int) -> Unit]) -> Unit = "uin_winui3_set_event_dispatch"

///|
extern "C" fn c_subscribe_event(
  iface_raw : UInt64,
  add_slot : Int,
  cb_id : Int,
) -> Int64 = "uin_winui3_subscribe_event"

///|
let event_callbacks : Map[Int, () -> Unit] = Map([])

///|
let next_event_cb_id : Ref[Int] = { val: 1 }

///|
let event_dispatch_installed : Ref[Bool] = { val: false }

///|
fn dispatch_winui3_event(cb_id : Int) -> Unit {
  match event_callbacks.get(cb_id) {
    Some(cb) => cb()
    None => ()
  }
}

///|
fn ensure_event_dispatch() -> Unit {
  if !event_dispatch_installed.val {
    event_dispatch_installed.val = true
    c_set_event_dispatch(fn(id) { dispatch_winui3_event(id) })
  }
}

///|
fn register_event_cb(cb : () -> Unit) -> Int {
  ensure_event_dispatch()
  let id = next_event_cb_id.val
  next_event_cb_id.val = id + 1
  event_callbacks[id] = cb
  id
}

///|
priv enum WinUI3Widget {
  WContainer(
    @Microsoft_UI_Xaml_Controls.IBorder,
    @Win32Runtime.ComPtr
  ) // outer Border, inner Canvas children IVector
  WScroll(
    @Microsoft_UI_Xaml_Controls.IBorder,
    @Microsoft_UI_Xaml.IFrameworkElement,
    @Win32Runtime.ComPtr
  ) // outer Border, inner Canvas IFrameworkElement, children IVector
  WDivider(@Microsoft_UI_Xaml_Controls.IBorder)
  WLabel(@Microsoft_UI_Xaml_Controls.ITextBlock)
  WIcon(@Microsoft_UI_Xaml_Controls.ITextBlock)
  WButton(
    @Microsoft_UI_Xaml_Controls.IControl,
    @Microsoft_UI_Xaml_Controls.IContentControl
  )
  WSegmented(
    @Microsoft_UI_Xaml_Controls.IBorder,
    @Win32Runtime.ComPtr,
    Array[(String, @Win32Runtime.ComPtr)]
  )
  WCheckbox(
    @Microsoft_UI_Xaml_Controls.IContentControl,
    @Microsoft_UI_Xaml_Controls_Primitives.IToggleButton
  )
  WSwitch(@Microsoft_UI_Xaml_Controls.IToggleSwitch)
  WTextBox(@Microsoft_UI_Xaml_Controls.ITextBox)
  WSlider(@Microsoft_UI_Xaml_Controls_Primitives.IRangeBase)
  WProgress(@Microsoft_UI_Xaml_Controls_Primitives.IRangeBase)
  WEmpty(@Microsoft_UI_Xaml_Controls.IBorder)
}

///|
priv struct WinUI3Node {
  kind : @UiNative.NativeKind
  outer : @Microsoft_UI_Xaml.IUIElement
  outer_fe : @Microsoft_UI_Xaml.IFrameworkElement
  widget : WinUI3Widget
  mut parent_id : Int32?
  children : Array[Int32]
  mut text : String
  mut title : String
  mut symbol : String
  mut selected : String
  mut items : Array[(String, String)]
  mut font_size : Double
  multiline : Bool
  mut vertical : Bool
  mut popover_open : Bool
  mut leaf_pad_w : Double
  mut leaf_pad_h : Double
  mut surface_tok : @UiNative.SurfaceToken?
  mut border_on : Bool
  mut corner_radius : Double?
  mut color_tok : @UiNative.ColorToken?
  mut listener : ((@UiNativeReconciler.NativeEvent) -> Unit)?
  mut suppress_echo : Bool
  event_cb_ids : Array[Int]
}

///|
/// WinUI 3 Fluent 2 native host surface bound to a `@Microsoft_UI_Xaml.IWindow`.
pub struct WinUI3Surface {
  priv window : @Microsoft_UI_Xaml.IWindow
  priv canvas_statics : @Microsoft_UI_Xaml_Controls.ICanvasStatics
  priv pv : @Windows_Foundation.IPropertyValueStatics
  priv icon_font : @Win32Runtime.ComPtr?
  priv nodes : Map[Int32, WinUI3Node]
  priv mut next_id : Int32
  priv mut viewport_w : Double
  priv mut viewport_h : Double
  priv mut dark : Bool
  priv mut closed : Bool
}

///|
fn WinUI3Surface::make_brush(
  _self : WinUI3Surface,
  a : Byte,
  r : Byte,
  g : Byte,
  b : Byte,
) -> @Win32Runtime.ComPtr? {
  try {
    let scb = @Microsoft_UI_Xaml_Media.solid_color_brush_new()
    c_scb_set_color(scb.as_com().raw(), a, r, g, b)
    let brush = @Microsoft_UI_Xaml_Media.IBrush::query(scb.as_com())
    Some(brush.as_com())
  } catch {
    _ => None
  }
}

///|
fn WinUI3Surface::make_brush_rgba(
  self : WinUI3Surface,
  c : @TailwindTokens.RgbaColor,
) -> @Win32Runtime.ComPtr? {
  self.make_brush(
    c.a().to_byte(),
    c.r().to_byte(),
    c.g().to_byte(),
    c.b().to_byte(),
  )
}

///|
fn make_font_family(name : String) -> @Win32Runtime.ComPtr? {
  try {
    let fac = @Roapi.ro_get_activation_factory(
      "Microsoft.UI.Xaml.Media.FontFamily",
      @Microsoft_UI_Xaml_Media.IFontFamilyFactory::iid(),
    )
    let h = @Win32Runtime.HString::from_string(name)
    defer h.delete()
    let out_inner = FixedArray::make(8, b'\x00')
    let out_ff = FixedArray::make(8, b'\x00')
    let hr = fac.call4(
      6,
      h.raw_ptr(),
      0UL,
      @Win32Runtime.fixed_bytes_ptr(out_inner),
      @Win32Runtime.fixed_bytes_ptr(out_ff),
    )
    @Win32Runtime.check_hresult(hr)
    let raw = @Win32Runtime.read_u64_le_fixed(out_ff, 0)
    @Win32Runtime.ComPtr::from_raw(raw)
  } catch {
    _ => None
  }
}

///|
fn WinUI3Surface::box_str(
  self : WinUI3Surface,
  s : String,
) -> @Win32Runtime.ComPtr? {
  let res : Result[@Win32Runtime.ComPtr, @Win32Runtime.Win32Failure] = Ok(
    self.pv.create_string(s),
  ) catch {
    e => Err(e)
  }
  match res {
    Ok(p) => Some(p)
    Err(_) => None
  }
}

///|
fn WinUI3Surface::box_bool(
  self : WinUI3Surface,
  b : Bool,
) -> @Win32Runtime.ComPtr? {
  let res : Result[@Win32Runtime.ComPtr, @Win32Runtime.Win32Failure] = Ok(
    self.pv.create_boolean(b),
  ) catch {
    e => Err(e)
  }
  match res {
    Ok(p) => Some(p)
    Err(_) => None
  }
}

///|
fn make_border_canvas() -> (
  @Microsoft_UI_Xaml_Controls.IBorder,
  @Win32Runtime.ComPtr,
  @Microsoft_UI_Xaml.IUIElement,
  @Microsoft_UI_Xaml.IFrameworkElement,
) raise @Win32Runtime.Win32Failure {
  let border_raw = @Roapi.ro_activate_instance(
    "Microsoft.UI.Xaml.Controls.Border",
  )
  let border = @Microsoft_UI_Xaml_Controls.IBorder::query(border_raw)
  let canvas_raw = @Roapi.ro_activate_instance(
    "Microsoft.UI.Xaml.Controls.Canvas",
  )
  let canvas_ui = @Microsoft_UI_Xaml.IUIElement::query(canvas_raw)
  let canvas_panel = @Microsoft_UI_Xaml_Controls.IPanel::query(canvas_raw)
  let kids = match canvas_panel.children() {
    Some(c) => c
    None => @Win32Runtime.raise_hresult(-2147467261)
  }
  border.set_child(canvas_ui)
  let outer = @Microsoft_UI_Xaml.IUIElement::query(border_raw)
  let outer_fe = @Microsoft_UI_Xaml.IFrameworkElement::query(border_raw)
  (border, kids, outer, outer_fe)
}

///|
/// Create a `WinUI3Surface` mounted onto `window` with initial viewport size.
pub fn WinUI3Surface::new(
  window : @Microsoft_UI_Xaml.IWindow,
  width? : Double = 1180.0,
  height? : Double = 780.0,
  dark? : Bool = false,
) -> WinUI3Surface raise @Win32Runtime.Win32Failure {
  let canvas_fac = @Roapi.ro_get_activation_factory(
    "Microsoft.UI.Xaml.Controls.Canvas",
    @Microsoft_UI_Xaml_Controls.ICanvasStatics::iid(),
  )
  let canvas_statics = @Microsoft_UI_Xaml_Controls.ICanvasStatics::query(
    canvas_fac,
  )
  let pv_fac = @Roapi.ro_get_activation_factory(
    "Windows.Foundation.PropertyValue",
    @Windows_Foundation.IPropertyValueStatics::iid(),
  )
  let pv = @Windows_Foundation.IPropertyValueStatics::query(pv_fac)
  let icon_font = make_font_family("Segoe Fluent Icons")

  let (border, kids, outer, outer_fe) = make_border_canvas()
  outer_fe.set_width(width)
  outer_fe.set_height(height)
  outer_fe.set_requested_theme(
    if dark {
      @Microsoft_UI_Xaml.ElementTheme::Dark
    } else {
      @Microsoft_UI_Xaml.ElementTheme::Light
    },
  )
  window.set_content(outer)

  let root_node : WinUI3Node = {
    kind: Root,
    outer,
    outer_fe,
    widget: WContainer(border, kids),
    parent_id: None,
    children: [],
    text: "",
    title: "",
    symbol: "",
    selected: "",
    items: [],
    font_size: 13.0,
    multiline: false,
    vertical: false,
    popover_open: false,
    leaf_pad_w: 0.0,
    leaf_pad_h: 0.0,
    surface_tok: Some(Window),
    border_on: false,
    corner_radius: None,
    color_tok: None,
    listener: None,
    suppress_echo: false,
    event_cb_ids: [],
  }
  let surf : WinUI3Surface = {
    window,
    canvas_statics,
    pv,
    icon_font,
    nodes: Map([(0, root_node)]),
    next_id: 1,
    viewport_w: width,
    viewport_h: height,
    dark,
    closed: false,
  }
  surf.apply_semantic_surface(root_node)
  surf
}

///|
pub fn WinUI3Surface::set_viewport_size(
  self : WinUI3Surface,
  width : Double,
  height : Double,
) -> Unit {
  self.viewport_w = width
  self.viewport_h = height
  match self.nodes.get(0) {
    Some(root) => {
      root.outer_fe.set_width(width.max(0.0)) catch {
        _ => ()
      }
      root.outer_fe.set_height(height.max(0.0)) catch {
        _ => ()
      }
    }
    None => ()
  }
}

///|
pub fn WinUI3Surface::close(self : WinUI3Surface) -> Unit {
  self.closed = true
}

///|
pub fn WinUI3Surface::set_dark_theme(self : WinUI3Surface, dark : Bool) -> Unit {
  self.dark = dark
  match self.nodes.get(0) {
    Some(root) => {
      root.outer_fe.set_requested_theme(
        if dark {
          @Microsoft_UI_Xaml.ElementTheme::Dark
        } else {
          @Microsoft_UI_Xaml.ElementTheme::Light
        },
      ) catch {
        _ => ()
      }
      self.apply_semantic_surface(root)
    }
    None => ()
  }
  for _, n in self.nodes {
    self.apply_semantic_surface(n)
    self.apply_semantic_color(n)
  }
}

///|
fn WinUI3Surface::apply_semantic_surface(
  self : WinUI3Surface,
  node : WinUI3Node,
) -> Unit {
  let border_opt : @Microsoft_UI_Xaml_Controls.IBorder? = match node.widget {
    WContainer(b, _) | WScroll(b, _, _) | WSegmented(b, _, _) => Some(b)
    WDivider(b) | WEmpty(b) => Some(b)
    _ => None
  }
  guard border_opt is Some(border) else { return }
  let d = self.dark
  match node.surface_tok {
    Some(Window) =>
      match
        (if d {
          self.make_brush(b'\xFF', b'\x20', b'\x20', b'\x20')
        } else {
          self.make_brush(b'\xFF', b'\xF3', b'\xF3', b'\xF3')
        }) {
        Some(br) => border.set_background(br) catch { _ => () }
        None => ()
      }
    Some(Sidebar) =>
      match
        (if d {
          self.make_brush(b'\xFF', b'\x1C', b'\x1C', b'\x1C')
        } else {
          self.make_brush(b'\xFF', b'\xEC', b'\xEC', b'\xEE')
        }) {
        Some(br) => border.set_background(br) catch { _ => () }
        None => ()
      }
    Some(Toolbar) =>
      match
        (if d {
          self.make_brush(b'\xFF', b'\x25', b'\x25', b'\x25')
        } else {
          self.make_brush(b'\xFF', b'\xF7', b'\xF7', b'\xF8')
        }) {
        Some(br) => border.set_background(br) catch { _ => () }
        None => ()
      }
    Some(Card) => {
      match
        (if d {
          self.make_brush(b'\xFF', b'\x2B', b'\x2B', b'\x2B')
        } else {
          self.make_brush(b'\xFF', b'\xFF', b'\xFF', b'\xFF')
        }) {
        Some(br) => border.set_background(br) catch { _ => () }
        None => ()
      }
      border.set_corner_radius({
        top_left: 8.0,
        top_right: 8.0,
        bottom_right: 8.0,
        bottom_left: 8.0,
      }) catch {
        _ => ()
      }
    }
    Some(SubtleCard) => {
      match
        (if d {
          self.make_brush(b'\xFF', b'\x2D', b'\x2D', b'\x30')
        } else {
          self.make_brush(b'\xFF', b'\xF6', b'\xF6', b'\xF8')
        }) {
        Some(br) => border.set_background(br) catch { _ => () }
        None => ()
      }
      border.set_corner_radius({
        top_left: 8.0,
        top_right: 8.0,
        bottom_right: 8.0,
        bottom_left: 8.0,
      }) catch {
        _ => ()
      }
    }
    Some(SelectedRow) | Some(Banner) => {
      match
        (if d {
          self.make_brush(b'\x44', b'\x4C', b'\xC2', b'\xFF')
        } else {
          self.make_brush(b'\x22', b'\x00', b'\x67', b'\xC0')
        }) {
        Some(br) => border.set_background(br) catch { _ => () }
        None => ()
      }
      border.set_corner_radius({
        top_left: 6.0,
        top_right: 6.0,
        bottom_right: 6.0,
        bottom_left: 6.0,
      }) catch {
        _ => ()
      }
    }
    Some(Popover) => {
      match
        (if d {
          self.make_brush(b'\xFF', b'\x2C', b'\x2C', b'\x2C')
        } else {
          self.make_brush(b'\xFF', b'\xFF', b'\xFF', b'\xFF')
        }) {
        Some(br) => border.set_background(br) catch { _ => () }
        None => ()
      }
      border.set_corner_radius({
        top_left: 8.0,
        top_right: 8.0,
        bottom_right: 8.0,
        bottom_left: 8.0,
      }) catch {
        _ => ()
      }
    }
    _ => ()
  }
  if node.border_on || node.kind == Divider {
    let br_opt = if d {
      self.make_brush(b'\xFF', b'\x3D', b'\x3D', b'\x3D')
    } else {
      self.make_brush(b'\xFF', b'\xDF', b'\xDF', b'\xE2')
    }
    match br_opt {
      Some(br) => {
        if node.kind == Divider {
          border.set_background(br) catch {
            _ => ()
          }
        } else {
          border.set_border_brush(br) catch {
            _ => ()
          }
          border.set_border_thickness({
            left: 1.0,
            top: 1.0,
            right: 1.0,
            bottom: 1.0,
          }) catch {
            _ => ()
          }
        }
      }
      None => ()
    }
  }
  match node.corner_radius {
    Some(rad) =>
      border.set_corner_radius({
        top_left: rad,
        top_right: rad,
        bottom_right: rad,
        bottom_left: rad,
      }) catch {
        _ => ()
      }
    None => ()
  }
}

///|
fn WinUI3Surface::apply_semantic_color(
  self : WinUI3Surface,
  node : WinUI3Node,
) -> Unit {
  let tb_opt : @Microsoft_UI_Xaml_Controls.ITextBlock? = match node.widget {
    WLabel(tb) | WIcon(tb) => Some(tb)
    _ => None
  }
  guard tb_opt is Some(tb) else { return }
  let d = self.dark
  let br_opt = match node.color_tok {
    Some(Primary) | None =>
      if d {
        self.make_brush(b'\xFF', b'\xF3', b'\xF3', b'\xF3')
      } else {
        self.make_brush(b'\xFF', b'\x1B', b'\x1B', b'\x1B')
      }
    Some(Secondary) =>
      if d {
        self.make_brush(b'\xFF', b'\xA6', b'\xA6', b'\xA6')
      } else {
        self.make_brush(b'\xFF', b'\x5C', b'\x5C', b'\x5C')
      }
    Some(Tertiary) =>
      if d {
        self.make_brush(b'\xFF', b'\x80', b'\x80', b'\x80')
      } else {
        self.make_brush(b'\xFF', b'\x86', b'\x86', b'\x8A')
      }
    Some(Accent) | Some(Blue) =>
      if d {
        self.make_brush(b'\xFF', b'\x60', b'\xCD', b'\xFF')
      } else {
        self.make_brush(b'\xFF', b'\x00', b'\x67', b'\xC0')
      }
    Some(Green) => self.make_brush(b'\xFF', b'\x0F', b'\x7B', b'\x0F')
    Some(Orange) => self.make_brush(b'\xFF', b'\xC8', b'\x5A', b'\x00')
    Some(Teal) => self.make_brush(b'\xFF', b'\x00', b'\x78', b'\x7A')
    Some(Purple) => self.make_brush(b'\xFF', b'\x74', b'\x4D', b'\xA9')
    Some(Pink) => self.make_brush(b'\xFF', b'\xC2', b'\x39', b'\xB3')
    Some(Danger) => self.make_brush(b'\xFF', b'\xC4', b'\x2B', b'\x1C')
  }
  match br_opt {
    Some(br) => tb.set_foreground(br) catch { _ => () }
    None => ()
  }
}

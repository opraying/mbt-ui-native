///|
priv enum DomWidgetKind {
  DContainer(@Dom.Element)
  DDivider(@Dom.Element)
  DPopover(@Dom.Element, @Dom.Element, @Dom.Element) // wrap, trigger btn, panel
  DText(@Dom.Element)
  DIcon(@Dom.Element)
  DButton(@Dom.Element)
  DRowButton(@Dom.Element)
  DCheckbox(@Dom.Element, @Dom.Element, @Dom.Element) // label, input, span
  DSwitch(@Dom.Element, @Dom.Element, @Dom.Element) // label, input, span
  DSegmented(@Dom.Element, Array[(String, @Dom.Element)])
  DMenuButton(@Dom.Element, @Dom.Element, @Dom.Element) // wrap, trigger btn, popup
  DInput(@Dom.Element)
  DSlider(@Dom.Element)
  DProgress(@Dom.Element)
}

///|
priv struct DomNode {
  kind : @UiNative.NativeKind
  widget : DomWidgetKind
  mut listener : ((@UiNativeReconciler.NativeEvent) -> Unit)?
  subs : Array[@JsRuntime.Subscription]
  tracked_subs : Array[@JsRuntime.Subscription]
  item_subs : Array[@JsRuntime.Subscription]
  dismiss_subs : Array[@JsRuntime.Subscription]
  mut syncing : Bool
  mut disposed : Bool
  mut hidden : Bool
  mut layout_display : String
  mut hover_enabled : Bool
  mut tracked_states : UInt32
  mut title : String
  mut symbol : String
  mut selected : String
  mut min_val : Double
  mut max_val : Double
  mut num_val : Double
  mut indeterminate : Bool
  mut menu_open : Bool
  mut surface_class : String?
  mut role_class : String?
  mut color_class : String?
  mut variant_class : String?
  mut testid : String
}

///|
/// Semantic HTML5 / Browser DOM host surface for `opraying/ui-native`.
///
/// Renders all 22 `@UiNative.NativeKind` widgets as accessible HTML5 elements
/// styled via CSS custom properties so any `@UiNative` application runs in Web
/// browsers with zero application code changes.
pub struct DomNativeSurface {
  priv doc : @Dom.Document
  priv container : @Dom.Element
  priv mut next_id : Int32
  priv nodes : Map[Int32, DomNode]
  priv testids : Map[String, Int32]
  priv mut closed : Bool
}

///|
fn DomNode::outer_el(self : DomNode) -> @Dom.Element {
  match self.widget {
    DContainer(el) => el
    DDivider(el) => el
    DPopover(wrap, _, _) => wrap
    DText(el) => el
    DIcon(el) => el
    DButton(el) => el
    DRowButton(el) => el
    DCheckbox(lbl, _, _) => lbl
    DSwitch(lbl, _, _) => lbl
    DSegmented(el, _) => el
    DMenuButton(wrap, _, _) => wrap
    DInput(el) => el
    DSlider(el) => el
    DProgress(el) => el
  }
}

///|
fn DomNode::child_host_el(self : DomNode) -> @Dom.Element {
  match self.widget {
    DPopover(_, _, panel) => panel
    _ => self.outer_el()
  }
}

///|
fn DomNode::focus_el(self : DomNode) -> @Dom.Element {
  match self.widget {
    DCheckbox(_, inp, _) | DSwitch(_, inp, _) => inp
    DPopover(_, btn, _) | DMenuButton(_, btn, _) => btn
    _ => self.outer_el()
  }
}

///|
fn DomNode::emit(self : DomNode, ev : @UiNativeReconciler.NativeEvent) -> Unit {
  if self.disposed || self.syncing {
    return
  }
  match self.listener {
    Some(cb) => cb(ev)
    None => ()
  }
}

///|
fn set_attr_safe(el : @Dom.Element, name : String, value : String) -> Unit {
  el.set_attribute(name, value) catch {
    _ => ()
  }
}

///|
fn remove_attr_safe(el : @Dom.Element, name : String) -> Unit {
  el.remove_attribute(name) catch {
    _ => ()
  }
}

///|
fn set_style(el : @Dom.Element, prop : String, value : String) -> Unit {
  let style = el.as_any().get_prop("style")
  if !@JsRuntime.is_nullish(style) {
    style.set_prop(prop, @JsRuntime.any(value))
  }
}

///|
fn add_class(el : @Dom.Element, cls : String) -> Unit {
  if cls.is_empty() {
    return
  }
  let cl = el.as_any().get_prop("classList")
  if !@JsRuntime.is_nullish(cl) {
    ignore(cl.call("add", [@JsRuntime.any(cls)]))
  }
}

///|
fn remove_class(el : @Dom.Element, cls : String) -> Unit {
  if cls.is_empty() {
    return
  }
  let cl = el.as_any().get_prop("classList")
  if !@JsRuntime.is_nullish(cl) {
    ignore(cl.call("remove", [@JsRuntime.any(cls)]))
  }
}

///|
fn replace_dom_class(
  el : @Dom.Element,
  prev : String?,
  next : String?,
) -> String? {
  match prev {
    Some(old_cls) if next != Some(old_cls) => remove_class(el, old_cls)
    _ => ()
  }
  match next {
    Some(new_cls) if prev != Some(new_cls) => add_class(el, new_cls)
    _ => ()
  }
  next
}

///|
fn create_el_or_abort(doc : @Dom.Document, tag : String) -> @Dom.Element {
  doc.create_element(tag) catch {
    err => abort("DomNativeSurface: create_element(\{tag}) failed: \{err}")
  }
}

///|
fn ensure_theme_stylesheet(doc : @Dom.Document) -> Unit {
  let existing = doc.get_element_by_id(DOM_STYLE_ELEMENT_ID) catch { _ => None }
  if existing is Some(_) {
    return
  }
  let style_el = doc.create_element("style") catch { _ => return }
  set_attr_safe(style_el, "id", DOM_STYLE_ELEMENT_ID)
  style_el.set_text_content(DOM_THEME_CSS)
  let head_any = doc.as_any().get_prop("head")
  if !@JsRuntime.is_nullish(head_any) {
    ignore(head_any.call("appendChild", [style_el.as_any()]))
  } else {
    match doc.document_element() {
      Some(root_el) =>
        ignore(root_el.append_child(style_el.as_node())) catch {
          _ => ()
        }
      None => ()
    }
  }
}

///|
fn new_dom_node(kind : @UiNative.NativeKind, widget : DomWidgetKind) -> DomNode {
  {
    kind,
    widget,
    listener: None,
    subs: [],
    tracked_subs: [],
    item_subs: [],
    dismiss_subs: [],
    syncing: false,
    disposed: false,
    hidden: false,
    layout_display: "",
    hover_enabled: false,
    tracked_states: 0U,
    title: "",
    symbol: "",
    selected: "",
    min_val: 0.0,
    max_val: 1.0,
    num_val: 0.0,
    indeterminate: false,
    menu_open: false,
    surface_class: None,
    role_class: None,
    color_class: None,
    variant_class: None,
    testid: "",
  }
}

///|
fn dom_surface_class(tok : @UiNative.SurfaceToken) -> String? {
  match tok {
    None => Option::None
    Window => Some("uin-surface-window")
    Sidebar => Some("uin-surface-sidebar")
    Toolbar => Some("uin-surface-toolbar")
    Card => Some("uin-surface-card")
    SelectedRow => Some("uin-surface-selected-row")
    SubtleCard => Some("uin-surface-subtle-card")
    Banner => Some("uin-surface-banner")
    Popover => Some("uin-surface-popover")
  }
}

///|
fn dom_role_class(role : @UiNative.TextRole) -> String {
  match role {
    HeroTitle => "uin-role-hero-title"
    Title => "uin-role-title"
    SectionHeader => "uin-role-section-header"
    Body => "uin-role-body"
    Caption => "uin-role-caption"
    Mono => "uin-role-mono"
  }
}

///|
fn dom_color_class(color : @UiNative.ColorToken) -> String {
  match color {
    Primary => "uin-color-primary"
    Secondary => "uin-color-secondary"
    Tertiary => "uin-color-tertiary"
    Accent => "uin-color-accent"
    Blue => "uin-color-blue"
    Green => "uin-color-green"
    Orange => "uin-color-orange"
    Teal => "uin-color-teal"
    Purple => "uin-color-purple"
    Pink => "uin-color-pink"
    Danger => "uin-color-danger"
  }
}

///|
fn dom_variant_class(variant : String) -> String? {
  match variant {
    "accent" | "primary" | "suggested" => Some("uin-button-accent")
    "danger" | "destructive" => Some("uin-button-danger")
    "plain" | "ghost" | "flat" | "borderless" => Some("uin-button-plain")
    _ => None
  }
}

///|
fn dom_font_weight_css(w : @UiNative.FontWeight) -> String {
  match w {
    Regular => "400"
    Medium => "500"
    Semibold => "600"
    Bold => "700"
  }
}

///|
fn px(v : Double) -> String {
  "\{v}px"
}

///|
fn dom_grid_tracks_css(tracks : Array[@UiNative.GridTrack]) -> String {
  if tracks.is_empty() {
    return ""
  }
  let buf = StringBuilder()
  for i in 0..<tracks.length() {
    if i > 0 {
      buf.write_string(" ")
    }
    match tracks[i] {
      Px(v) => buf.write_string("\{v}px")
      Fr(v) => buf.write_string("\{v}fr")
      Percent(v) => buf.write_string("\{v}%")
      Auto => buf.write_string("auto")
      MinMaxPxFr(a, b) => buf.write_string("minmax(\{a}px, \{b}fr)")
    }
  }
  buf.to_string()
}

///|
fn dom_justify_css(j : @UiNative.Justify) -> String {
  match j {
    Start => "flex-start"
    Center => "center"
    End => "flex-end"
    SpaceBetween => "space-between"
    SpaceAround => "space-around"
    SpaceEvenly => "space-evenly"
  }
}

///|
fn dom_wrap_css(w : @UiNative.WrapMode) -> String {
  match w {
    NoWrap => "nowrap"
    Wrap => "wrap"
  }
}

///|
fn render_button_label(
  doc : @Dom.Document,
  btn : @Dom.Element,
  title : String,
  symbol : String,
) -> Unit {
  btn.set_text_content("")
  if !symbol.is_empty() {
    let icon_span = create_el_or_abort(doc, "span")
    icon_span.set_class_name("uin-icon")
    set_attr_safe(icon_span, "aria-hidden", "true")
    icon_span.set_text_content(sf_symbol_to_glyph(symbol))
    ignore(btn.append_child(icon_span.as_node())) catch {
      _ => ()
    }
  }
  if !title.is_empty() {
    let lbl_span = create_el_or_abort(doc, "span")
    lbl_span.set_text_content(title)
    ignore(btn.append_child(lbl_span.as_node())) catch {
      _ => ()
    }
  }
  if !title.is_empty() {
    set_attr_safe(btn, "aria-label", title)
  } else if !symbol.is_empty() {
    set_attr_safe(btn, "aria-label", symbol)
  }
}

///|
fn sync_dom_progress(node : DomNode, el : @Dom.Element) -> Unit {
  if node.indeterminate {
    remove_attr_safe(el, "value")
    remove_attr_safe(el, "aria-valuenow")
  } else {
    let span = node.max_val - node.min_val
    let max_attr = if span > 0.0 { span } else { 1.0 }
    let shifted = node.num_val - node.min_val
    let clamped = if shifted < 0.0 {
      0.0
    } else if shifted > max_attr {
      max_attr
    } else {
      shifted
    }
    set_attr_safe(el, "max", max_attr.to_string())
    set_attr_safe(el, "value", clamped.to_string())
    set_attr_safe(el, "aria-valuemin", node.min_val.to_string())
    set_attr_safe(el, "aria-valuemax", node.max_val.to_string())
    set_attr_safe(el, "aria-valuenow", node.num_val.to_string())
  }
}

///|
fn clear_dismiss_subs(node : DomNode) -> Unit {
  for sub in node.dismiss_subs {
    sub.cancel()
  }
  node.dismiss_subs.clear()
}

///|
fn install_outside_dismiss(
  doc : @Dom.Document,
  node : DomNode,
  wrap : @Dom.Element,
  on_dismiss : () -> Unit,
) -> Unit {
  clear_dismiss_subs(node)
  let sub_key = doc.on("keydown", fn(ev) {
    let key_any = @JsRuntime.any(ev).get_prop("key")
    if !@JsRuntime.is_nullish(key_any) && key_any.to_string() == "Escape" {
      on_dismiss()
    }
  })
  let sub_ptr = doc.on("pointerdown", fn(ev) {
    let target_any = @JsRuntime.any(ev).get_prop("target")
    if @JsRuntime.is_nullish(target_any) {
      return
    }
    let contained = wrap.as_any().call("contains", [target_any])
    if @JsRuntime.from_any(contained) == false {
      on_dismiss()
    }
  })
  node.dismiss_subs.push(sub_key)
  node.dismiss_subs.push(sub_ptr)
}

///|
/// Create a new `DomNativeSurface` bound to `doc` and `container`.
///
/// Injects the semantic `opraying/ui-native` CSS theme stylesheet once per
/// document and configures `container` as the root flex container.
pub fn DomNativeSurface::new(
  doc : @Dom.Document,
  container : @Dom.Element,
) -> DomNativeSurface {
  ensure_theme_stylesheet(doc)
  add_class(container, "uin-root")
  let root_node = new_dom_node(
    @UiNative.NativeKind::Root,
    DContainer(container),
  )
  let nodes : Map[Int32, DomNode] = Map([])
  nodes[0] = root_node
  { doc, container, next_id: 1, nodes, testids: Map([]), closed: false, }
}

///|
/// Return the root node handle (`0`).
pub fn DomNativeSurface::root_id(self : DomNativeSurface) -> Int32 {
  ignore(self)
  0
}

///|
/// Look up the live DOM `@Dom.Element` for a node handle.
pub fn DomNativeSurface::element_of(
  self : DomNativeSurface,
  id : Int32,
) -> @Dom.Element? {
  self.nodes.get(id).map(fn(n) { n.outer_el() })
}

///|
/// Look up a live node handle by its `testid` prop.
pub fn DomNativeSurface::node_by_testid(
  self : DomNativeSurface,
  testid : String,
) -> Int32? {
  self.testids.get(testid)
}

///|
/// Override the active CSS theme on this surface (`"light"`, `"dark"`, or `"system"`).
pub fn DomNativeSurface::set_theme(
  self : DomNativeSurface,
  theme : String,
) -> Unit {
  if theme == "light" || theme == "dark" {
    set_attr_safe(self.container, "data-uin-theme", theme)
  } else {
    remove_attr_safe(self.container, "data-uin-theme")
  }
}

///|
/// Cancel all DOM event subscriptions owned by this surface.
pub fn DomNativeSurface::close(self : DomNativeSurface) -> Unit {
  if self.closed {
    return
  }
  self.closed = true
  for _, node in self.nodes {
    node.disposed = true
    node.listener = None
    for sub in node.subs {
      sub.cancel()
    }
    node.subs.clear()
    for sub in node.tracked_subs {
      sub.cancel()
    }
    node.tracked_subs.clear()
    for sub in node.item_subs {
      sub.cancel()
    }
    node.item_subs.clear()
    clear_dismiss_subs(node)
  }
  self.nodes.clear()
  self.testids.clear()
}

///|
fn DomNativeSurface::create_node(
  self : DomNativeSurface,
  kind : @UiNative.NativeKind,
) -> Int32 {
  let id = self.next_id
  self.next_id += 1
  let widget : DomWidgetKind = match kind {
    Root | VStack => {
      let el = create_el_or_abort(self.doc, "div")
      el.set_class_name("uin-vstack")
      DContainer(el)
    }
    HStack => {
      let el = create_el_or_abort(self.doc, "div")
      el.set_class_name("uin-hstack")
      DContainer(el)
    }
    ZStack => {
      let el = create_el_or_abort(self.doc, "div")
      el.set_class_name("uin-zstack")
      DContainer(el)
    }
    Grid => {
      let el = create_el_or_abort(self.doc, "div")
      el.set_class_name("uin-grid")
      set_style(el, "display", "grid")
      DContainer(el)
    }
    Scroll => {
      let el = create_el_or_abort(self.doc, "div")
      el.set_class_name("uin-scroll")
      DContainer(el)
    }
    Spacer => {
      let el = create_el_or_abort(self.doc, "div")
      el.set_class_name("uin-spacer")
      set_attr_safe(el, "aria-hidden", "true")
      DContainer(el)
    }
    Divider => {
      let el = create_el_or_abort(self.doc, "hr")
      el.set_class_name("uin-divider")
      set_attr_safe(el, "role", "separator")
      set_attr_safe(el, "aria-orientation", "horizontal")
      DDivider(el)
    }
    Popover => {
      let wrap = create_el_or_abort(self.doc, "div")
      wrap.set_class_name("uin-popover-wrap")
      let btn = create_el_or_abort(self.doc, "button")
      btn.set_class_name("uin-button uin-popover-trigger")
      set_attr_safe(btn, "type", "button")
      set_attr_safe(btn, "aria-haspopup", "dialog")
      set_attr_safe(btn, "aria-expanded", "false")
      let panel = create_el_or_abort(self.doc, "div")
      panel.set_class_name("uin-popover-panel")
      set_attr_safe(panel, "role", "dialog")
      set_attr_safe(panel, "hidden", "")
      ignore(wrap.append_child(btn.as_node())) catch {
        _ => ()
      }
      ignore(wrap.append_child(panel.as_node())) catch {
        _ => ()
      }
      DPopover(wrap, btn, panel)
    }
    Label => {
      let el = create_el_or_abort(self.doc, "span")
      el.set_class_name("uin-label")
      DText(el)
    }
    Paragraph => {
      let el = create_el_or_abort(self.doc, "p")
      el.set_class_name("uin-paragraph")
      DText(el)
    }
    Icon => {
      let el = create_el_or_abort(self.doc, "span")
      el.set_class_name("uin-icon")
      set_attr_safe(el, "role", "img")
      DIcon(el)
    }
    Image => {
      let el = create_el_or_abort(self.doc, "img")
      el.set_class_name("uin-image")
      DIcon(el)
    }
    RefreshControl => {
      let el = create_el_or_abort(self.doc, "div")
      el.set_class_name("uin-refresh-control")
      DContainer(el)
    }
    Custom(_) => {
      let el = create_el_or_abort(self.doc, "div")
      el.set_class_name("uin-custom")
      DContainer(el)
    }
    Button => {
      let el = create_el_or_abort(self.doc, "button")
      el.set_class_name("uin-button")
      set_attr_safe(el, "type", "button")
      DButton(el)
    }
    RowButton => {
      let el = create_el_or_abort(self.doc, "button")
      el.set_class_name("uin-row-button")
      set_attr_safe(el, "type", "button")
      DRowButton(el)
    }
    Checkbox => {
      let lbl = create_el_or_abort(self.doc, "label")
      lbl.set_class_name("uin-checkbox")
      let inp = create_el_or_abort(self.doc, "input")
      set_attr_safe(inp, "type", "checkbox")
      let text = create_el_or_abort(self.doc, "span")
      ignore(lbl.append_child(inp.as_node())) catch {
        _ => ()
      }
      ignore(lbl.append_child(text.as_node())) catch {
        _ => ()
      }
      DCheckbox(lbl, inp, text)
    }
    Switch => {
      let lbl = create_el_or_abort(self.doc, "label")
      lbl.set_class_name("uin-switch")
      let inp = create_el_or_abort(self.doc, "input")
      set_attr_safe(inp, "type", "checkbox")
      set_attr_safe(inp, "role", "switch")
      let text = create_el_or_abort(self.doc, "span")
      ignore(lbl.append_child(inp.as_node())) catch {
        _ => ()
      }
      ignore(lbl.append_child(text.as_node())) catch {
        _ => ()
      }
      DSwitch(lbl, inp, text)
    }
    Segmented => {
      let el = create_el_or_abort(self.doc, "div")
      el.set_class_name("uin-segmented")
      set_attr_safe(el, "role", "radiogroup")
      DSegmented(el, [])
    }
    MenuButton => {
      let wrap = create_el_or_abort(self.doc, "div")
      wrap.set_class_name("uin-menu-wrap")
      let btn = create_el_or_abort(self.doc, "button")
      btn.set_class_name("uin-button uin-menu-trigger")
      set_attr_safe(btn, "type", "button")
      set_attr_safe(btn, "aria-haspopup", "menu")
      set_attr_safe(btn, "aria-expanded", "false")
      let popup = create_el_or_abort(self.doc, "div")
      popup.set_class_name("uin-menu-popup")
      set_attr_safe(popup, "role", "menu")
      set_attr_safe(popup, "hidden", "")
      ignore(wrap.append_child(btn.as_node())) catch {
        _ => ()
      }
      ignore(wrap.append_child(popup.as_node())) catch {
        _ => ()
      }
      DMenuButton(wrap, btn, popup)
    }
    SearchField => {
      let el = create_el_or_abort(self.doc, "input")
      el.set_class_name("uin-input uin-search-field")
      set_attr_safe(el, "type", "search")
      set_attr_safe(el, "role", "searchbox")
      DInput(el)
    }
    TextField => {
      let el = create_el_or_abort(self.doc, "input")
      el.set_class_name("uin-input uin-text-field")
      set_attr_safe(el, "type", "text")
      set_attr_safe(el, "role", "textbox")
      DInput(el)
    }
    Slider => {
      let el = create_el_or_abort(self.doc, "input")
      el.set_class_name("uin-slider")
      set_attr_safe(el, "type", "range")
      set_attr_safe(el, "min", "0")
      set_attr_safe(el, "max", "1")
      set_attr_safe(el, "step", "any")
      DSlider(el)
    }
    Progress => {
      let el = create_el_or_abort(self.doc, "progress")
      el.set_class_name("uin-progress")
      set_attr_safe(el, "max", "1")
      set_attr_safe(el, "value", "0")
      DProgress(el)
    }
  }
  let node = new_dom_node(kind, widget)
  // Wire semantic DOM events once; handlers consult `node.listener` & `node.syncing`.
  match widget {
    DContainer(el) =>
      if kind == Scroll {
        node.subs.push(
          el.on("scroll", fn(_ev) {
            let sx_any = el.as_any().get_prop("scrollLeft")
            let sy_any = el.as_any().get_prop("scrollTop")
            let sx : Double = if @JsRuntime.is_nullish(sx_any) {
              0.0
            } else {
              @JsRuntime.from_any(sx_any)
            }
            let sy : Double = if @JsRuntime.is_nullish(sy_any) {
              0.0
            } else {
              @JsRuntime.from_any(sy_any)
            }
            node.emit(Scroll(sx, sy))
          }),
        )
      }
    DButton(btn) | DRowButton(btn) =>
      node.subs.push(btn.on("click", fn(_ev) { node.emit(Press) }))
    DPopover(_, btn, _) =>
      node.subs.push(btn.on("click", fn(_ev) { node.emit(Press) }))
    DCheckbox(_, inp, _) | DSwitch(_, inp, _) =>
      node.subs.push(
        inp.on("change", fn(_ev) {
          let checked : Bool = @JsRuntime.from_any(
            inp.as_any().get_prop("checked"),
          )
          node.emit(ChangeBool(checked))
        }),
      )
    DMenuButton(wrap, btn, popup) =>
      node.subs.push(
        btn.on("click", fn(_ev) {
          if node.disposed {
            return
          }
          node.menu_open = !node.menu_open
          if node.menu_open {
            remove_attr_safe(popup, "hidden")
            set_attr_safe(btn, "aria-expanded", "true")
            install_outside_dismiss(self.doc, node, wrap, fn() {
              node.menu_open = false
              set_attr_safe(popup, "hidden", "")
              set_attr_safe(btn, "aria-expanded", "false")
              clear_dismiss_subs(node)
            })
          } else {
            set_attr_safe(popup, "hidden", "")
            set_attr_safe(btn, "aria-expanded", "false")
            clear_dismiss_subs(node)
          }
        }),
      )
    DInput(inp) => {
      node.subs.push(
        inp.on("input", fn(_ev) {
          let v_any = inp.as_any().get_prop("value")
          let v = if @JsRuntime.is_nullish(v_any) {
            ""
          } else {
            v_any.to_string()
          }
          node.emit(Edit(v))
        }),
      )
      node.subs.push(
        inp.on("focus", fn(_ev) { node.emit(Focus(true)) }),
      )
      node.subs.push(
        inp.on("blur", fn(_ev) { node.emit(Focus(false)) }),
      )
      node.subs.push(
        inp.on("keydown", fn(ev) {
          let k_any = @JsRuntime.any(ev).get_prop("key")
          let k = if @JsRuntime.is_nullish(k_any) {
            ""
          } else {
            k_any.to_string()
          }
          if !k.is_empty() {
            node.emit(KeyDown(k))
          }
        }),
      )
    }
    DSlider(inp) =>
      node.subs.push(
        inp.on("input", fn(_ev) {
          let v_any = inp.as_any().get_prop("valueAsNumber")
          let v : Double = if @JsRuntime.is_nullish(v_any) {
            0.0
          } else {
            @JsRuntime.from_any(v_any)
          }
          node.emit(ChangeNum(v))
        }),
      )
    _ => ()
  }
  self.nodes[id] = node
  id
}

///|
fn DomNativeSurface::insert_before(
  self : DomNativeSurface,
  parent_id : Int32,
  child_id : Int32,
  anchor : Int32?,
) -> Unit {
  let parent_host = match self.nodes.get(parent_id) {
    Some(p) => p.child_host_el()
    None => return
  }
  let child_el = match self.nodes.get(child_id) {
    Some(c) => c.outer_el()
    None => return
  }
  match anchor {
    Some(aid) =>
      match self.nodes.get(aid) {
        Some(a) =>
          ignore(
            parent_host.insert_before(
              child_el.as_node(),
              a.outer_el().as_node(),
            ),
          ) catch {
            _ =>
              ignore(parent_host.append_child(child_el.as_node())) catch {
                _ => ()
              }
          }
        None =>
          ignore(parent_host.append_child(child_el.as_node())) catch {
            _ => ()
          }
      }
    None =>
      ignore(parent_host.append_child(child_el.as_node())) catch {
        _ => ()
      }
  }
}

///|
fn DomNativeSurface::detach_node(
  self : DomNativeSurface,
  child_id : Int32,
) -> Unit {
  match self.nodes.get(child_id) {
    Some(node) => node.outer_el().remove() catch { _ => () }
    None => ()
  }
}

///|
fn DomNativeSurface::destroy_node(self : DomNativeSurface, id : Int32) -> Unit {
  if id == 0 {
    return
  }
  self.detach_node(id)
  let node = match self.nodes.get(id) {
    Some(n) => n
    None => return
  }
  node.disposed = true
  node.listener = None
  for sub in node.subs {
    sub.cancel()
  }
  node.subs.clear()
  for sub in node.tracked_subs {
    sub.cancel()
  }
  node.tracked_subs.clear()
  for sub in node.item_subs {
    sub.cancel()
  }
  node.item_subs.clear()
  clear_dismiss_subs(node)
  if !node.testid.is_empty() {
    match self.testids.get(node.testid) {
      Some(existing) if existing == id => self.testids.remove(node.testid)
      _ => ()
    }
  }
  self.nodes.remove(id)
}

///|
fn DomNativeSurface::rebuild_segmented(
  self : DomNativeSurface,
  node : DomNode,
  wrap : @Dom.Element,
  buttons : Array[(String, @Dom.Element)],
  items : Array[(String, String)],
) -> Unit {
  for sub in node.item_subs {
    sub.cancel()
  }
  node.item_subs.clear()
  buttons.clear()
  wrap.set_text_content("")
  for pair in items {
    let item_id = pair.0
    let item_label = pair.1
    let btn = create_el_or_abort(self.doc, "button")
    btn.set_class_name("uin-segmented-item")
    set_attr_safe(btn, "type", "button")
    set_attr_safe(btn, "role", "radio")
    set_attr_safe(
      btn,
      "aria-checked",
      if item_id == node.selected {
        "true"
      } else {
        "false"
      },
    )
    btn.set_text_content(item_label)
    node.item_subs.push(
      btn.on("click", fn(_ev) { node.emit(ChangeStr(item_id)) }),
    )
    ignore(wrap.append_child(btn.as_node())) catch {
      _ => ()
    }
    buttons.push((item_id, btn))
  }
}

///|
fn DomNativeSurface::rebuild_menu_items(
  self : DomNativeSurface,
  node : DomNode,
  trigger : @Dom.Element,
  popup : @Dom.Element,
  items : Array[(String, String)],
) -> Unit {
  for sub in node.item_subs {
    sub.cancel()
  }
  node.item_subs.clear()
  popup.set_text_content("")
  for pair in items {
    let item_id = pair.0
    let item_label = pair.1
    let btn = create_el_or_abort(self.doc, "button")
    btn.set_class_name("uin-menu-item")
    set_attr_safe(btn, "type", "button")
    set_attr_safe(btn, "role", "menuitem")
    btn.set_text_content(item_label)
    node.item_subs.push(
      btn.on("click", fn(_ev) {
        node.menu_open = false
        set_attr_safe(popup, "hidden", "")
        set_attr_safe(trigger, "aria-expanded", "false")
        clear_dismiss_subs(node)
        node.emit(ChangeStr(item_id))
      }),
    )
    ignore(popup.append_child(btn.as_node())) catch {
      _ => ()
    }
  }
}

///|
fn DomNativeSurface::set_prop(
  self : DomNativeSurface,
  id : Int32,
  prop : @UiNativeReconciler.NativeProp,
) -> Unit {
  let node = match self.nodes.get(id) {
    Some(n) => n
    None => return
  }
  let outer = node.outer_el()
  match prop {
    Padding(insets) => {
      let target = match node.widget {
        DPopover(_, _, panel) => panel
        _ => outer
      }
      set_style(
        target,
        "padding",
        "\{insets.top}px \{insets.right}px \{insets.bottom}px \{insets.left}px",
      )
    }
    Spacing(sp) => set_style(node.child_host_el(), "gap", px(sp))
    Grow(g) =>
      if g {
        set_style(outer, "flex", "1 1 0%")
      } else {
        set_style(outer, "flex", "0 0 auto")
      }
    FlexGrow(v) => set_style(outer, "flexGrow", v.to_string())
    FlexShrink(v) => set_style(outer, "flexShrink", v.to_string())
    FillCross(fc) =>
      set_style(outer, "alignItems", if fc { "stretch" } else { "flex-start" })
    Align(a) =>
      match node.widget {
        DText(el) => {
          let ta = match a {
            Start | Stretch => "left"
            Center => "center"
            End => "right"
          }
          set_style(el, "textAlign", ta)
        }
        _ => {
          let css_align = match a {
            Start => "flex-start"
            Center => "center"
            End => "flex-end"
            Stretch => "stretch"
          }
          set_style(outer, "alignItems", css_align)
        }
      }
    Justify(j) =>
      set_style(node.child_host_el(), "justifyContent", dom_justify_css(j))
    Wrap(w) => set_style(node.child_host_el(), "flexWrap", dom_wrap_css(w))
    Width(w) => {
      let target = match node.widget {
        DPopover(_, _, panel) => panel
        _ => outer
      }
      set_style(target, "width", if w > 0.0 { px(w) } else { "" })
    }
    Height(h) => {
      let target = match node.widget {
        DPopover(_, _, panel) => panel
        _ => outer
      }
      set_style(target, "height", if h > 0.0 { px(h) } else { "" })
    }
    MinWidth(mw) =>
      set_style(outer, "minWidth", if mw > 0.0 { px(mw) } else { "" })
    MaxWidth(mw) => {
      let target = match node.widget {
        DPopover(_, _, panel) => panel
        _ => outer
      }
      set_style(target, "maxWidth", if mw > 0.0 { px(mw) } else { "" })
    }
    MinHeight(mh) =>
      set_style(outer, "minHeight", if mh > 0.0 { px(mh) } else { "" })
    MaxHeight(mh) => {
      let target = match node.widget {
        DPopover(_, _, panel) => panel
        _ => outer
      }
      set_style(target, "maxHeight", if mh > 0.0 { px(mh) } else { "" })
    }
    GridColumns(tracks) =>
      set_style(
        node.child_host_el(),
        "gridTemplateColumns",
        dom_grid_tracks_css(tracks),
      )
    GridRows(tracks) =>
      set_style(
        node.child_host_el(),
        "gridTemplateRows",
        dom_grid_tracks_css(tracks),
      )
    RowGap(g) =>
      set_style(
        node.child_host_el(),
        "rowGap",
        if g > 0.0 {
          px(g)
        } else {
          ""
        },
      )
    ColumnGap(g) =>
      set_style(
        node.child_host_el(),
        "columnGap",
        if g > 0.0 {
          px(g)
        } else {
          ""
        },
      )
    TitlebarSafeArea(_) => ()
    Vertical(v) =>
      match node.widget {
        DDivider(el) => {
          set_attr_safe(
            el,
            "aria-orientation",
            if v {
              "vertical"
            } else {
              "horizontal"
            },
          )
          if v {
            add_class(el, "uin-divider-vertical")
          } else {
            remove_class(el, "uin-divider-vertical")
          }
        }
        _ => ()
      }
    Horizontal(h) =>
      if node.kind == Scroll {
        if h {
          add_class(outer, "uin-scroll-horizontal")
        } else {
          remove_class(outer, "uin-scroll-horizontal")
        }
      }
    Surface(tok) => {
      let target = match node.widget {
        DPopover(_, _, panel) => panel
        _ => outer
      }
      node.surface_class = replace_dom_class(
        target,
        node.surface_class,
        dom_surface_class(tok),
      )
    }
    CornerRadius(r) => {
      let target = match node.widget {
        DPopover(_, _, panel) => panel
        _ => outer
      }
      set_style(target, "borderRadius", if r > 0.0 { px(r) } else { "" })
    }
    Border(flag) =>
      if flag {
        add_class(outer, "uin-border")
      } else {
        remove_class(outer, "uin-border")
      }
    Variant(v) => {
      let target = match node.widget {
        DPopover(_, btn, _) | DMenuButton(_, btn, _) => btn
        _ => outer
      }
      node.variant_class = replace_dom_class(
        target,
        node.variant_class,
        dom_variant_class(v),
      )
    }
    TextRole(r) =>
      node.role_class = replace_dom_class(
        outer,
        node.role_class,
        Some(dom_role_class(r)),
      )
    FontSize(sz) =>
      set_style(outer, "fontSize", if sz > 0.0 { px(sz) } else { "" })
    FontWeight(w) => set_style(outer, "fontWeight", dom_font_weight_css(w))
    Color(c) =>
      node.color_class = replace_dom_class(
        outer,
        node.color_class,
        Some(dom_color_class(c)),
      )
    Selectable(sel) =>
      set_style(outer, "userSelect", if sel { "text" } else { "none" })
    Text(t) =>
      match node.widget {
        DText(el) => el.set_text_content(t)
        _ => ()
      }
    Title(t) => {
      node.title = t
      match node.widget {
        DButton(btn) | DPopover(_, btn, _) | DMenuButton(_, btn, _) =>
          render_button_label(self.doc, btn, node.title, node.symbol)
        DCheckbox(_, _, span) | DSwitch(_, _, span) => span.set_text_content(t)
        _ => ()
      }
    }
    Value(v) =>
      match node.widget {
        DInput(inp) => {
          let prev = node.syncing
          node.syncing = true
          let cur_any = inp.as_any().get_prop("value")
          let cur = if @JsRuntime.is_nullish(cur_any) {
            ""
          } else {
            cur_any.to_string()
          }
          if cur != v {
            inp.as_any().set_prop("value", @JsRuntime.any(v))
          }
          node.syncing = prev
        }
        _ => ()
      }
    NumValue(v) => {
      node.num_val = v
      match node.widget {
        DSlider(inp) => {
          let prev = node.syncing
          node.syncing = true
          inp.as_any().set_prop("value", @JsRuntime.any(v.to_string()))
          set_attr_safe(inp, "aria-valuenow", v.to_string())
          node.syncing = prev
        }
        DProgress(el) => sync_dom_progress(node, el)
        _ => ()
      }
    }
    Checked(b) => {
      let prev = node.syncing
      node.syncing = true
      match node.widget {
        DCheckbox(_, inp, _) | DSwitch(_, inp, _) => {
          inp.as_any().set_prop("checked", @JsRuntime.any(b))
          set_attr_safe(inp, "aria-checked", if b { "true" } else { "false" })
        }
        DRowButton(btn) => {
          set_attr_safe(btn, "aria-selected", if b { "true" } else { "false" })
          if b {
            add_class(btn, "uin-row-button-selected")
          } else {
            remove_class(btn, "uin-row-button-selected")
          }
        }
        _ => ()
      }
      node.syncing = prev
    }
    Selected(sel) => {
      node.selected = sel
      match node.widget {
        DSegmented(_, buttons) =>
          for pair in buttons {
            set_attr_safe(
              pair.1,
              "aria-checked",
              if pair.0 == sel {
                "true"
              } else {
                "false"
              },
            )
          }
        _ => ()
      }
    }
    Min(v) => {
      node.min_val = v
      match node.widget {
        DSlider(inp) => {
          set_attr_safe(inp, "min", v.to_string())
          set_attr_safe(inp, "aria-valuemin", v.to_string())
        }
        DProgress(el) => sync_dom_progress(node, el)
        _ => ()
      }
    }
    Max(v) => {
      node.max_val = v
      match node.widget {
        DSlider(inp) => {
          set_attr_safe(inp, "max", v.to_string())
          set_attr_safe(inp, "aria-valuemax", v.to_string())
        }
        DProgress(el) => sync_dom_progress(node, el)
        _ => ()
      }
    }
    Step(v) =>
      match node.widget {
        DSlider(inp) =>
          set_attr_safe(
            inp,
            "step",
            if v > 0.0 {
              v.to_string()
            } else {
              "any"
            },
          )
        _ => ()
      }
    Indeterminate(ind) => {
      node.indeterminate = ind
      match node.widget {
        DProgress(el) => sync_dom_progress(node, el)
        _ => ()
      }
    }
    Placeholder(ph) =>
      match node.widget {
        DInput(inp) =>
          if ph.is_empty() {
            remove_attr_safe(inp, "placeholder")
          } else {
            set_attr_safe(inp, "placeholder", ph)
          }
        _ => ()
      }
    Symbol(sym) => {
      node.symbol = sym
      match node.widget {
        DIcon(el) => {
          set_attr_safe(el, "data-symbol", sym)
          set_attr_safe(el, "aria-label", sym)
          el.set_text_content(sf_symbol_to_glyph(sym))
        }
        DButton(btn) | DPopover(_, btn, _) | DMenuButton(_, btn, _) =>
          render_button_label(self.doc, btn, node.title, node.symbol)
        _ => ()
      }
    }
    Items(items) =>
      match node.widget {
        DSegmented(wrap, buttons) =>
          self.rebuild_segmented(node, wrap, buttons, items)
        DMenuButton(_, trigger, popup) =>
          self.rebuild_menu_items(node, trigger, popup, items)
        _ => ()
      }
    Open(is_open) =>
      match node.widget {
        DPopover(wrap, btn, panel) =>
          if is_open {
            remove_attr_safe(panel, "hidden")
            set_attr_safe(btn, "aria-expanded", "true")
            install_outside_dismiss(self.doc, node, wrap, fn() {
              node.emit(Dismiss)
            })
          } else {
            set_attr_safe(panel, "hidden", "")
            set_attr_safe(btn, "aria-expanded", "false")
            clear_dismiss_subs(node)
          }
        _ => ()
      }
    AnchorWidth(w) =>
      match node.widget {
        DPopover(_, btn, _) =>
          set_style(btn, "width", if w > 0.0 { px(w) } else { "" })
        _ => ()
      }
    Disabled(d) => {
      let target = node.focus_el()
      target.as_any().set_prop("disabled", @JsRuntime.any(d))
      if d {
        set_attr_safe(target, "disabled", "")
        set_attr_safe(outer, "aria-disabled", "true")
      } else {
        remove_attr_safe(target, "disabled")
        remove_attr_safe(outer, "aria-disabled")
      }
    }
    TestId(tid) => {
      if !node.testid.is_empty() {
        match self.testids.get(node.testid) {
          Some(existing) if existing == id => self.testids.remove(node.testid)
          _ => ()
        }
      }
      node.testid = tid
      if !tid.is_empty() {
        self.testids[tid] = id
        set_attr_safe(outer, "data-testid", tid)
      } else {
        remove_attr_safe(outer, "data-testid")
      }
    }
    Tooltip(tip) =>
      if tip.is_empty() {
        remove_attr_safe(outer, "title")
      } else {
        set_attr_safe(outer, "title", tip)
      }
    Opacity(op) => set_style(outer, "opacity", op.to_string())
    TranslateX(tx) => set_style(outer, "transform", "translateX(\{tx}px)")
    TranslateY(ty) => set_style(outer, "transform", "translateY(\{ty}px)")
    ScaleX(sx) => set_style(outer, "transform", "scaleX(\{sx})")
    ScaleY(sy) => set_style(outer, "transform", "scaleY(\{sy})")
    ImageSource(src) =>
      match src {
        FilePath(p) => set_attr_safe(outer, "src", p)
        Symbol(s) => set_attr_safe(outer, "alt", s)
        RawBytes(_) => ()
      }
    ImageFit(fit) => {
      let css = match fit {
        Contain => "contain"
        Cover => "cover"
        Fill => "fill"
        Center => "none"
      }
      set_style(outer, "object-fit", css)
    }
    Sticky(b) =>
      if b {
        set_style(outer, "position", "sticky")
        set_style(outer, "top", "0px")
        set_style(outer, "z-index", "2")
      } else {
        set_style(outer, "position", "")
        set_style(outer, "top", "")
        set_style(outer, "z-index", "")
      }
    ScrollOffsetX(x) => outer.as_any().set_prop("scrollLeft", @JsRuntime.any(x))
    ScrollOffsetY(y) => outer.as_any().set_prop("scrollTop", @JsRuntime.any(y))
    HoverEnabled(en) => {
      node.hover_enabled = en
      self.sync_tracked_listeners(node)
    }
    PanEnabled(_)
    | PanThreshold(_)
    | PanAxis(_)
    | PanCapture(_)
    | PanCancelable(_)
    | PressedSurface(_)
    | HoverSurface(_)
    | PressedOpacity(_)
    | ClassName(_)
    | Chrome(_)
    | CustomProp(_, _) => ()
  }
}

///|
fn dom_rgba_css(c : @TailwindTokens.RgbaColor) -> String {
  if c.a() == 0 {
    return "transparent"
  }
  let alpha = c.a().to_double() / 255.0
  "rgba(\{c.r()}, \{c.g()}, \{c.b()}, \{alpha})"
}

///|
fn dom_border_side_css(
  width : Double,
  style_name : String,
  color_u32 : UInt32,
) -> String {
  if width > 0.0 {
    let bc = @TailwindTokens.RgbaColor::from_u32(color_u32)
    "\{width}px \{style_name} \{dom_rgba_css(bc)}"
  } else {
    "none"
  }
}

///|
fn DomNativeSurface::apply_visuals(
  self : DomNativeSurface,
  id : Int32,
  visuals : @FabricStyle.NodeVisuals,
  _patch : @FabricStyle.VisualPatch,
) -> Unit {
  guard self.nodes.get(id) is Some(node) else { return }
  let outer = node.outer_el()
  set_style(outer, "opacity", visuals.view.opacity.to_string())
  node.hidden = visuals.view.hidden
  if visuals.view.hidden {
    set_style(outer, "display", "none")
  } else {
    set_style(outer, "display", node.layout_display)
  }
  let tr = visuals.view.transform
  if tr.is_identity() {
    set_style(outer, "transform", "")
  } else {
    set_style(
      outer,
      "transform",
      "translate(\{tr.tx}px, \{tr.ty}px) scale(\{tr.sx}, \{tr.sy}) rotate(\{tr.rotate_deg}deg)",
    )
  }
  set_style(
    outer,
    "pointerEvents",
    if visuals.view.pointer_events_none { "none" } else { "" },
  )
  set_style(
    outer,
    "cursor",
    match visuals.view.cursor {
      Some(c) => c.name()
      None => ""
    },
  )
  match visuals.chrome_mode {
    Styled => {
      set_style(outer, "appearance", "none")
      set_style(outer, "accentColor", "")
      set_style(
        outer,
        "backgroundColor",
        dom_rgba_css(visuals.view.background),
      )
      set_style(
        outer,
        "backgroundImage",
        match visuals.view.gradient {
          Some(g) => g.to_css()
          None => ""
        },
      )
      match visuals.view.corner_radii {
        Some(cr) =>
          set_style(
            outer,
            "borderRadius",
            "\{cr.tl}px \{cr.tr}px \{cr.br}px \{cr.bl}px",
          )
        None => set_style(outer, "borderRadius", "")
      }
      match visuals.view.border_sides {
        Some(bs) if bs.is_visible() => {
          let st = bs.style.name()
          set_style(
            outer,
            "borderTop",
            dom_border_side_css(bs.top_width, st, bs.top_color),
          )
          set_style(
            outer,
            "borderRight",
            dom_border_side_css(bs.right_width, st, bs.right_color),
          )
          set_style(
            outer,
            "borderBottom",
            dom_border_side_css(bs.bottom_width, st, bs.bottom_color),
          )
          set_style(
            outer,
            "borderLeft",
            dom_border_side_css(bs.left_width, st, bs.left_color),
          )
        }
        Some(_) => {
          set_style(outer, "borderTop", "none")
          set_style(outer, "borderRight", "none")
          set_style(outer, "borderBottom", "none")
          set_style(outer, "borderLeft", "none")
        }
        None => {
          set_style(outer, "borderTop", "")
          set_style(outer, "borderRight", "")
          set_style(outer, "borderBottom", "")
          set_style(outer, "borderLeft", "")
        }
      }
      set_style(
        outer,
        "boxShadow",
        if visuals.view.shadows.length() > 0 {
          @TailwindTokens.box_shadows_to_css(visuals.view.shadows[:])
        } else {
          ""
        },
      )
      match visuals.view.outline {
        Some(o) if o.is_visible() => {
          let oc = @TailwindTokens.RgbaColor::from_u32(o.color)
          set_style(outer, "outline", "\{o.width}px \{o.style.name()} \{dom_rgba_css(oc)}")
          set_style(outer, "outlineOffset", "\{o.offset}px")
        }
        _ => {
          set_style(outer, "outline", "")
          set_style(outer, "outlineOffset", "")
        }
      }
      if node.kind != Scroll {
        set_style(outer, "overflow", if visuals.view.clips { "hidden" } else { "" })
      }
      set_style(
        outer,
        "color",
        if visuals.text.color_explicit || visuals.text.color.a() > 0 {
          dom_rgba_css(visuals.text.color)
        } else {
          ""
        },
      )
      set_style(
        outer,
        "fontSize",
        if visuals.text.font_size > 0.0 {
          "\{visuals.text.font_size}px"
        } else {
          ""
        },
      )
      set_style(
        outer,
        "fontWeight",
        if visuals.text.font_weight > 0 {
          visuals.text.font_weight.to_string()
        } else {
          ""
        },
      )
      set_style(
        outer,
        "fontStyle",
        if visuals.text.italic { "italic" } else { "" },
      )
      set_style(
        outer,
        "fontFamily",
        match visuals.text.font_family {
          Some(f) if !f.is_empty() => f
          _ => ""
        },
      )
      set_style(
        outer,
        "lineHeight",
        if visuals.text.line_height > 0.0 {
          "\{visuals.text.line_height}px"
        } else {
          ""
        },
      )
      set_style(
        outer,
        "letterSpacing",
        if visuals.text.letter_spacing != 0.0 {
          "\{visuals.text.letter_spacing}px"
        } else {
          ""
        },
      )
      set_style(
        outer,
        "textAlign",
        match visuals.text.text_align {
          1 => "center"
          2 => "right"
          3 => "justify"
          _ => ""
        },
      )
      set_style(
        outer,
        "textDecoration",
        match visuals.text.text_decoration {
          1 => "underline"
          2 => "line-through"
          3 => "underline line-through"
          _ => ""
        },
      )
    }
    System(_) => {
      set_style(outer, "appearance", "auto")
      set_style(outer, "backgroundColor", "")
      set_style(outer, "backgroundImage", "")
      set_style(outer, "borderTop", "")
      set_style(outer, "borderRight", "")
      set_style(outer, "borderBottom", "")
      set_style(outer, "borderLeft", "")
      set_style(outer, "borderRadius", "")
      set_style(outer, "boxShadow", "")
      set_style(outer, "outline", "")
      set_style(outer, "outlineOffset", "")
      match visuals.system {
        Some(sys) => {
          match sys.tint_color {
            Some(tc) => set_style(outer, "accentColor", dom_rgba_css(tc))
            None => set_style(outer, "accentColor", "")
          }
          match sys.text_color {
            Some(tc) => set_style(outer, "color", dom_rgba_css(tc))
            None => set_style(outer, "color", "")
          }
          set_style(
            outer,
            "fontSize",
            if sys.font_size > 0.0 { "\{sys.font_size}px" } else { "" },
          )
          set_style(
            outer,
            "fontWeight",
            if sys.font_weight > 0 { sys.font_weight.to_string() } else { "" },
          )
        }
        None => {
          set_style(outer, "accentColor", "")
          set_style(outer, "color", "")
          set_style(outer, "fontSize", "")
          set_style(outer, "fontWeight", "")
        }
      }
    }
  }
}

///|
fn DomNativeSurface::set_listener(
  self : DomNativeSurface,
  id : Int32,
  listener : ((@UiNativeReconciler.NativeEvent) -> Unit)?,
) -> Unit {
  match self.nodes.get(id) {
    Some(node) => node.listener = listener
    None => ()
  }
}

///|
fn DomNativeSurface::run_host_effect(
  self : DomNativeSurface,
  kind : String,
  target : Int32?,
  arg : String,
) -> String {
  match kind {
    "copy_clipboard" => {
      let nav = @JsRuntime.global_this().get_prop("navigator")
      if !@JsRuntime.is_nullish(nav) {
        let clip = nav.get_prop("clipboard")
        if !@JsRuntime.is_nullish(clip) {
          let wt = clip.get_prop("writeText")
          if !@JsRuntime.is_nullish(wt) {
            ignore(clip.call("writeText", [@JsRuntime.any(arg)]))
          }
        }
      }
      "ok"
    }
    "native_focus" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) => {
              let el_any = node.focus_el().as_any()
              if !@JsRuntime.is_nullish(el_any.get_prop("focus")) {
                ignore(el_any.call("focus", []))
                "true"
              } else {
                "false"
              }
            }
            None => "false"
          }
        None => "false"
      }
    "native_blur" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) => {
              let el_any = node.focus_el().as_any()
              if !@JsRuntime.is_nullish(el_any.get_prop("blur")) {
                ignore(el_any.call("blur", []))
                "true"
              } else {
                "false"
              }
            }
            None => "false"
          }
        None => "false"
      }
    _ => ""
  }
}

fn dom_taffy_dim_css(d : @Taffy.Dimension) -> String {
  match d {
    Length(v) => "\{v}px"
    Percent(p) => "\{p * 100.0}%"
    Auto => ""
    _ => ""
  }
}

///|
fn dom_taffy_align_items_css(a : @Taffy.AlignItems) -> String {
  match a {
    FlexStart | Start => "flex-start"
    Center => "center"
    FlexEnd | End => "flex-end"
    Stretch => "stretch"
    Baseline => "baseline"
    _ => ""
  }
}

///|
fn dom_taffy_justify_css(j : @Taffy.AlignContent) -> String {
  match j {
    FlexStart | Start => "flex-start"
    Center => "center"
    FlexEnd | End => "flex-end"
    SpaceBetween => "space-between"
    SpaceAround => "space-around"
    SpaceEvenly => "space-evenly"
    Stretch => "stretch"
    _ => ""
  }
}

///|
fn DomNativeSurface::apply_layout(
  self : DomNativeSurface,
  id : Int32,
  layout_opt : @Taffy.LayoutStyle?,
) -> Unit {
  guard self.nodes.get(id) is Some(node) else { return }
  let outer = node.outer_el()
  match layout_opt {
    None => {
      node.layout_display = ""
      if !node.hidden {
        set_style(outer, "display", "")
      }
      set_style(outer, "flexDirection", "")
      set_style(outer, "flexWrap", "")
      set_style(outer, "flexGrow", "")
      set_style(outer, "flexShrink", "")
      set_style(outer, "flexBasis", "")
      set_style(outer, "alignItems", "")
      set_style(outer, "alignSelf", "")
      set_style(outer, "justifyContent", "")
      set_style(outer, "rowGap", "")
      set_style(outer, "columnGap", "")
      set_style(outer, "paddingTop", "")
      set_style(outer, "paddingRight", "")
      set_style(outer, "paddingBottom", "")
      set_style(outer, "paddingLeft", "")
      set_style(outer, "marginTop", "")
      set_style(outer, "marginRight", "")
      set_style(outer, "marginBottom", "")
      set_style(outer, "marginLeft", "")
      set_style(outer, "width", "")
      set_style(outer, "height", "")
      set_style(outer, "minWidth", "")
      set_style(outer, "maxWidth", "")
      set_style(outer, "minHeight", "")
      set_style(outer, "maxHeight", "")
      set_style(outer, "position", "")
      set_style(outer, "top", "")
      set_style(outer, "right", "")
      set_style(outer, "bottom", "")
      set_style(outer, "left", "")
    }
    Some(st) => {
      let disp = match st.display {
        DisplayNone => "none"
        Flex => "flex"
        Grid => "grid"
        Block | FlowRoot => "block"
        _ => ""
      }
      node.layout_display = disp
      if !node.hidden {
        set_style(outer, "display", disp)
      }
      set_style(
        outer,
        "flexDirection",
        match st.flex_direction {
          Row => "row"
          RowReverse => "row-reverse"
          Column => "column"
          ColumnReverse => "column-reverse"
        },
      )
      set_style(
        outer,
        "flexWrap",
        match st.flex_wrap {
          NoWrap => "nowrap"
          Wrap => "wrap"
          WrapReverse => "wrap-reverse"
          _ => "wrap"
        },
      )
      set_style(
        outer,
        "flexGrow",
        if st.flex_grow > 0.0 { st.flex_grow.to_string() } else { "" },
      )
      set_style(
        outer,
        "flexShrink",
        if st.flex_shrink != 1.0 { st.flex_shrink.to_string() } else { "" },
      )
      set_style(outer, "flexBasis", dom_taffy_dim_css(st.flex_basis))
      set_style(outer, "alignItems", dom_taffy_align_items_css(st.align_items))
      set_style(
        outer,
        "alignSelf",
        match st.align_self {
          Some(a) => dom_taffy_align_items_css(a)
          None => ""
        },
      )
      set_style(outer, "justifyContent", dom_taffy_justify_css(st.justify_content))
      let rg = if st.row_gap > 0.0 { st.row_gap } else { st.gap }
      let cg = if st.column_gap > 0.0 { st.column_gap } else { st.gap }
      set_style(outer, "rowGap", if rg > 0.0 { "\{rg}px" } else { "" })
      set_style(outer, "columnGap", if cg > 0.0 { "\{cg}px" } else { "" })
      set_style(outer, "paddingTop", if st.padding.top > 0.0 { "\{st.padding.top}px" } else { "" })
      set_style(outer, "paddingRight", if st.padding.right > 0.0 { "\{st.padding.right}px" } else { "" })
      set_style(outer, "paddingBottom", if st.padding.bottom > 0.0 { "\{st.padding.bottom}px" } else { "" })
      set_style(outer, "paddingLeft", if st.padding.left > 0.0 { "\{st.padding.left}px" } else { "" })
      set_style(outer, "marginTop", if st.margin.top != 0.0 { "\{st.margin.top}px" } else { "" })
      set_style(outer, "marginRight", if st.margin.right != 0.0 { "\{st.margin.right}px" } else { "" })
      set_style(outer, "marginBottom", if st.margin.bottom != 0.0 { "\{st.margin.bottom}px" } else { "" })
      set_style(outer, "marginLeft", if st.margin.left != 0.0 { "\{st.margin.left}px" } else { "" })
      set_style(outer, "width", dom_taffy_dim_css(st.width))
      set_style(outer, "height", dom_taffy_dim_css(st.height))
      set_style(outer, "minWidth", dom_taffy_dim_css(st.min_width))
      set_style(outer, "maxWidth", dom_taffy_dim_css(st.max_width))
      set_style(outer, "minHeight", dom_taffy_dim_css(st.min_height))
      set_style(outer, "maxHeight", dom_taffy_dim_css(st.max_height))
      set_style(
        outer,
        "position",
        match st.position {
          Absolute => "absolute"
          Fixed => "fixed"
          Sticky => "sticky"
          Relative | Static => ""
        },
      )
      set_style(outer, "top", dom_taffy_dim_css(st.inset.top))
      set_style(outer, "right", dom_taffy_dim_css(st.inset.right))
      set_style(outer, "bottom", dom_taffy_dim_css(st.inset.bottom))
      set_style(outer, "left", dom_taffy_dim_css(st.inset.left))
    }
  }
}

///|
fn DomNativeSurface::sync_tracked_listeners(
  self : DomNativeSurface,
  node : DomNode,
) -> Unit {
  ignore(self)
  for sub in node.tracked_subs {
    sub.cancel()
  }
  node.tracked_subs.clear()
  if node.disposed {
    return
  }
  let el = node.outer_el()
  let want_hover = node.hover_enabled ||
    (node.tracked_states & @UiNativeReconciler.TRACKED_STATE_HOVERED) != 0U
  let want_press = (
    node.tracked_states & @UiNativeReconciler.TRACKED_STATE_PRESSED
  ) != 0U
  let want_focus = (
    node.tracked_states & @UiNativeReconciler.TRACKED_STATE_FOCUSED
  ) != 0U
  if want_hover {
    node.tracked_subs.push(
      el.on("pointerenter", fn(_ev) { node.emit(Hover(true)) }),
    )
    node.tracked_subs.push(
      el.on("pointerleave", fn(_ev) { node.emit(Hover(false)) }),
    )
  }
  if want_press {
    node.tracked_subs.push(
      el.on("pointerdown", fn(_ev) { node.emit(PressIn) }),
    )
    node.tracked_subs.push(
      el.on("pointerup", fn(_ev) { node.emit(PressOut) }),
    )
    node.tracked_subs.push(
      el.on("pointercancel", fn(_ev) { node.emit(PressOut) }),
    )
  }
  if want_focus {
    match node.widget {
      DInput(_) => () // DInput already binds focus/blur in create_node
      _ => {
        node.tracked_subs.push(
          el.on("focusin", fn(_ev) { node.emit(Focus(true)) }),
        )
        node.tracked_subs.push(
          el.on("focusout", fn(_ev) { node.emit(Focus(false)) }),
        )
      }
    }
  }
}

///|
fn DomNativeSurface::set_tracked_states(
  self : DomNativeSurface,
  id : Int32,
  mask : UInt32,
) -> Unit {
  guard self.nodes.get(id) is Some(node) else { return }
  if node.tracked_states == mask {
    return
  }
  node.tracked_states = mask
  self.sync_tracked_listeners(node)
}

///|
fn DomNativeSurface::viewport_size(
  self : DomNativeSurface,
) -> (Double, Double, Double) {
  let c_any = self.container.as_any()
  let cw_any = c_any.get_prop("clientWidth")
  let ch_any = c_any.get_prop("clientHeight")
  let w : Double = if @JsRuntime.is_nullish(cw_any) {
    1280.0
  } else {
    let v : Double = @JsRuntime.from_any(cw_any)
    if v > 0.0 { v } else { 1280.0 }
  }
  let h : Double = if @JsRuntime.is_nullish(ch_any) {
    820.0
  } else {
    let v : Double = @JsRuntime.from_any(ch_any)
    if v > 0.0 { v } else { 820.0 }
  }
  (w, h, 1.0)
}

///|
fn DomNativeSurface::schedule_frame(
  self : DomNativeSurface,
  frame_cb : () -> Unit,
) -> Unit {
  if self.closed {
    return
  }
  ignore(
    @JsRuntime.request_animation_frame(fn(_ts) {
      if !self.closed {
        frame_cb()
      }
    }),
  ) catch {
    _ =>
      @JsRuntime.queue_microtask(
        @JsRuntime.from_fn0(fn() { if !self.closed { frame_cb() } }),
      )
  }
}

///|
/// Build a `@UiNativeReconciler.HostOps[Int32]` table backed by this browser DOM surface.
pub fn DomNativeSurface::host_ops(
  self : DomNativeSurface,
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
    set_window_title=fn(title) { self.doc.set_title(title) },
    schedule_flush=fn(flush_cb) {
      @JsRuntime.queue_microtask(
        @JsRuntime.from_fn0(fn() { if !self.closed { flush_cb() } }),
      )
    },
    schedule_frame=fn(frame_cb) { self.schedule_frame(frame_cb) },
    viewport_size=fn() { self.viewport_size() },
    apply_visuals=fn(id, vis, patch) { self.apply_visuals(id, vis, patch) },
    apply_layout=fn(id, layout) { self.apply_layout(id, layout) },
    set_tracked_states=fn(id, mask) { self.set_tracked_states(id, mask) },
    engine_layout=false,
  )
}

///|
/// Mount a requirement-free `@Ui.UiComp` into a browser DOM container.
pub fn[Props, Model, Msg] mount(
  doc : @Dom.Document,
  container : @Dom.Element,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  initial_url~ : String = "/",
  hydrated_state? : Json,
) -> (
  DomNativeSurface,
  @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
) {
  let surface = DomNativeSurface::new(doc, container)
  let mounted = @UiNativeReconciler.mount_root(
    surface.host_ops(),
    comp,
    props,
    initial_url~,
    hydrated_state?,
  )
  (surface, mounted)
}

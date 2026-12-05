///|
priv enum GtkWidgetKind {
  WFixed(@Gtk.Fixed)
  WScroll(@Gtk.ScrolledWindow, @Gtk.Fixed)
  WSeparator(@Gtk.Separator)
  WPopover(@Gtk.Button, @Gtk.Popover, @Gtk.Fixed)
  WLabel(@Gtk.Label)
  WImage(@Gtk.Image)
  WPicture(@Gtk.Picture)
  WButton(@Gtk.Button)
  WRowButton(@Gtk.Button, @Gtk.Fixed)
  WCheckbox(@Gtk.CheckButton)
  WSwitch(@Gtk.Box, @Gtk.Switch, @Gtk.Label)
  WSegmented(@Gtk.Box, Array[(String, @Gtk.ToggleButton)])
  WMenuButton(@Gtk.MenuButton, @Gtk.Popover, @Gtk.Box)
  WSearchField(@Gtk.SearchEntry)
  WTextField(@Gtk.Entry)
  WSlider(@Gtk.Scale)
  WProgress(@Gtk.ProgressBar)
  WRefresh(@Gtk.Spinner)
}

///|
priv struct GtkNode {
  widget : GtkWidgetKind
  mut parent_id : Int32?
  children : Array[Int32]
  mut listener : ((@UiNativeReconciler.NativeEvent) -> Unit)?
  subs : Array[@LinuxRuntime.Subscription]
  item_subs : Array[@LinuxRuntime.Subscription]
  mut syncing : Bool
  mut disposed : Bool
  // Layout frame tracking for @Gtk.Fixed
  mut frame_x : Double
  mut frame_y : Double
  mut frame_w : Double
  mut frame_h : Double
  mut translate_x : Double
  mut translate_y : Double
  mut scale_x : Double
  mut scale_y : Double
  mut leaf_pad_w : Double
  mut leaf_pad_h : Double
  // Cached composite prop state
  mut title : String
  mut symbol : String
  mut selected : String
  mut min_val : Double
  mut max_val : Double
  mut step_val : Double
  mut num_val : Double
  mut indeterminate : Bool
  mut pulse_active : Ref[Bool]?
  mut surface_class : String?
  mut radius_class : String?
  mut role_class : String?
  mut weight_class : String?
  mut color_class : String?
  mut visual_css_class : String?
  mut node_css_provider : @Gtk.CssProvider?
  mut last_visual_css : String
  mut hover_enabled : Bool
  mut tracked_states : UInt32
  mut motion_ctrl : @Gtk.EventControllerMotion?
  motion_subs : Array[@LinuxRuntime.Subscription]
  mut focus_ctrl : @Gtk.EventControllerFocus?
  focus_subs : Array[@LinuxRuntime.Subscription]
  variant_classes : Array[String]
  mut testid : String
}

///|
/// Native Linux GTK4 host surface for `opraying/ui-native`.
///
/// Maps all 22 `@UiNative.NativeKind` widgets and all `NativeProp`s onto real
/// GTK4 widgets positioned by `UiNativeReconciler`'s `@Taffy.LayoutTree`
/// engine (`engine_layout = true`) inside `@Gtk.Fixed` containers, batches
/// dirty flushes onto the `@GLib.MainContext` idle loop, and exposes
/// `HostOps[Int32]` for `UiNativeReconciler`.
pub struct GtkSurface {
  priv root_box : @Gtk.Box
  priv root_fixed : @Gtk.Fixed
  priv window : @Gtk.Window?
  priv mut next_id : Int32
  priv nodes : Map[Int32, GtkNode]
  priv testids : Map[String, Int32]
  priv custom_views : Map[String, @UiNativeReconciler.CustomViewSpec[Int32]]
  priv mut share_handler : ((String) -> Bool)?
  priv resize_subs : Array[@LinuxRuntime.Subscription]
  priv mut closed : Bool
}

///|
/// Register a custom native view implementation (`define_view`) for `NativeKind::Custom(name)`.
pub fn GtkSurface::define_view(
  self : GtkSurface,
  name : String,
  spec : @UiNativeReconciler.CustomViewSpec[Int32],
) -> Unit {
  self.custom_views[name] = spec
}

///|
/// Register an optional share callback for `share` host effects on Linux.
pub fn GtkSurface::set_share_handler(
  self : GtkSurface,
  handler : ((String) -> Bool)?,
) -> Unit {
  self.share_handler = handler
}

///|
fn GtkNode::outer_widget(self : GtkNode) -> @Gtk.Widget {
  match self.widget {
    WFixed(f) => f.as_gtk_widget()
    WScroll(sw, _) => sw.as_gtk_widget()
    WSeparator(sep) => sep.as_gtk_widget()
    WPopover(btn, _, _) => btn.as_gtk_widget()
    WLabel(lbl) => lbl.as_gtk_widget()
    WImage(img) => img.as_gtk_widget()
    WPicture(pic) => pic.as_gtk_widget()
    WButton(btn) => btn.as_gtk_widget()
    WRowButton(btn, _) => btn.as_gtk_widget()
    WCheckbox(cb) => cb.as_gtk_widget()
    WSwitch(b, _, _) => b.as_gtk_widget()
    WSegmented(b, _) => b.as_gtk_widget()
    WMenuButton(mb, _, _) => mb.as_gtk_widget()
    WSearchField(se) => se.as_gtk_widget()
    WTextField(e) => e.as_gtk_widget()
    WSlider(s) => s.as_gtk_widget()
    WProgress(p) => p.as_gtk_widget()
    WRefresh(sp) => sp.as_gtk_widget()
  }
}

///|
fn GtkNode::focus_widget(self : GtkNode) -> @Gtk.Widget {
  match self.widget {
    WSwitch(_, sw, _) => sw.as_gtk_widget()
    _ => self.outer_widget()
  }
}

///|
fn GtkNode::emit(self : GtkNode, ev : @UiNativeReconciler.NativeEvent) -> Unit {
  if self.disposed || self.syncing {
    return
  }
  match self.listener {
    Some(cb) => cb(ev)
    None => ()
  }
}

///|
fn new_gtk_node(widget : GtkWidgetKind) -> GtkNode {
  {
    widget,
    parent_id: None,
    children: [],
    listener: None,
    subs: [],
    item_subs: [],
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
    leaf_pad_w: 0.0,
    leaf_pad_h: 0.0,
    title: "",
    symbol: "",
    selected: "",
    min_val: 0.0,
    max_val: 1.0,
    step_val: 0.01,
    num_val: 0.0,
    indeterminate: false,
    pulse_active: None,
    surface_class: None,
    radius_class: None,
    role_class: None,
    weight_class: None,
    color_class: None,
    visual_css_class: None,
    node_css_provider: None,
    last_visual_css: "",
    hover_enabled: false,
    tracked_states: 0U,
    motion_ctrl: None,
    motion_subs: [],
    focus_ctrl: None,
    focus_subs: [],
    variant_classes: [],
    testid: "",
  }
}

///|
fn normalize_gdk_key_name(keyval : UInt32) -> String {
  match @Gdk.keyval_name(keyval) {
    Some("Return") | Some("KP_Enter") | Some("ISO_Enter") => "Enter"
    Some("Escape") => "Escape"
    Some("Tab") | Some("ISO_Left_Tab") => "Tab"
    Some("BackSpace") => "Backspace"
    Some("Delete") | Some("KP_Delete") => "Delete"
    Some("Up") | Some("KP_Up") => "ArrowUp"
    Some("Down") | Some("KP_Down") => "ArrowDown"
    Some("Left") | Some("KP_Left") => "ArrowLeft"
    Some("Right") | Some("KP_Right") => "ArrowRight"
    Some("Home") | Some("KP_Home") => "Home"
    Some("End") | Some("KP_End") => "End"
    Some("Page_Up") => "PageUp"
    Some("Page_Down") => "PageDown"
    Some("space") => " "
    Some(name) => name
    None => ""
  }
}

///|
fn replace_css_class(
  widget : @Gtk.Widget,
  prev : String?,
  next : String?,
) -> String? {
  match prev {
    Some(old_cls) if next != Some(old_cls) => widget.remove_css_class(old_cls)
    _ => ()
  }
  match next {
    Some(new_cls) if prev != Some(new_cls) => widget.add_css_class(new_cls)
    _ => ()
  }
  next
}

///|
fn surface_css_class(tok : @UiNative.SurfaceToken) -> String? {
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
fn radius_css_class(r : Double) -> String? {
  if r <= 0.0 {
    None
  } else if r >= 99.0 {
    Some("uin-radius-pill")
  } else if r >= 12.0 {
    Some("uin-radius-lg")
  } else if r >= 8.0 {
    Some("uin-radius-md")
  } else {
    Some("uin-radius-sm")
  }
}

///|
fn text_role_css_class(role : @UiNative.TextRole) -> String {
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
fn font_weight_css_class(weight : @UiNative.FontWeight) -> String {
  match weight {
    Regular => "uin-weight-regular"
    Medium => "uin-weight-medium"
    Semibold => "uin-weight-semibold"
    Bold => "uin-weight-bold"
  }
}

///|
fn color_token_css_class(color : @UiNative.ColorToken) -> String {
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
fn sync_button_chrome(
  btn : @Gtk.Button,
  title : String,
  symbol : String,
) -> Unit {
  let icon_name = sf_symbol_to_icon_name(symbol)
  if !icon_name.is_empty() && !title.is_empty() {
    let row = @Gtk.Box::new(@Gtk.Orientation::Horizontal, 6)
    row.set_halign(@Gtk.Align::Center)
    let img = @Gtk.Image::new_from_icon_name(icon_name)
    let lbl = @Gtk.Label::new(title)
    row.append(img)
    row.append(lbl)
    btn.set_child(Some(row))
  } else if !icon_name.is_empty() {
    btn.set_child(None)
    btn.set_icon_name(icon_name)
  } else {
    btn.set_child(None)
    btn.set_label(title)
  }
}

///|
fn sync_menu_button_chrome(
  mb : @Gtk.MenuButton,
  title : String,
  symbol : String,
) -> Unit {
  let icon_name = sf_symbol_to_icon_name(symbol)
  if !icon_name.is_empty() && !title.is_empty() {
    let row = @Gtk.Box::new(@Gtk.Orientation::Horizontal, 6)
    let img = @Gtk.Image::new_from_icon_name(icon_name)
    let lbl = @Gtk.Label::new(title)
    row.append(img)
    row.append(lbl)
    mb.set_child(Some(row))
  } else if !icon_name.is_empty() {
    mb.set_child(None)
    mb.set_icon_name(icon_name)
  } else {
    mb.set_child(None)
    mb.set_label(title)
  }
}

///|
fn apply_button_variant(
  node : GtkNode,
  widget : @Gtk.Widget,
  variant : String,
) -> Unit {
  for cls in node.variant_classes {
    widget.remove_css_class(cls)
  }
  node.variant_classes.clear()
  match variant {
    "accent" | "primary" | "suggested" => {
      widget.add_css_class("suggested-action")
      node.variant_classes.push("suggested-action")
    }
    "danger" | "destructive" => {
      widget.add_css_class("destructive-action")
      node.variant_classes.push("destructive-action")
    }
    "plain" | "ghost" | "flat" | "borderless" => {
      widget.add_css_class("flat")
      node.variant_classes.push("flat")
    }
    "pill" => {
      widget.add_css_class("pill")
      node.variant_classes.push("pill")
    }
    _ => ()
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
fn sync_progress_fraction(node : GtkNode, pb : @Gtk.ProgressBar) -> Unit {
  if node.indeterminate {
    return
  }
  let span = node.max_val - node.min_val
  let frac = if span <= 0.0 {
    0.0
  } else {
    clamp_double((node.num_val - node.min_val) / span, 0.0, 1.0)
  }
  pb.set_fraction(frac)
}

///|
fn stop_progress_pulse(node : GtkNode) -> Unit {
  match node.pulse_active {
    Some(flag) => {
      flag.val = false
      node.pulse_active = None
    }
    None => ()
  }
}

///|
fn start_progress_pulse(node : GtkNode, pb : @Gtk.ProgressBar) -> Unit {
  stop_progress_pulse(node)
  let flag : Ref[Bool] = Ref(true)
  node.pulse_active = Some(flag)
  pb.pulse()
  ignore(
    @GLib.timeout_add_full(@GLib.PRIORITY_DEFAULT_IDLE, 120U, fn() {
      if !flag.val || node.disposed {
        return false
      }
      pb.pulse()
      true
    }),
  )
}

///|
fn sync_scale_range(node : GtkNode, scale : @Gtk.Scale) -> Unit {
  let prev = node.syncing
  node.syncing = true
  let hi = if node.max_val > node.min_val {
    node.max_val
  } else {
    node.min_val + 1.0
  }
  scale.set_range(node.min_val, hi)
  let step = if node.step_val > 0.0 {
    node.step_val
  } else {
    (hi - node.min_val) / 100.0
  }
  scale.set_increments(step, step * 10.0)
  scale.set_value(clamp_double(node.num_val, node.min_val, hi))
  node.syncing = prev
}

///|
fn clear_box_children(b : @Gtk.Box) -> Unit {
  while true {
    match b.first_child() {
      Some(child) => b.remove(child)
      None => break
    }
  }
}

///|
fn attach_key_controller(node : GtkNode, widget : @Gtk.Widget) -> Unit {
  let key_ctrl = @Gtk.EventControllerKey::new()
  let sub = key_ctrl
    .connect_key_pressed(fn(_ctrl, keyval, _keycode, _state) {
      let name = normalize_gdk_key_name(keyval)
      if !name.is_empty() {
        node.emit(KeyDown(name))
      }
      false
    })
    .to_subscription(key_ctrl)
  node.subs.push(sub)
  widget.add_controller(key_ctrl)
}

///|
/// Create a new `GtkSurface` bound to an existing root `@Gtk.Box`.
///
/// Installs the semantic `UiNative` GTK4 CSS stylesheet on `root_box.display()`.
/// Pass `window~` if you want `set_window_title` to target a specific
/// `@Gtk.Window` before the box is realized.
pub fn GtkSurface::new(
  root_box : @Gtk.Box,
  window? : @Gtk.Window,
) -> GtkSurface {
  let provider = @Gtk.CssProvider::new()
  provider.load_from_string(GTK_THEME_CSS)
  @Gtk.StyleContext::add_provider_for_display(
    root_box.display(),
    provider,
    @Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION.reinterpret_as_uint(),
  )
  let root_fixed = @Gtk.Fixed::new()
  root_fixed.set_hexpand(true)
  root_fixed.set_vexpand(true)
  root_box.append(root_fixed)
  let root_node = new_gtk_node(WFixed(root_fixed))
  let nodes : Map[Int32, GtkNode] = Map([])
  nodes[0] = root_node
  {
    root_box,
    root_fixed,
    window,
    next_id: 1,
    nodes,
    testids: Map([]),
    custom_views: Map([]),
    share_handler: None,
    resize_subs: [],
    closed: false,
  }
}

///|
/// Return the root node handle (`0`).
pub fn GtkSurface::root_id(self : GtkSurface) -> Int32 {
  ignore(self)
  0
}

///|
/// Look up the underlying `@Gtk.Widget` for a live node handle.
pub fn GtkSurface::widget_of(self : GtkSurface, id : Int32) -> @Gtk.Widget? {
  self.nodes.get(id).map(fn(n) { n.outer_widget() })
}

///|
/// Look up a live node handle by its `testid` prop.
pub fn GtkSurface::node_by_testid(self : GtkSurface, testid : String) -> Int32? {
  self.testids.get(testid)
}

///|
/// Disconnect all GTK4 signal handlers and timers owned by this surface.
pub fn GtkSurface::close(self : GtkSurface) -> Unit {
  if self.closed {
    return
  }
  self.closed = true
  for sub in self.resize_subs {
    sub.cancel()
  }
  self.resize_subs.clear()
  for _, node in self.nodes {
    node.disposed = true
    node.listener = None
    stop_progress_pulse(node)
    for sub in node.subs {
      sub.cancel()
    }
    node.subs.clear()
    for sub in node.item_subs {
      sub.cancel()
    }
    node.item_subs.clear()
    cleanup_gtk_node_tracked_and_css(node)
    match node.widget {
      WPopover(_, pop, _) => pop.unparent()
      _ => ()
    }
  }
  self.nodes.clear()
  self.testids.clear()
}

///|
fn GtkSurface::create_node(
  self : GtkSurface,
  kind : @UiNative.NativeKind,
) -> Int32 {
  let id = self.next_id
  self.next_id += 1
  let widget : GtkWidgetKind = match kind {
    Root | VStack | HStack | ZStack | Grid | Spacer | Custom(_) =>
      WFixed(@Gtk.Fixed::new())
    Scroll => {
      let sw = @Gtk.ScrolledWindow::new()
      sw.set_policy(@Gtk.PolicyType::Never, @Gtk.PolicyType::Automatic)
      let inner = @Gtk.Fixed::new()
      sw.set_child(Some(inner))
      WScroll(sw, inner)
    }
    Divider => WSeparator(@Gtk.Separator::new(@Gtk.Orientation::Horizontal))
    Popover => {
      let btn = @Gtk.Button::new()
      let pop = @Gtk.Popover::new()
      let inner = @Gtk.Fixed::new()
      pop.set_autohide(true)
      pop.set_child(Some(inner))
      pop.set_parent(btn)
      WPopover(btn, pop, inner)
    }
    Label => {
      let lbl = @Gtk.Label::new("")
      lbl.set_xalign(0.0F)
      lbl.set_wrap(false)
      WLabel(lbl)
    }
    Paragraph => {
      let lbl = @Gtk.Label::new("")
      lbl.set_xalign(0.0F)
      lbl.set_wrap(true)
      lbl.set_wrap_mode(@Pango.WrapMode::WordChar)
      WLabel(lbl)
    }
    Icon => WImage(@Gtk.Image::new())
    Image => {
      let pic = @Gtk.Picture::new()
      pic.set_can_shrink(true)
      pic.set_content_fit(@Gtk.ContentFit::Contain)
      WPicture(pic)
    }
    RefreshControl => {
      let sp = @Gtk.Spinner::new()
      sp.set_visible(false)
      WRefresh(sp)
    }
    Button => WButton(@Gtk.Button::new())
    RowButton => {
      let btn = @Gtk.Button::new()
      btn.set_has_frame(false)
      btn.add_css_class("uin-row-button")
      let inner = @Gtk.Fixed::new()
      btn.set_child(Some(inner))
      WRowButton(btn, inner)
    }
    Checkbox => WCheckbox(@Gtk.CheckButton::new())
    Switch => {
      let box_ = @Gtk.Box::new(@Gtk.Orientation::Horizontal, 8)
      let lbl = @Gtk.Label::new("")
      lbl.set_xalign(0.0F)
      lbl.set_visible(false)
      let sw = @Gtk.Switch::new()
      sw.set_valign(@Gtk.Align::Center)
      box_.append(lbl)
      box_.append(sw)
      WSwitch(box_, sw, lbl)
    }
    Segmented => {
      let box_ = @Gtk.Box::new(@Gtk.Orientation::Horizontal, 0)
      box_.add_css_class("linked")
      WSegmented(box_, [])
    }
    MenuButton => {
      let mb = @Gtk.MenuButton::new()
      let pop = @Gtk.Popover::new()
      let inner = @Gtk.Box::new(@Gtk.Orientation::Vertical, 2)
      pop.set_child(Some(inner))
      mb.set_popover(Some(pop))
      WMenuButton(mb, pop, inner)
    }
    SearchField => WSearchField(@Gtk.SearchEntry::new())
    TextField => WTextField(@Gtk.Entry::new())
    Slider => {
      let scale = @Gtk.Scale::new_with_range(
        @Gtk.Orientation::Horizontal,
        0.0,
        1.0,
        0.01,
      )
      scale.set_draw_value(false)
      WSlider(scale)
    }
    Progress => WProgress(@Gtk.ProgressBar::new())
  }
  let node = new_gtk_node(widget)
  // Wire native GTK4 signals once; callbacks inspect `node.listener` and `node.syncing`.
  match widget {
    WScroll(sw, _) => {
      let hadj = sw.hadjustment()
      let vadj = sw.vadjustment()
      let sub_h = hadj
        .connect_value_changed(fn(_a) {
          node.emit(Scroll(hadj.value(), vadj.value()))
        })
        .to_subscription(hadj)
      let sub_v = vadj
        .connect_value_changed(fn(_a) {
          node.emit(Scroll(hadj.value(), vadj.value()))
        })
        .to_subscription(vadj)
      node.subs.push(sub_h)
      node.subs.push(sub_v)
    }
    WButton(btn) | WRowButton(btn, _) => {
      let sub = btn
        .connect_clicked(fn(_b) { node.emit(Press) })
        .to_subscription(btn)
      node.subs.push(sub)
    }
    WPopover(btn, pop, _) => {
      let sub_click = btn
        .connect_clicked(fn(_b) { node.emit(Press) })
        .to_subscription(btn)
      let sub_closed = pop
        .connect_closed(fn(_p) { node.emit(Dismiss) })
        .to_subscription(pop)
      node.subs.push(sub_click)
      node.subs.push(sub_closed)
    }
    WCheckbox(cb) => {
      let sub = cb
        .connect_toggled(fn(c) { node.emit(ChangeBool(c.active())) })
        .to_subscription(cb)
      node.subs.push(sub)
    }
    WSwitch(_, sw, _) => {
      let sub = sw
        .connect_state_set(fn(_s, state) {
          node.emit(ChangeBool(state))
          false
        })
        .to_subscription(sw)
      node.subs.push(sub)
    }
    WSearchField(se) => {
      let sub_ch = se
        .connect_changed(fn(e) { node.emit(Edit(e.text())) })
        .to_subscription(se)
      let sub_act = se
        .connect_activate(fn(_e) { node.emit(KeyDown("Enter")) })
        .to_subscription(se)
      node.subs.push(sub_ch)
      node.subs.push(sub_act)
      attach_key_controller(node, se.as_gtk_widget())
      ensure_gtk_focus_controller(node, se.as_gtk_widget())
    }
    WTextField(e) => {
      let sub_ch = e
        .connect_changed(fn(en) { node.emit(Edit(en.text())) })
        .to_subscription(e)
      let sub_act = e
        .connect_activate(fn(_en) { node.emit(KeyDown("Enter")) })
        .to_subscription(e)
      node.subs.push(sub_ch)
      node.subs.push(sub_act)
      attach_key_controller(node, e.as_gtk_widget())
      ensure_gtk_focus_controller(node, e.as_gtk_widget())
    }
    WSlider(scale) => {
      let sub = scale
        .connect_value_changed(fn(s) { node.emit(ChangeNum(s.value())) })
        .to_subscription(scale)
      node.subs.push(sub)
    }
    _ => ()
  }
  self.nodes[id] = node
  id
}

///|
fn GtkSurface::container_fixed_of(node : GtkNode) -> @Gtk.Fixed? {
  match node.widget {
    WFixed(f) | WScroll(_, f) | WPopover(_, _, f) | WRowButton(_, f) => Some(f)
    _ => None
  }
}

///|
fn GtkSurface::detach_node(self : GtkSurface, child_id : Int32) -> Unit {
  let child = match self.nodes.get(child_id) {
    Some(n) => n
    None => return
  }
  let parent_id = match child.parent_id {
    Some(pid) => pid
    None => return
  }
  child.parent_id = None
  let parent = match self.nodes.get(parent_id) {
    Some(p) => p
    None => return
  }
  let mut idx = -1
  for i in 0..<parent.children.length() {
    if parent.children[i] == child_id {
      idx = i
      break
    }
  }
  if idx >= 0 {
    ignore(parent.children.remove(idx))
  }
  match GtkSurface::container_fixed_of(parent) {
    Some(fixed) => {
      let w = child.outer_widget()
      match w.parent() {
        Some(_) => fixed.remove(w)
        None => ()
      }
    }
    None => ()
  }
}

///|
fn GtkSurface::insert_before(
  self : GtkSurface,
  parent_id : Int32,
  child_id : Int32,
  anchor : Int32?,
) -> Unit {
  let parent = match self.nodes.get(parent_id) {
    Some(p) => p
    None => return
  }
  let child = match self.nodes.get(child_id) {
    Some(c) => c
    None => return
  }
  let same_parent = child.parent_id == Some(parent_id)
  if !same_parent && child.parent_id is Some(_) {
    self.detach_node(child_id)
  }
  if same_parent {
    // Remove from old logical position in parent.children.
    for i in 0..<parent.children.length() {
      if parent.children[i] == child_id {
        ignore(parent.children.remove(i))
        break
      }
    }
  }
  let mut insert_idx = parent.children.length()
  match anchor {
    Some(aid) =>
      for i in 0..<parent.children.length() {
        if parent.children[i] == aid {
          insert_idx = i
          break
        }
      }
    None => ()
  }
  parent.children.insert(insert_idx, child_id)
  child.parent_id = Some(parent_id)
  match GtkSurface::container_fixed_of(parent) {
    Some(fixed) => {
      let child_w = child.outer_widget()
      if !same_parent {
        fixed.put(child_w, child.frame_x, child.frame_y)
      }
      if insert_idx > 0 {
        match self.nodes.get(parent.children[insert_idx - 1]) {
          Some(prev_n) =>
            child_w.insert_after(fixed, previous_sibling=prev_n.outer_widget())
          None => ()
        }
      } else if insert_idx + 1 < parent.children.length() {
        match self.nodes.get(parent.children[insert_idx + 1]) {
          Some(next_n) =>
            child_w.insert_before(fixed, next_sibling=next_n.outer_widget())
          None => ()
        }
      }
    }
    None => ()
  }
}

///|
fn GtkSurface::destroy_node(self : GtkSurface, id : Int32) -> Unit {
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
  stop_progress_pulse(node)
  for sub in node.subs {
    sub.cancel()
  }
  node.subs.clear()
  for sub in node.item_subs {
    sub.cancel()
  }
  node.item_subs.clear()
  cleanup_gtk_node_tracked_and_css(node)
  if !node.testid.is_empty() {
    match self.testids.get(node.testid) {
      Some(existing) if existing == id => self.testids.remove(node.testid)
      _ => ()
    }
  }
  match node.widget {
    WPopover(_, pop, _) => pop.unparent()
    _ => ()
  }
  self.nodes.remove(id)
}

///|
fn GtkSurface::rebuild_segmented_items(
  node : GtkNode,
  box_ : @Gtk.Box,
  buttons : Array[(String, @Gtk.ToggleButton)],
  items : Array[(String, String)],
) -> Unit {
  for sub in node.item_subs {
    sub.cancel()
  }
  node.item_subs.clear()
  buttons.clear()
  clear_box_children(box_)
  let prev = node.syncing
  node.syncing = true
  let mut first_btn : @Gtk.ToggleButton? = None
  for pair in items {
    let item_id = pair.0
    let item_label = pair.1
    let tb = @Gtk.ToggleButton::new_with_label(item_label)
    match first_btn {
      Some(fb) => tb.set_group(Some(fb))
      None => first_btn = Some(tb)
    }
    if item_id == node.selected {
      tb.set_active(true)
    }
    let sub = tb
      .connect_toggled(fn(btn) {
        if btn.active() {
          node.emit(ChangeStr(item_id))
        }
      })
      .to_subscription(tb)
    node.item_subs.push(sub)
    box_.append(tb)
    buttons.push((item_id, tb))
  }
  node.syncing = prev
}

///|
fn GtkSurface::rebuild_menu_items(
  node : GtkNode,
  pop : @Gtk.Popover,
  menu_box : @Gtk.Box,
  items : Array[(String, String)],
) -> Unit {
  for sub in node.item_subs {
    sub.cancel()
  }
  node.item_subs.clear()
  clear_box_children(menu_box)
  for pair in items {
    let item_id = pair.0
    let item_label = pair.1
    let btn = @Gtk.Button::new_with_label(item_label)
    btn.add_css_class("flat")
    btn.set_halign(@Gtk.Align::Fill)
    let sub = btn
      .connect_clicked(fn(_b) {
        pop.popdown()
        node.emit(ChangeStr(item_id))
      })
      .to_subscription(btn)
    node.item_subs.push(sub)
    menu_box.append(btn)
  }
}

///|
fn GtkSurface::set_prop(
  self : GtkSurface,
  id : Int32,
  prop : @UiNativeReconciler.NativeProp,
) -> Unit {
  let node = match self.nodes.get(id) {
    Some(n) => n
    None => return
  }
  let outer = node.outer_widget()
  match prop {
    Padding(insets) =>
      match node.widget {
        WLabel(_) => {
          node.leaf_pad_w = insets.left + insets.right
          node.leaf_pad_h = insets.top + insets.bottom
        }
        _ => ()
      }
    Spacing(_)
    | Grow(_)
    | FlexGrow(_)
    | FlexShrink(_)
    | FillCross(_)
    | Justify(_)
    | Wrap(_)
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
    | AnchorWidth(_) => ()
    Align(a) =>
      match node.widget {
        WLabel(lbl) => {
          let (xalign, just) = match a {
            Start | Stretch => (0.0F, @Gtk.Justification::Left)
            Center => (0.5F, @Gtk.Justification::Center)
            End => (1.0F, @Gtk.Justification::Right)
          }
          lbl.set_xalign(xalign)
          lbl.set_justify(just)
        }
        _ => ()
      }
    Vertical(v) =>
      match node.widget {
        WSeparator(sep) =>
          sep.set_orientation(
            if v {
              @Gtk.Orientation::Vertical
            } else {
              @Gtk.Orientation::Horizontal
            },
          )
        _ => ()
      }
    Horizontal(h) =>
      match node.widget {
        WScroll(sw, _) =>
          if h {
            sw.set_policy(@Gtk.PolicyType::Automatic, @Gtk.PolicyType::Never)
          } else {
            sw.set_policy(@Gtk.PolicyType::Never, @Gtk.PolicyType::Automatic)
          }
        _ => ()
      }
    Surface(tok) => {
      let target = match node.widget {
        WPopover(_, pop, _) => pop.as_gtk_widget()
        _ => outer
      }
      node.surface_class = replace_css_class(
        target,
        node.surface_class,
        surface_css_class(tok),
      )
    }
    CornerRadius(r) => {
      let target = match node.widget {
        WPopover(_, pop, _) => pop.as_gtk_widget()
        _ => outer
      }
      node.radius_class = replace_css_class(
        target,
        node.radius_class,
        radius_css_class(r),
      )
      match node.widget {
        WFixed(_) | WRowButton(_, _) =>
          target.set_overflow(
            if r > 0.0 {
              @Gtk.Overflow::Hidden
            } else {
              @Gtk.Overflow::Visible
            },
          )
        _ => ()
      }
    }
    Border(flag) =>
      if flag {
        outer.add_css_class("uin-border")
      } else {
        outer.remove_css_class("uin-border")
      }
    Variant(v) => apply_button_variant(node, outer, v)
    TextRole(r) =>
      node.role_class = replace_css_class(
        outer,
        node.role_class,
        Some(text_role_css_class(r)),
      )
    FontSize(sz) =>
      match node.widget {
        WImage(img) =>
          if sz > 0.0 {
            img.set_pixel_size(sz.to_int())
          } else {
            img.set_pixel_size(-1)
          }
        _ => ()
      }
    FontWeight(w) =>
      node.weight_class = replace_css_class(
        outer,
        node.weight_class,
        Some(font_weight_css_class(w)),
      )
    Color(c) =>
      node.color_class = replace_css_class(
        outer,
        node.color_class,
        Some(color_token_css_class(c)),
      )
    Selectable(sel) =>
      match node.widget {
        WLabel(lbl) => lbl.set_selectable(sel)
        _ => ()
      }
    Text(t) =>
      match node.widget {
        WLabel(lbl) => lbl.set_text(t)
        _ => ()
      }
    Title(t) => {
      node.title = t
      match node.widget {
        WButton(btn) | WPopover(btn, _, _) =>
          sync_button_chrome(btn, node.title, node.symbol)
        WMenuButton(mb, _, _) =>
          sync_menu_button_chrome(mb, node.title, node.symbol)
        WCheckbox(cb) => cb.set_label(Some(t))
        WSwitch(_, _, lbl) => {
          lbl.set_text(t)
          lbl.set_visible(!t.is_empty())
        }
        _ => ()
      }
    }
    Value(v) => {
      let prev = node.syncing
      node.syncing = true
      match node.widget {
        WSearchField(se) => if se.text() != v { se.set_text(v) }
        WTextField(e) => if e.text() != v { e.set_text(v) }
        _ => ()
      }
      node.syncing = prev
    }
    NumValue(v) => {
      node.num_val = v
      match node.widget {
        WSlider(scale) => {
          let prev = node.syncing
          node.syncing = true
          scale.set_value(clamp_double(v, node.min_val, node.max_val))
          node.syncing = prev
        }
        WProgress(pb) => sync_progress_fraction(node, pb)
        _ => ()
      }
    }
    Checked(b) => {
      let prev = node.syncing
      node.syncing = true
      match node.widget {
        WCheckbox(cb) => if cb.active() != b { cb.set_active(b) }
        WSwitch(_, sw, _) => {
          if sw.active() != b {
            sw.set_active(b)
          }
          if sw.state() != b {
            sw.set_state(b)
          }
        }
        WRowButton(btn, _) =>
          if b {
            btn.add_css_class("uin-row-button-selected")
          } else {
            btn.remove_css_class("uin-row-button-selected")
          }
        WRefresh(sp) => {
          sp.set_visible(b)
          sp.set_spinning(b)
        }
        _ => ()
      }
      node.syncing = prev
    }
    Selected(sel) => {
      node.selected = sel
      match node.widget {
        WSegmented(_, buttons) => {
          let prev = node.syncing
          node.syncing = true
          for pair in buttons {
            let should_active = pair.0 == sel
            if pair.1.active() != should_active {
              pair.1.set_active(should_active)
            }
          }
          node.syncing = prev
        }
        _ => ()
      }
    }
    Min(v) => {
      node.min_val = v
      match node.widget {
        WSlider(scale) => sync_scale_range(node, scale)
        WProgress(pb) => sync_progress_fraction(node, pb)
        _ => ()
      }
    }
    Max(v) => {
      node.max_val = v
      match node.widget {
        WSlider(scale) => sync_scale_range(node, scale)
        WProgress(pb) => sync_progress_fraction(node, pb)
        _ => ()
      }
    }
    Step(v) => {
      node.step_val = v
      match node.widget {
        WSlider(scale) => sync_scale_range(node, scale)
        _ => ()
      }
    }
    Indeterminate(ind) => {
      node.indeterminate = ind
      match node.widget {
        WProgress(pb) =>
          if ind {
            start_progress_pulse(node, pb)
          } else {
            stop_progress_pulse(node)
            sync_progress_fraction(node, pb)
          }
        _ => ()
      }
    }
    Placeholder(ph) => {
      let opt = if ph.is_empty() { None } else { Some(ph) }
      match node.widget {
        WSearchField(se) => se.set_placeholder_text(opt)
        WTextField(e) => e.set_placeholder_text(opt)
        _ => ()
      }
    }
    Symbol(sym) => {
      node.symbol = sym
      match node.widget {
        WImage(img) => img.set_from_icon_name(sf_symbol_to_icon_name(sym))
        WButton(btn) | WPopover(btn, _, _) =>
          sync_button_chrome(btn, node.title, node.symbol)
        WMenuButton(mb, _, _) =>
          sync_menu_button_chrome(mb, node.title, node.symbol)
        _ => ()
      }
    }
    Items(items) =>
      match node.widget {
        WSegmented(box_, buttons) =>
          GtkSurface::rebuild_segmented_items(node, box_, buttons, items)
        WMenuButton(_, pop, menu_box) =>
          GtkSurface::rebuild_menu_items(node, pop, menu_box, items)
        _ => ()
      }
    Open(is_open) =>
      match node.widget {
        WPopover(_, pop, _) => {
          let prev = node.syncing
          node.syncing = true
          if is_open {
            pop.popup()
          } else {
            pop.popdown()
          }
          node.syncing = prev
        }
        _ => ()
      }
    Disabled(d) => outer.set_sensitive(!d)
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
        outer.set_name(tid)
      }
    }
    Tooltip(tip) =>
      outer.set_tooltip_text(if tip.is_empty() { None } else { Some(tip) })
    Opacity(op) => outer.set_opacity(clamp_double(op, 0.0, 1.0))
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
    ImageSource(src) =>
      match node.widget {
        WPicture(pic) =>
          match src {
            FilePath(p) =>
              pic.set_filename(if p.is_empty() { None } else { Some(p) })
            RawBytes(bytes) => {
              let tex : @Gdk.Texture? = Some(
                @Gdk.Texture::new_from_bytes(bytes),
              ) catch {
                _ => None
              }
              match tex {
                Some(t) => pic.set_paintable(Some(t))
                None => pic.set_paintable(None)
              }
            }
            Symbol(sym) => {
              // Fall back to icon name lookup when available via theme.
              ignore(sym)
              pic.set_paintable(None)
            }
          }
        _ => ()
      }
    ImageFit(fit) =>
      match node.widget {
        WPicture(pic) => {
          let cf = match fit {
            Contain => @Gtk.ContentFit::Contain
            Cover => @Gtk.ContentFit::Cover
            Fill => @Gtk.ContentFit::Fill
            Center => @Gtk.ContentFit::ScaleDown
          }
          pic.set_content_fit(cf)
        }
        _ => ()
      }
    HoverEnabled(en) => {
      node.hover_enabled = en
      sync_gtk_tracked_controllers(node)
    }
    PanEnabled(_)
    | PanThreshold(_)
    | PanAxis(_)
    | PanCapture(_)
    | PanCancelable(_)
    | PressedSurface(_)
    | HoverSurface(_)
    | PressedOpacity(_)
    | Sticky(_)
    | ScrollOffsetX(_)
    | ScrollOffsetY(_)
    | ClassName(_)
    | Chrome(_)
    | CustomProp(_, _) => ()
  }
}

///|
fn gtk_rgba_css(c : @TailwindTokens.RgbaColor) -> String {
  let a = c.a().to_double() / 255.0
  "rgba(\{c.r()}, \{c.g()}, \{c.b()}, \{a})"
}

///|
fn gtk_border_from_visuals(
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
fn ensure_gtk_focus_controller(node : GtkNode, widget : @Gtk.Widget) -> Unit {
  if node.focus_ctrl is Some(_) {
    return
  }
  let ctrl = @Gtk.EventControllerFocus::new()
  let s_enter = ctrl
    .connect_enter(fn(_c) { node.emit(Focus(true)) })
    .to_subscription(ctrl)
  let s_leave = ctrl
    .connect_leave(fn(_c) { node.emit(Focus(false)) })
    .to_subscription(ctrl)
  node.focus_subs.push(s_enter)
  node.focus_subs.push(s_leave)
  widget.add_controller(ctrl)
  node.focus_ctrl = Some(ctrl)
}

///|
fn sync_gtk_tracked_controllers(node : GtkNode) -> Unit {
  let w = node.outer_widget()
  let want_hover = node.hover_enabled ||
    (node.tracked_states & @UiNativeReconciler.TRACKED_STATE_HOVERED) != 0U
  if want_hover {
    if node.motion_ctrl is None {
      let ctrl = @Gtk.EventControllerMotion::new()
      let s_enter = ctrl
        .connect_enter(fn(_c, _x, _y) { node.emit(Hover(true)) })
        .to_subscription(ctrl)
      let s_leave = ctrl
        .connect_leave(fn(_c) { node.emit(Hover(false)) })
        .to_subscription(ctrl)
      node.motion_subs.push(s_enter)
      node.motion_subs.push(s_leave)
      w.add_controller(ctrl)
      node.motion_ctrl = Some(ctrl)
    }
  } else {
    for sub in node.motion_subs {
      sub.cancel()
    }
    node.motion_subs.clear()
    match node.motion_ctrl {
      Some(ctrl) => {
        w.remove_controller(ctrl)
        node.motion_ctrl = None
      }
      None => ()
    }
  }
  if (node.tracked_states & @UiNativeReconciler.TRACKED_STATE_FOCUSED) != 0U {
    ensure_gtk_focus_controller(node, w)
  }
}

///|
fn cleanup_gtk_node_tracked_and_css(node : GtkNode) -> Unit {
  let w = node.outer_widget()
  for sub in node.motion_subs {
    sub.cancel()
  }
  node.motion_subs.clear()
  match node.motion_ctrl {
    Some(ctrl) => {
      w.remove_controller(ctrl)
      node.motion_ctrl = None
    }
    None => ()
  }
  for sub in node.focus_subs {
    sub.cancel()
  }
  node.focus_subs.clear()
  match node.focus_ctrl {
    Some(ctrl) => {
      w.remove_controller(ctrl)
      node.focus_ctrl = None
    }
    None => ()
  }
  match node.node_css_provider {
    Some(prov) => {
      let target = match node.widget {
        WPopover(_, pop, _) => pop.as_gtk_widget()
        _ => w
      }
      @Gtk.StyleContext::remove_provider_for_display(target.display(), prov)
      node.node_css_provider = None
      node.last_visual_css = ""
    }
    None => ()
  }
}

///|
fn GtkSurface::set_tracked_states(
  self : GtkSurface,
  id : Int32,
  mask : UInt32,
) -> Unit {
  match self.nodes.get(id) {
    Some(node) =>
      if node.tracked_states != mask {
        node.tracked_states = mask
        sync_gtk_tracked_controllers(node)
      }
    None => ()
  }
}

///|
fn GtkSurface::apply_visuals(
  self : GtkSurface,
  id : Int32,
  visuals : @FabricStyle.NodeVisuals,
  _patch : @FabricStyle.VisualPatch,
) -> Unit {
  guard self.nodes.get(id) is Some(node) else { return }
  let w = node.outer_widget()
  w.set_visible(!visuals.view.hidden)
  let op = if visuals.view.opacity < 0.0 {
    0.0
  } else if visuals.view.opacity > 1.0 {
    1.0
  } else {
    visuals.view.opacity
  }
  w.set_opacity(op)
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
  let target = match node.widget {
    WPopover(_, pop, _) => pop.as_gtk_widget()
    _ => w
  }
  let cls = "uin-v-\{id}"
  if node.visual_css_class != Some(cls) {
    target.add_css_class(cls)
    node.visual_css_class = Some(cls)
  }
  let decls = StringBuilder()
  match visuals.chrome_mode {
    Styled => {
      decls.write_string("background-image: none; background-color: ")
      decls.write_string(gtk_rgba_css(visuals.view.background))
      decls.write_string("; ")
      let rad = match visuals.view.corner_radii {
        Some(cr) => {
          decls.write_string(
            "border-radius: \{cr.tl}px \{cr.tr}px \{cr.br}px \{cr.bl}px; ",
          )
          cr.tl.max(cr.tr).max(cr.br).max(cr.bl)
        }
        None => {
          decls.write_string("border-radius: 0px; ")
          0.0
        }
      }
      match node.widget {
        WFixed(_) | WRowButton(_, _) =>
          target.set_overflow(
            if rad > 0.0 || visuals.view.clips {
              @Gtk.Overflow::Hidden
            } else {
              @Gtk.Overflow::Visible
            },
          )
        _ => ()
      }
      match gtk_border_from_visuals(visuals.view.border_sides) {
        Some((bw, bc)) =>
          decls.write_string("border: \{bw}px solid \{gtk_rgba_css(bc)}; ")
        None => decls.write_string("border: none; ")
      }
      if visuals.text.color_explicit || visuals.text.color.a() > 0 {
        decls.write_string("color: \{gtk_rgba_css(visuals.text.color)}; ")
      }
      if visuals.text.font_size > 0.0 {
        decls.write_string("font-size: \{visuals.text.font_size}px; ")
      }
      if visuals.text.font_weight > 0 {
        decls.write_string("font-weight: \{visuals.text.font_weight}; ")
      }
      if visuals.text.italic {
        decls.write_string("font-style: italic; ")
      }
    }
    System(_) =>
      // Preserve native GTK4/libadwaita system chrome without double-boxing.
      match visuals.system {
        Some(sys) => {
          match sys.text_color {
            Some(tc) => decls.write_string("color: \{gtk_rgba_css(tc)}; ")
            None => ()
          }
          match sys.tint_color {
            Some(tc) => decls.write_string("caret-color: \{gtk_rgba_css(tc)}; ")
            None => ()
          }
          if sys.font_size > 0.0 {
            decls.write_string("font-size: \{sys.font_size}px; ")
          }
          if sys.font_weight > 0 {
            decls.write_string("font-weight: \{sys.font_weight}; ")
          }
        }
        None => ()
      }
  }
  let body = decls.to_string()
  let rule = if body.is_empty() { "" } else { ".\{cls} { \{body} }" }
  if node.last_visual_css != rule {
    node.last_visual_css = rule
    if rule.is_empty() {
      match node.node_css_provider {
        Some(prov) => prov.load_from_string("")
        None => ()
      }
    } else {
      let prov = match node.node_css_provider {
        Some(existing) => existing
        None => {
          let fresh = @Gtk.CssProvider::new()
          @Gtk.StyleContext::add_provider_for_display(
            target.display(),
            fresh,
            @Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION.reinterpret_as_uint() + 1U,
          )
          node.node_css_provider = Some(fresh)
          fresh
        }
      }
      prov.load_from_string(rule)
    }
  }
}

///|
fn GtkSurface::set_listener(
  self : GtkSurface,
  id : Int32,
  listener : ((@UiNativeReconciler.NativeEvent) -> Unit)?,
) -> Unit {
  match self.nodes.get(id) {
    Some(node) => node.listener = listener
    None => ()
  }
}

///|
fn GtkSurface::set_window_title(self : GtkSurface, title : String) -> Unit {
  match self.window {
    Some(win) => win.set_title(title)
    None =>
      match self.root_box.root() {
        Some(r) =>
          match (@LinuxRuntime.cast(r) : @Gtk.Window?) {
            Some(win) => win.set_title(title)
            None => ()
          }
        None => ()
      }
  }
}

///|
fn GtkSurface::run_host_effect(
  self : GtkSurface,
  kind : String,
  target : Int32?,
  arg : String,
) -> String {
  match kind {
    "copy_clipboard" => {
      self.root_box.clipboard().set_text(arg)
      "ok"
    }
    "native_focus" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) =>
              if node.focus_widget().grab_focus() {
                "true"
              } else {
                "false"
              }
            None => "false"
          }
        None => "false"
      }
    "native_blur" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) =>
              match node.focus_widget().root() {
                Some(r) => {
                  r.set_focus(None)
                  "true"
                }
                None => "false"
              }
            None => "false"
          }
        None => "false"
      }
    "set_selection" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) => {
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
                      WTextField(ent) => {
                        ent.select_region(start, end)
                        "true"
                      }
                      WSearchField(se) => {
                        se.select_region(start, end)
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
            None => "false"
          }
        None => "false"
      }
    "clear_text" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) =>
              match node.widget {
                WTextField(ent) => {
                  ent.set_text("")
                  "true"
                }
                WSearchField(se) => {
                  se.set_text("")
                  "true"
                }
                _ => "false"
              }
            None => "false"
          }
        None => "false"
      }
    "dismiss_keyboard" =>
      match self.root_box.root() {
        Some(r) => {
          r.set_focus(None)
          "true"
        }
        None => "false"
      }
    "native_share" =>
      match self.share_handler {
        Some(cb) => if cb(arg) { "true" } else { "false" }
        None => {
          self.root_box.clipboard().set_text(arg)
          "true"
        }
      }
    "native_vibrate"
    | "status_bar_style"
    | "accessibility_announce"
    | "back_exit" => "true"
    _ => ""
  }
}

///|
fn GtkSurface::viewport_size(self : GtkSurface) -> (Double, Double, Double) {
  let mut w = self.root_box.width()
  let mut h = self.root_box.height()
  if w <= 0 || h <= 0 {
    let fw = self.root_fixed.width()
    let fh = self.root_fixed.height()
    if fw > 0 {
      w = fw
    }
    if fh > 0 {
      h = fh
    }
  }
  if w <= 0 || h <= 0 {
    match self.window {
      Some(win) => {
        if w <= 0 {
          w = win.width()
        }
        if h <= 0 {
          h = win.height()
        }
        if w <= 0 || h <= 0 {
          let (dw, dh) = win.default_size()
          if w <= 0 && dw > 0 {
            w = dw
          }
          if h <= 0 && dh > 0 {
            h = dh
          }
        }
      }
      None => ()
    }
  }
  let vw = if w > 0 { w.to_double() } else { 800.0 }
  let vh = if h > 0 { h.to_double() } else { 600.0 }
  let sf = self.root_box.scale_factor()
  let scale = if sf > 0 { sf.to_double() } else { 1.0 }
  (vw, vh, scale)
}

///|
fn GtkSurface::measure_leaf(
  self : GtkSurface,
  id : Int32,
  avail_w : Double?,
  _avail_h : Double?,
) -> (Double, Double) {
  let node = match self.nodes.get(id) {
    Some(n) => n
    None => return (0.0, 0.0)
  }
  let outer = node.outer_widget()
  let (prev_w, prev_h) = outer.size_request()
  outer.set_size_request(-1, -1)
  let (min_w, nat_w, _, _) = outer.measure(@Gtk.Orientation::Horizontal, -1)
  let for_w : Int32 = match avail_w {
    Some(aw) => {
      let target = aw.floor().to_int()
      if target > 0 {
        if target < min_w {
          min_w
        } else {
          target
        }
      } else {
        -1
      }
    }
    None => -1
  }
  let (_min_h, nat_h, _, _) = outer.measure(@Gtk.Orientation::Vertical, for_w)
  outer.set_size_request(prev_w, prev_h)
  let raw_w = nat_w.to_double() + node.leaf_pad_w
  let w = match avail_w {
    Some(aw) if aw > 0.0 && raw_w > aw => aw
    _ => raw_w
  }
  let h = nat_h.to_double() + node.leaf_pad_h
  (w.max(0.0), h.max(0.0))
}

///|
fn GtkSurface::apply_node_frame(self : GtkSurface, node : GtkNode) -> Unit {
  let sx = if node.scale_x > 0.0 { node.scale_x } else { 1.0 }
  let sy = if node.scale_y > 0.0 { node.scale_y } else { 1.0 }
  let w = node.frame_w * sx
  let h = node.frame_h * sy
  let x = node.frame_x + node.translate_x + (node.frame_w - w) * 0.5
  let y = node.frame_y + node.translate_y + (node.frame_h - h) * 0.5
  let wi = w.round().to_int().max(0)
  let hi = h.round().to_int().max(0)
  let outer = node.outer_widget()
  outer.set_size_request(wi, hi)
  match node.widget {
    WRowButton(_, inner) => inner.set_size_request(wi, hi)
    _ => ()
  }
  match node.parent_id {
    Some(pid) =>
      match self.nodes.get(pid) {
        Some(parent) =>
          match GtkSurface::container_fixed_of(parent) {
            Some(fixed) =>
              match outer.parent() {
                Some(_) => fixed.move_(outer, x, y)
                None => ()
              }
            None => ()
          }
        None => ()
      }
    None => ()
  }
}

///|
fn GtkSurface::set_frame(
  self : GtkSurface,
  id : Int32,
  x : Double,
  y : Double,
  w : Double,
  h : Double,
) -> Unit {
  let node = match self.nodes.get(id) {
    Some(n) => n
    None => return
  }
  node.frame_x = x
  node.frame_y = y
  node.frame_w = w
  node.frame_h = h
  self.apply_node_frame(node)
}

///|
fn GtkSurface::set_scroll_content_size(
  self : GtkSurface,
  id : Int32,
  w : Double,
  h : Double,
) -> Unit {
  match self.nodes.get(id) {
    Some(node) =>
      match node.widget {
        WScroll(_, inner) =>
          inner.set_size_request(
            w.round().to_int().max(0),
            h.round().to_int().max(0),
          )
        _ => ()
      }
    None => ()
  }
}

///|
fn GtkSurface::set_scroll_offset(
  self : GtkSurface,
  id : Int32,
  x : Double,
  y : Double,
) -> Unit {
  match self.nodes.get(id) {
    Some(node) =>
      match node.widget {
        WScroll(sw, _) => {
          let prev = node.syncing
          node.syncing = true
          sw.hadjustment().set_value(x)
          sw.vadjustment().set_value(y)
          node.syncing = prev
        }
        _ => ()
      }
    None => ()
  }
}

///|
fn GtkSurface::bring_to_front(
  self : GtkSurface,
  parent_id : Int32,
  child_id : Int32,
) -> Unit {
  match (self.nodes.get(parent_id), self.nodes.get(child_id)) {
    (Some(parent), Some(child)) =>
      match GtkSurface::container_fixed_of(parent) {
        Some(fixed) => {
          let outer = child.outer_widget()
          match fixed.last_child() {
            Some(last) =>
              outer.insert_after(fixed.as_gtk_widget(), previous_sibling=last)
            None => ()
          }
        }
        None => ()
      }
    _ => ()
  }
}

///|
fn GtkSurface::set_popover_frame(
  self : GtkSurface,
  id : Int32,
  w : Double,
  h : Double,
) -> Unit {
  match self.nodes.get(id) {
    Some(node) =>
      match node.widget {
        WPopover(_, pop, inner) => {
          let wi = w.round().to_int().max(0)
          let hi = h.round().to_int().max(0)
          inner.set_size_request(wi, hi)
          pop.set_size_request(wi, hi)
        }
        _ => ()
      }
    None => ()
  }
}

///|
fn GtkSurface::attach_resize_relayout(
  self : GtkSurface,
  relayout : () -> Unit,
) -> Unit {
  let pending : Ref[Bool] = Ref(false)
  fn schedule_relayout() -> Unit {
    if self.closed || pending.val {
      return
    }
    pending.val = true
    @GLib.MainContext::default().invoke_full(@GLib.PRIORITY_DEFAULT_IDLE, fn() {
      pending.val = false
      if !self.closed {
        relayout()
      }
      false
    })
  }
  let sub_map = self.root_box
    .connect_map(fn(_w) { schedule_relayout() })
    .to_subscription(self.root_box)
  self.resize_subs.push(sub_map)
  let sub_scale = self.root_box
    .connect_notify(detail="scale-factor", fn(_w, _p) { schedule_relayout() })
    .to_subscription(self.root_box)
  self.resize_subs.push(sub_scale)
  match self.window {
    Some(win) =>
      for
        detail in [
          "default-width", "default-height", "maximized", "fullscreened",
        ] {
        let sub = win
          .connect_notify(detail~, fn(_w, _p) { schedule_relayout() })
          .to_subscription(win)
        self.resize_subs.push(sub)
      }
    None => ()
  }
}

///|
/// Build a `@UiNativeReconciler.HostOps[Int32]` table backed by this GTK4 surface.
pub fn GtkSurface::host_ops(
  self : GtkSurface,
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
    schedule_flush=fn(flush_cb) {
      @GLib.MainContext::default().invoke_full(@GLib.PRIORITY_DEFAULT_IDLE, fn() {
        if !self.closed {
          flush_cb()
        }
        false
      })
    },
    schedule_frame=fn(frame_cb) {
      if !self.closed {
        ignore(
          self.root_box.add_tick_callback(fn(_w, _clock) {
            if !self.closed {
              frame_cb()
            }
            false
          }),
        )
      }
    },
    engine_layout=true,
    viewport_size=fn() { self.viewport_size() },
    titlebar_safe_insets=fn() { @UiNative.Insets::zero() },
    measure_leaf=fn(id, avail_w, avail_h) {
      self.measure_leaf(id, avail_w, avail_h)
    },
    set_frame=fn(id, x, y, w, h) { self.set_frame(id, x, y, w, h) },
    apply_visuals=fn(id, vis, patch) { self.apply_visuals(id, vis, patch) },
    set_tracked_states=fn(id, mask) { self.set_tracked_states(id, mask) },
    set_scroll_content_size=fn(id, w, h) {
      self.set_scroll_content_size(id, w, h)
    },
    set_scroll_offset=fn(id, x, y) { self.set_scroll_offset(id, x, y) },
    bring_to_front=fn(parent_id, child_id) {
      self.bring_to_front(parent_id, child_id)
    },
    set_popover_frame=fn(id, w, h) { self.set_popover_frame(id, w, h) },
    custom_views=self.custom_views,
  )
}

///|
/// Mount a requirement-free `@Ui.UiComp` into a GTK4 `@Gtk.Box` container.
pub fn[Props, Model, Msg] mount_box(
  root_box : @Gtk.Box,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  window? : @Gtk.Window,
  initial_url~ : String = "/",
  hydrated_state? : Json,
) -> (GtkSurface, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  let surface = GtkSurface::new(root_box, window?)
  let mounted = @UiNativeReconciler.mount_root(
    surface.host_ops(),
    comp,
    props,
    initial_url~,
    hydrated_state?,
  )
  surface.attach_resize_relayout(fn() { mounted.relayout() })
  (surface, mounted)
}

///|
/// Mount a requirement-free `@Ui.UiComp` as the child of a `@Gtk.Window`.
pub fn[Props, Model, Msg] mount_window(
  window : @Gtk.Window,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  initial_url~ : String = "/",
  hydrated_state? : Json,
) -> (GtkSurface, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  let root_box = @Gtk.Box::new(@Gtk.Orientation::Vertical, 0)
  root_box.set_hexpand(true)
  root_box.set_vexpand(true)
  window.set_child(Some(root_box))
  mount_box(root_box, comp, props, window~, initial_url~, hydrated_state?)
}

///|
priv enum GtkWidgetKind {
  WBox(@Gtk.Box)
  WOverlay(@Gtk.Overlay)
  WScroll(@Gtk.ScrolledWindow, @Gtk.Box)
  WSeparator(@Gtk.Separator)
  WPopover(@Gtk.Button, @Gtk.Popover, @Gtk.Box)
  WLabel(@Gtk.Label)
  WImage(@Gtk.Image)
  WButton(@Gtk.Button)
  WRowButton(@Gtk.Button, @Gtk.Box)
  WCheckbox(@Gtk.CheckButton)
  WSwitch(@Gtk.Box, @Gtk.Switch, @Gtk.Label)
  WSegmented(@Gtk.Box, Array[(String, @Gtk.ToggleButton)])
  WMenuButton(@Gtk.MenuButton, @Gtk.Popover, @Gtk.Box)
  WSearchField(@Gtk.SearchEntry)
  WTextField(@Gtk.Entry)
  WSlider(@Gtk.Scale)
  WProgress(@Gtk.ProgressBar)
}

///|
priv struct GtkNode {
  kind : @UiNative.NativeKind
  widget : GtkWidgetKind
  mut parent_id : Int32?
  children : Array[Int32]
  mut listener : ((@UiNativeReconciler.NativeEvent) -> Unit)?
  subs : Array[@LinuxRuntime.Subscription]
  item_subs : Array[@LinuxRuntime.Subscription]
  mut syncing : Bool
  mut disposed : Bool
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
  mut width_req : Int32
  mut height_req : Int32
  mut surface_class : String?
  mut radius_class : String?
  mut role_class : String?
  mut weight_class : String?
  mut color_class : String?
  variant_classes : Array[String]
  mut testid : String
}

///|
/// Native Linux GTK4 host surface for `opraying/ui-native`.
///
/// Maps all 21 `@UiNative.NativeKind` widgets and all `NativeProp`s onto real
/// GTK4 widgets, batches dirty flushes onto the `@GLib.MainContext` idle loop,
/// and exposes `HostOps[Int32]` for `UiNativeReconciler`.
pub struct GtkSurface {
  priv root_box : @Gtk.Box
  priv window : @Gtk.Window?
  priv mut next_id : Int32
  priv nodes : Map[Int32, GtkNode]
  priv testids : Map[String, Int32]
  priv mut closed : Bool
}

///|
fn GtkNode::outer_widget(self : GtkNode) -> @Gtk.Widget {
  match self.widget {
    WBox(b) => b.as_gtk_widget()
    WOverlay(o) => o.as_gtk_widget()
    WScroll(sw, _) => sw.as_gtk_widget()
    WSeparator(sep) => sep.as_gtk_widget()
    WPopover(btn, _, _) => btn.as_gtk_widget()
    WLabel(lbl) => lbl.as_gtk_widget()
    WImage(img) => img.as_gtk_widget()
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
fn new_gtk_node(kind : @UiNative.NativeKind, widget : GtkWidgetKind) -> GtkNode {
  {
    kind,
    widget,
    parent_id: None,
    children: [],
    listener: None,
    subs: [],
    item_subs: [],
    syncing: false,
    disposed: false,
    title: "",
    symbol: "",
    selected: "",
    min_val: 0.0,
    max_val: 1.0,
    step_val: 0.01,
    num_val: 0.0,
    indeterminate: false,
    pulse_active: None,
    width_req: -1,
    height_req: -1,
    surface_class: None,
    radius_class: None,
    role_class: None,
    weight_class: None,
    color_class: None,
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
fn map_gtk_align(align : @UiNative.Align) -> @Gtk.Align {
  match align {
    Start => @Gtk.Align::Start
    Center => @Gtk.Align::Center
    End => @Gtk.Align::End
    Stretch => @Gtk.Align::Fill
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
/// Pass `window~` if you want `set_window_title_cmd` to target a specific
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
  let root_node = new_gtk_node(@UiNative.NativeKind::Root, WBox(root_box))
  let nodes : Map[Int32, GtkNode] = Map([])
  nodes[0] = root_node
  { root_box, window, next_id: 1, nodes, testids: Map([]), closed: false, }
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
    Root | VStack => WBox(@Gtk.Box::new(@Gtk.Orientation::Vertical, 0))
    HStack => WBox(@Gtk.Box::new(@Gtk.Orientation::Horizontal, 0))
    Spacer => {
      let b = @Gtk.Box::new(@Gtk.Orientation::Horizontal, 0)
      b.set_hexpand(true)
      b.set_vexpand(true)
      WBox(b)
    }
    ZStack => WOverlay(@Gtk.Overlay::new())
    Scroll => {
      let sw = @Gtk.ScrolledWindow::new()
      sw.set_policy(@Gtk.PolicyType::Never, @Gtk.PolicyType::Automatic)
      let inner = @Gtk.Box::new(@Gtk.Orientation::Vertical, 0)
      sw.set_child(Some(inner))
      WScroll(sw, inner)
    }
    Divider => WSeparator(@Gtk.Separator::new(@Gtk.Orientation::Horizontal))
    Popover => {
      let btn = @Gtk.Button::new()
      let pop = @Gtk.Popover::new()
      let inner = @Gtk.Box::new(@Gtk.Orientation::Vertical, 0)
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
    Button => WButton(@Gtk.Button::new())
    RowButton => {
      let btn = @Gtk.Button::new()
      btn.set_has_frame(false)
      btn.add_css_class("uin-row-button")
      let inner = @Gtk.Box::new(@Gtk.Orientation::Horizontal, 0)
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
  let node = new_gtk_node(kind, widget)
  // Wire native GTK4 signals once; callbacks inspect `node.listener` and `node.syncing`.
  match widget {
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
fn GtkSurface::container_box_of(node : GtkNode) -> @Gtk.Box? {
  match node.widget {
    WBox(b) | WScroll(_, b) | WPopover(_, _, b) | WRowButton(_, b) => Some(b)
    _ => None
  }
}

///|
fn GtkSurface::rebuild_overlay_children(
  self : GtkSurface,
  overlay : @Gtk.Overlay,
  child_ids : Array[Int32],
) -> Unit {
  // Remove existing overlays and base child cleanly, then re-attach in order.
  match overlay.child() {
    Some(_) => overlay.set_child(None)
    None => ()
  }
  for cid in child_ids {
    match self.nodes.get(cid) {
      Some(cn) => {
        let w = cn.outer_widget()
        match w.parent() {
          Some(_) => overlay.remove_overlay(w)
          None => ()
        }
      }
      None => ()
    }
  }
  for i in 0..<child_ids.length() {
    match self.nodes.get(child_ids[i]) {
      Some(cn) =>
        if i == 0 {
          overlay.set_child(Some(cn.outer_widget()))
        } else {
          overlay.add_overlay(cn.outer_widget())
        }
      None => ()
    }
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
  match parent.widget {
    WOverlay(overlay) => {
      let w = child.outer_widget()
      match overlay.child() {
        Some(base) if base == w => overlay.set_child(None)
        _ =>
          match w.parent() {
            Some(_) => overlay.remove_overlay(w)
            None => ()
          }
      }
      self.rebuild_overlay_children(overlay, parent.children)
    }
    _ =>
      match GtkSurface::container_box_of(parent) {
        Some(box_) => {
          let w = child.outer_widget()
          match w.parent() {
            Some(_) => box_.remove(w)
            None => ()
          }
        }
        None => ()
      }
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
  match parent.widget {
    WOverlay(overlay) => self.rebuild_overlay_children(overlay, parent.children)
    _ =>
      match GtkSurface::container_box_of(parent) {
        Some(box_) => {
          let child_w = child.outer_widget()
          let prev_sibling : @Gtk.Widget? = if insert_idx > 0 {
            self.nodes
            .get(parent.children[insert_idx - 1])
            .map(fn(n) { n.outer_widget() })
          } else {
            None
          }
          if same_parent {
            match prev_sibling {
              Some(sib) => box_.reorder_child_after(child_w, sibling=sib)
              None => box_.reorder_child_after(child_w)
            }
          } else {
            match prev_sibling {
              Some(sib) => box_.insert_child_after(child_w, sibling=sib)
              None => box_.insert_child_after(child_w)
            }
          }
        }
        None => ()
      }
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
    Padding(insets) => {
      let target = match node.widget {
        WScroll(_, inner) | WPopover(_, _, inner) | WRowButton(_, inner) =>
          inner.as_gtk_widget()
        _ => outer
      }
      target.set_margin_top(insets.top.to_int())
      target.set_margin_end(insets.right.to_int())
      target.set_margin_bottom(insets.bottom.to_int())
      target.set_margin_start(insets.left.to_int())
    }
    Spacing(sp) =>
      match GtkSurface::container_box_of(node) {
        Some(box_) => box_.set_spacing(sp.to_int())
        None => ()
      }
    Grow(g) => {
      let parent_is_horizontal = match node.parent_id {
        Some(pid) =>
          match self.nodes.get(pid) {
            Some(p) => p.kind == HStack || p.kind == RowButton
            None => false
          }
        None => false
      }
      match node.kind {
        Spacer => {
          outer.set_hexpand(g)
          outer.set_vexpand(g)
        }
        _ =>
          if parent_is_horizontal {
            outer.set_hexpand(g)
          } else {
            outer.set_vexpand(g)
            outer.set_hexpand(g)
          }
      }
    }
    FillCross(fc) => {
      let align = if fc { @Gtk.Align::Fill } else { @Gtk.Align::Start }
      match node.kind {
        HStack | RowButton => outer.set_valign(align)
        _ => outer.set_halign(align)
      }
    }
    Align(a) => {
      let ga = map_gtk_align(a)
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
        _ => {
          outer.set_halign(ga)
          outer.set_valign(ga)
        }
      }
    }
    Width(w) => {
      let wi = if w > 0.0 { w.to_int() } else { -1 }
      node.width_req = wi
      match node.widget {
        WPopover(_, pop, _) => pop.set_size_request(wi, node.height_req)
        _ => outer.set_size_request(wi, node.height_req)
      }
    }
    Height(h) => {
      let hi = if h > 0.0 { h.to_int() } else { -1 }
      node.height_req = hi
      match node.widget {
        WPopover(_, pop, _) => pop.set_size_request(node.width_req, hi)
        _ => outer.set_size_request(node.width_req, hi)
      }
    }
    MinWidth(mw) => {
      let wi = if mw > 0.0 { mw.to_int() } else { -1 }
      if node.width_req < wi {
        node.width_req = wi
        outer.set_size_request(node.width_req, node.height_req)
      }
    }
    MinHeight(mh) => {
      let hi = if mh > 0.0 { mh.to_int() } else { -1 }
      if node.height_req < hi {
        node.height_req = hi
        outer.set_size_request(node.width_req, node.height_req)
      }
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
        WScroll(sw, inner) =>
          if h {
            inner.set_orientation(@Gtk.Orientation::Horizontal)
            sw.set_policy(@Gtk.PolicyType::Automatic, @Gtk.PolicyType::Never)
          } else {
            inner.set_orientation(@Gtk.Orientation::Vertical)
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
    AnchorWidth(w) =>
      match node.widget {
        WPopover(btn, _, _) =>
          btn.set_size_request(if w > 0.0 { w.to_int() } else { -1 }, -1)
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
    _ => ""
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
  )
}

///|
/// Mount a requirement-free `@Ui.UiComp` into a GTK4 `@Gtk.Box` container.
pub fn[Props, Model, Msg] mount_gtk_box(
  root_box : @Gtk.Box,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  window? : @Gtk.Window,
  initial_url~ : String = "/",
  hydrated_state? : Json,
) -> (GtkSurface, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  let surface = GtkSurface::new(root_box, window?)
  let mounted = @UiNativeReconciler.mount_native_root(
    surface.host_ops(),
    comp,
    props,
    initial_url~,
    hydrated_state?,
  )
  (surface, mounted)
}

///|
/// Mount a requirement-free `@Ui.UiComp` as the child of a `@Gtk.Window`.
pub fn[Props, Model, Msg] mount_gtk_window(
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
  mount_gtk_box(root_box, comp, props, window~, initial_url~, hydrated_state?)
}

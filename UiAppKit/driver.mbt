///|
/// Pure-MoonBit macOS AppKit host driver (`AppKitSurface`) implementing
/// `UiNativeReconciler.HostOps[Int32]` with pure frame-driven `opraying/taffy`
/// positioning (`engine_layout = true`) across all 22 `NativeKind`s and 49
/// `NativeProp`s, plus E2E inspection helpers and TCC-free Retina PNG capture.

///|
priv struct AppKitNode {
  id : Int32
  kind : @UiNative.NativeKind
  view : @AppKit.NSView
  content_view : @AppKit.NSView
  scroll_view : @AppKit.NSScrollView?
  clip_view : @AppKit.NSClipView?
  field : @AppKit.NSTextField?
  button : @AppKit.NSButton?
  switch_ : @AppKit.NSSwitch?
  image_view : @AppKit.NSImageView?
  segmented : @AppKit.NSSegmentedControl?
  slider : @AppKit.NSSlider?
  progress : @AppKit.NSProgressIndicator?
  popover : @AppKit.NSPopover?
  mut backdrop_view : @AppKit.NSView?
  mut border_box : @AppKit.NSBox?
  mut surface_token : @UiNative.SurfaceToken
  mut corner_radius : Double
  mut has_border : Bool
  mut insets : @UiNative.Insets
  mut wrap_mode : @UiNative.WrapMode
  mut popover_width : Double
  mut popover_height : Double
  mut want_open : Bool
  mut items : Array[(String, String)]
  mut selected_id : String
  mut text_role : @UiNative.TextRole
  mut font_size : Double
  mut font_weight : @UiNative.FontWeight?
  mut color : @UiNative.ColorToken
  mut button_variant : String
  mut button_title : String
  mut button_symbol : String
  mut last_text_value : String
  mut slider_min : Double
  mut slider_max : Double
  mut slider_step : Double
  mut last_frame : @Taffy.Rect
  mut opacity : Double
  mut translate_x : Double
  mut translate_y : Double
  mut scale_x : Double
  mut scale_y : Double
  mut image_intrinsic_w : Double
  mut image_intrinsic_h : Double
  mut parent_id : Int32
  children : Array[Int32]
  mut testid : String
  props : Map[String, @UiNativeReconciler.NativeProp]
  mut listener : ((@UiNativeReconciler.NativeEvent) -> Unit)?
  applying : Ref[Bool]
  subs : Array[@Objc2Runtime.Subscription]
  menu_subs : Array[@Objc2Runtime.Subscription]
  mut hover_enabled : Bool
  mut tracked_states : UInt32
  mut hover_sub : @Objc2Runtime.Subscription?
}

///|
/// Live macOS AppKit host surface driving an `NSWindow` for `opraying/ui-native`.
pub struct AppKitSurface {
  priv window : @AppKit.NSWindow
  priv nodes : Map[Int32, AppKitNode]
  priv by_testid : Map[String, Int32]
  priv next_node_id : Ref[Int32]
  priv mut window_title : String
  priv mut last_clipboard : String
  priv mut last_shared : String
  priv mut vibrate_count : Int32
  priv mut focused_node : Int32?
  priv mut flush_timer : @Foundation.NSTimer?
  priv mut frame_timer : @Foundation.NSTimer?
  priv custom_views : Map[String, @UiNativeReconciler.CustomViewSpec[Int32]]
  priv mut share_handler : ((String) -> Bool)?
  priv window_subs : Array[@Objc2Runtime.Subscription]
  priv mut closed : Bool
}

///|
fn make_base_node(
  id : Int32,
  kind : @UiNative.NativeKind,
  view : @AppKit.NSView,
  content_view? : @AppKit.NSView,
) -> AppKitNode {
  {
    id,
    kind,
    view,
    content_view: content_view.unwrap_or(view),
    scroll_view: None,
    clip_view: None,
    field: None,
    button: None,
    switch_: None,
    image_view: None,
    segmented: None,
    slider: None,
    progress: None,
    popover: None,
    backdrop_view: None,
    border_box: None,
    surface_token: None,
    corner_radius: 0.0,
    has_border: false,
    insets: @UiNative.Insets::zero(),
    wrap_mode: NoWrap,
    popover_width: 290.0,
    popover_height: 200.0,
    want_open: false,
    items: [],
    selected_id: "",
    text_role: Body,
    font_size: 0.0,
    font_weight: None,
    color: Primary,
    button_variant: "",
    button_title: "",
    button_symbol: "",
    last_text_value: "",
    slider_min: 0.0,
    slider_max: 1.0,
    slider_step: 0.0,
    last_frame: @Taffy.Rect::new(x=0.0, y=0.0, w=0.0, h=0.0),
    opacity: 1.0,
    translate_x: 0.0,
    translate_y: 0.0,
    scale_x: 1.0,
    scale_y: 1.0,
    image_intrinsic_w: 0.0,
    image_intrinsic_h: 0.0,
    parent_id: -1,
    children: [],
    testid: "",
    props: Map([]),
    listener: None,
    applying: { val: false, },
    subs: [],
    menu_subs: [],
    hover_enabled: false,
    tracked_states: 0U,
    hover_sub: None,
  }
}

///|
/// Create a new `AppKitSurface` attached to `window`'s content view.
pub fn AppKitSurface::new(window : @AppKit.NSWindow) -> AppKitSurface {
  let content = match window.content_view() {
    Some(cv) => cv
    None => {
      let v = @AppKit.NSView::with_frame(
        @CoreFoundation.CGRect::new(0.0, 0.0, 1280.0, 800.0),
      )
      window.set_view(view=v)
      v
    }
  }
  let root_view = make_flipped_container_view()
  content.add_subview(root_view)
  root_view.fill_superview()
  let b = content.bounds()

  let root_base = make_base_node(0, Root, root_view)
  let root_node : AppKitNode = {
    ..root_base,
    last_frame: @Taffy.Rect::new(
      x=b.origin.x,
      y=b.origin.y,
      w=b.size.width,
      h=b.size.height,
    ),
    testid: "root",
  }
  let nodes : Map[Int32, AppKitNode] = Map([])
  nodes[0] = root_node
  {
    window,
    nodes,
    by_testid: Map([]),
    next_node_id: { val: 1, },
    window_title: window.title(),
    last_clipboard: "",
    last_shared: "",
    vibrate_count: 0,
    focused_node: None,
    flush_timer: None,
    frame_timer: None,
    custom_views: Map([]),
    share_handler: None,
    window_subs: [],
    closed: false,
  }
}

///|
/// Register a custom native view implementation (`define_view`) for `NativeKind::Custom(name)`.
pub fn AppKitSurface::define_view(
  self : AppKitSurface,
  name : String,
  spec : @UiNativeReconciler.CustomViewSpec[Int32],
) -> Unit {
  self.custom_views[name] = spec
}

///|
/// Register an optional custom share callback (e.g. for headless tests instead of presenting `NSSharingServicePicker`).
pub fn AppKitSurface::set_share_handler(
  self : AppKitSurface,
  handler : ((String) -> Bool)?,
) -> Unit {
  self.share_handler = handler
}

///|
/// Return the last text/JSON payload passed to `share` on this surface.
pub fn AppKitSurface::last_shared(self : AppKitSurface) -> String {
  self.last_shared
}

///|
/// Return the number of `vibrate` / haptic invocations performed on this surface.
pub fn AppKitSurface::vibrate_count(self : AppKitSurface) -> Int32 {
  self.vibrate_count
}

///|
/// Return the underlying `NSWindow` managed by `self`.
pub fn AppKitSurface::window(self : AppKitSurface) -> @AppKit.NSWindow {
  self.window
}

///|
fn AppKitSurface::add_window_sub(
  self : AppKitSurface,
  sub : @Objc2Runtime.Subscription,
) -> Unit {
  self.window_subs.push(sub)
}

///|
fn AppKitSurface::sync_root_frame(self : AppKitSurface) -> Unit {
  match (self.window.content_view(), self.nodes.get(0)) {
    (Some(cv), Some(root_node)) => {
      let b = cv.bounds()
      root_node.view.set_frame(b)
      root_node.last_frame = @Taffy.Rect::new(
        x=b.origin.x,
        y=b.origin.y,
        w=b.size.width,
        h=b.size.height,
      )
    }
    _ => ()
  }
}

///|
fn AppKitSurface::emit_event(
  self : AppKitSurface,
  node_id : Int32,
  event : @UiNativeReconciler.NativeEvent,
) -> Unit {
  if self.closed {
    return
  }
  match self.nodes.get(node_id) {
    Some(node) =>
      match node.listener {
        Some(cb) => cb(event)
        None => ()
      }
    None => ()
  }
}

///|
fn refresh_button_tint(node : AppKitNode) -> Unit {
  guard node.button is Some(btn) else { return }
  if node.kind == RowButton {
    return
  }
  if is_filled_button_variant(node.button_variant) {
    btn.set_content_tint_color(Some(@AppKit.NSColor::white_color()))
  } else {
    btn.set_content_tint_color(Some(resolve_color(node.color)))
  }
}

///|
fn layout_text_child(node : AppKitNode, w : Double, h : Double) -> Unit {
  guard node.field is Some(tf) else { return }
  let pad = node.insets
  let inner_w = (w - pad.left - pad.right).max(0.0)
  let inner_h = (h - pad.top - pad.bottom).max(0.0)
  if node.kind == Label && node.wrap_mode != Wrap {
    tf.set_preferred_max_layout_width(0.0)
    let fit = tf
      .as_nscontrol()
      .size_that_fits(@CoreFoundation.CGSize::new(inner_w.max(1.0), 10000.0))
    let text_h = if inner_h > 0.0 {
      fit.height.ceil().min(inner_h)
    } else {
      0.0
    }
    let y_off = pad.top + ((inner_h - text_h) / 2.0).max(0.0)
    tf
    .as_nsview()
    .set_frame(@CoreFoundation.CGRect::new(pad.left, y_off, inner_w, text_h))
  } else {
    tf.set_preferred_max_layout_width(inner_w.max(1.0))
    tf
    .as_nsview()
    .set_frame(@CoreFoundation.CGRect::new(pad.left, pad.top, inner_w, inner_h))
  }
}

///|
fn measure_switch_parts(
  sw : @AppKit.NSSwitch,
  title_tf : @AppKit.NSTextField?,
) -> (Double, Double, Double, Double, Bool) {
  let raw_sw = sw
    .as_nscontrol()
    .size_that_fits(@CoreFoundation.CGSize::new(10000.0, 10000.0))
  let sw_w = if raw_sw.width > 0.0 { raw_sw.width.ceil() } else { 38.0 }
  let sw_h = if raw_sw.height > 0.0 { raw_sw.height.ceil() } else { 22.0 }
  match title_tf {
    Some(tf) if !tf.text().is_empty() => {
      let raw_tf = tf
        .as_nscontrol()
        .size_that_fits(@CoreFoundation.CGSize::new(10000.0, 10000.0))
      (sw_w, sw_h, raw_tf.width.ceil(), raw_tf.height.ceil(), true)
    }
    _ => (sw_w, sw_h, 0.0, 0.0, false)
  }
}

///|
fn layout_switch_children(node : AppKitNode, w : Double, h : Double) -> Unit {
  guard node.switch_ is Some(sw) else { return }
  let (sw_w, sw_h, _tf_w, tf_h, has_title) = measure_switch_parts(
    sw,
    node.field,
  )
  let sw_y = ((h - sw_h) / 2.0).max(0.0)
  sw.as_nsview().set_frame(@CoreFoundation.CGRect::new(0.0, sw_y, sw_w, sw_h))
  match node.field {
    Some(tf) =>
      if has_title {
        let tf_x = sw_w + 8.0
        let tf_avail_w = (w - tf_x).max(0.0)
        let eff_tf_h = tf_h.min(h).max(0.0)
        let tf_y = ((h - eff_tf_h) / 2.0).max(0.0)
        tf
        .as_nsview()
        .set_frame(
          @CoreFoundation.CGRect::new(tf_x, tf_y, tf_avail_w, eff_tf_h),
        )
      } else {
        tf
        .as_nsview()
        .set_frame(@CoreFoundation.CGRect::new(0.0, 0.0, 0.0, 0.0))
      }
    None => ()
  }
}

///|
fn AppKitSurface::create_node(
  self : AppKitSurface,
  kind : @UiNative.NativeKind,
) -> Int32 {
  let id = self.next_node_id.val
  self.next_node_id.val = id + 1

  let node : AppKitNode = match kind {
    Root | VStack | HStack | ZStack | Grid => {
      let v = make_flipped_container_view()
      make_base_node(id, kind, v)
    }
    Spacer => {
      // Bare FlippedContainerView: zero subviews, zero layer, 100% transparent.
      let v = make_flipped_container_view()
      make_base_node(id, kind, v)
    }
    Scroll => {
      let sv = @AppKit.NSScrollView::new()
      sv.set_has_vertical_scroller(true)
      sv.set_has_horizontal_scroller(false)
      sv.set_autohides_scrollers(true)
      sv.set_draws_background(false)
      let clip = make_flipped_clip_view()
      clip.set_draws_background(false)
      sv.set_content_view(clip)
      let doc_view = make_flipped_container_view()
      sv.set_document_view(Some(doc_view))
      clip.as_nsview().set_posts_bounds_changed_notifications(true)
      let base = make_base_node(id, kind, sv.as_nsview(), content_view=doc_view)
      let applying = base.applying
      let bounds_name = @AppKit.ns_view_bounds_did_change_notification().unwrap_or(
        "NSViewBoundsDidChangeNotification",
      )
      base.subs.push(
        @Foundation.NSNotificationCenter::default_center().on_notification(
          bounds_name,
          object=clip.as_nsobject(),
          fn(_) {
            if !applying.val {
              let b = clip.as_nsview().bounds()
              self.emit_event(id, Scroll(b.origin.x, b.origin.y))
            }
          },
        ),
      )
      { ..base, scroll_view: Some(sv), clip_view: Some(clip), }
    }
    Divider => {
      let bx = @AppKit.NSBox::new()
      bx.set_box_type(@AppKit.NSBoxType::separator())
      make_base_node(id, kind, bx.as_nsview())
    }
    Popover => {
      let btn = @AppKit.NSButton::button_with_title("")
      btn.set_bordered(false)
      btn.set_content_tint_color(Some(resolve_color(Primary)))
      let pop = @AppKit.NSPopover::new()
      pop.set_behavior(@AppKit.NSPopoverBehavior::transient())
      let vc = @AppKit.NSViewController::new()
      let pop_content = make_flipped_container_view()
      vc.set_view(pop_content)
      pop.set_content_view_controller(Some(vc))
      let base = make_base_node(
        id,
        kind,
        btn.as_nsview(),
        content_view=pop_content,
      )
      let applying = base.applying
      base.subs.push(btn.on_click(fn(_) { self.emit_event(id, Press) }))
      let close_name = @AppKit.ns_popover_did_close_notification().unwrap_or(
        "NSPopoverDidCloseNotification",
      )
      base.subs.push(
        @Foundation.NSNotificationCenter::default_center().on_notification(
          close_name,
          object=pop.as_nsobject(),
          fn(_) {
            if !applying.val {
              match self.nodes.get(id) {
                Some(n) => n.want_open = false
                None => ()
              }
              self.emit_event(id, Dismiss)
            }
          },
        ),
      )
      {
        ..base,
        button: Some(btn),
        popover: Some(pop),
        button_variant: "plain",
      }
    }
    Label => {
      let host = make_flipped_container_view()
      let tf = @AppKit.NSTextField::label("")
      tf.set_maximum_number_of_lines(1L)
      tf
      .as_nscontrol()
      .set_line_break_mode(@AppKit.NSLineBreakMode::by_truncating_tail())
      host.add_subview(tf.as_nsview())
      let base = make_base_node(id, kind, host)
      { ..base, field: Some(tf), }
    }
    Paragraph => {
      let host = make_flipped_container_view()
      let tf = @AppKit.NSTextField::wrapping_label_with_string("")
      tf.set_selectable(true)
      host.add_subview(tf.as_nsview())
      let base = make_base_node(id, kind, host)
      { ..base, field: Some(tf), wrap_mode: Wrap, }
    }
    Icon => {
      let iv = @AppKit.NSImageView::new()
      iv.set_image_scaling(
        @AppKit.NSImageScaling::scale_proportionally_up_or_down(),
      )
      iv.set_content_tint_color(Some(resolve_color(Primary)))
      let base = make_base_node(id, kind, iv.as_nsview())
      { ..base, image_view: Some(iv), }
    }
    Button => {
      let btn = @AppKit.NSButton::button_with_title("")
      btn.set_content_tint_color(Some(resolve_color(Primary)))
      let base = make_base_node(id, kind, btn.as_nsview())
      base.subs.push(btn.on_click(fn(_) { self.emit_event(id, Press) }))
      { ..base, button: Some(btn), }
    }
    RowButton => {
      let host = make_flipped_container_view()
      let hit = @AppKit.NSButton::button_with_title("")
      hit.set_bordered(false)
      host.add_subview(hit.as_nsview())
      let base = make_base_node(id, kind, host)
      base.subs.push(hit.on_click(fn(_) { self.emit_event(id, Press) }))
      { ..base, button: Some(hit), }
    }
    Checkbox => {
      let btn = @AppKit.NSButton::checkbox_with_title("")
      let base = make_base_node(id, kind, btn.as_nsview())
      let applying = base.applying
      base.subs.push(
        btn.on_click(fn(b) {
          if !applying.val {
            self.emit_event(id, ChangeBool(b.state() == 1L))
          }
        }),
      )
      { ..base, button: Some(btn), }
    }
    Switch => {
      let host = make_flipped_container_view()
      let sw = @AppKit.NSSwitch::new()
      let title_tf = @AppKit.NSTextField::label("")
      title_tf.as_nsview().set_hidden(true)
      host.add_subview(sw.as_nsview())
      host.add_subview(title_tf.as_nsview())
      let base = make_base_node(id, kind, host)
      let applying = base.applying
      base.subs.push(
        sw
        .as_nscontrol()
        .on_action(fn(_) {
          if !applying.val {
            self.emit_event(id, ChangeBool(sw.state() == 1L))
          }
        }),
      )
      { ..base, switch_: Some(sw), field: Some(title_tf), }
    }
    Segmented => {
      let seg = @AppKit.NSSegmentedControl::new()
      let base = make_base_node(id, kind, seg.as_nsview())
      let applying = base.applying
      base.subs.push(
        seg
        .as_nscontrol()
        .on_action(fn(_) {
          if !applying.val {
            match self.nodes.get(id) {
              Some(n) => {
                let idx = seg.selected_segment().to_int()
                if idx >= 0 && idx < n.items.length() {
                  let sel_id = n.items[idx].0
                  n.selected_id = sel_id
                  self.emit_event(id, ChangeStr(sel_id))
                }
              }
              None => ()
            }
          }
        }),
      )
      { ..base, segmented: Some(seg), }
    }
    MenuButton => {
      let btn = @AppKit.NSButton::button_with_title("")
      btn.set_bordered(true)
      btn.set_bezel_style(@AppKit.NSBezelStyle::toolbar())
      btn.set_content_tint_color(Some(resolve_color(Primary)))
      let base = make_base_node(id, kind, btn.as_nsview())
      base.subs.push(
        btn.on_click(fn(b) {
          match self.nodes.get(id) {
            Some(n) => {
              for ms in n.menu_subs {
                ms.cancel()
              }
              n.menu_subs.clear()
              let menu = @AppKit.NSMenu::new_popup()
              for pair in n.items {
                let (item_id, item_label) = pair
                let sub = menu.add_action_item(item_label, fn(_) {
                  self.emit_event(id, ChangeStr(item_id))
                })
                n.menu_subs.push(sub)
              }
              let h = b.as_nsview().bounds().size.height
              ignore(menu.popup_in_view(b.as_nsview(), 0.0, h + 4.0))
            }
            None => ()
          }
        }),
      )
      { ..base, button: Some(btn), button_variant: "toolbar", }
    }
    SearchField => {
      let sf = @AppKit.NSSearchField::new()
      let tf = sf.as_nstextfield()
      let base = make_base_node(id, kind, tf.as_nsview())
      let applying = base.applying
      base.subs.push(
        tf.on_change(fn(_, txt) {
          if !applying.val {
            match self.nodes.get(id) {
              Some(n) => n.last_text_value = txt
              None => ()
            }
            self.emit_event(id, Edit(txt))
          }
        }),
      )
      base.subs.push(
        tf.on_submit(fn(txt) {
          if !applying.val {
            let changed = match self.nodes.get(id) {
              Some(n) =>
                if n.last_text_value != txt {
                  n.last_text_value = txt
                  true
                } else {
                  false
                }
              None => false
            }
            if changed {
              self.emit_event(id, Edit(txt))
            }
            if !txt.is_empty() {
              self.emit_event(id, KeyDown("Enter"))
            }
          }
        }),
      )
      self.attach_field_focus_notifications(id, base, tf)
      { ..base, field: Some(tf), }
    }
    TextField => {
      let tf = @AppKit.NSTextField::text_field_with_string("")
      let base = make_base_node(id, kind, tf.as_nsview())
      let applying = base.applying
      base.subs.push(
        tf.on_change(fn(_, txt) {
          if !applying.val {
            match self.nodes.get(id) {
              Some(n) => n.last_text_value = txt
              None => ()
            }
            self.emit_event(id, Edit(txt))
          }
        }),
      )
      base.subs.push(
        tf.on_submit(fn(txt) {
          if !applying.val {
            let changed = match self.nodes.get(id) {
              Some(n) =>
                if n.last_text_value != txt {
                  n.last_text_value = txt
                  true
                } else {
                  false
                }
              None => false
            }
            if changed {
              self.emit_event(id, Edit(txt))
            }
            self.emit_event(id, KeyDown("Enter"))
          }
        }),
      )
      self.attach_field_focus_notifications(id, base, tf)
      { ..base, field: Some(tf), }
    }
    Slider => {
      let sl = @AppKit.NSSlider::slider_with_value(
        0.0,
        min_value=0.0,
        max_value=1.0,
      )
      sl.as_nscontrol().set_continuous(true)
      let base = make_base_node(id, kind, sl.as_nsview())
      let applying = base.applying
      base.subs.push(
        sl
        .as_nscontrol()
        .on_action(fn(_) {
          if !applying.val {
            match self.nodes.get(id) {
              Some(n) => {
                let raw = sl.as_nscontrol().double_value()
                let val = snap_slider_value(
                  raw,
                  n.slider_min,
                  n.slider_max,
                  n.slider_step,
                )
                if val != raw {
                  applying.val = true
                  sl.as_nscontrol().set_double_value(val)
                  applying.val = false
                }
                self.emit_event(id, ChangeNum(val))
              }
              None => ()
            }
          }
        }),
      )
      { ..base, slider: Some(sl), }
    }
    Progress => {
      let prog = @AppKit.NSProgressIndicator::new()
      prog.set_style(@AppKit.NSProgressIndicatorStyle::bar())
      prog.set_indeterminate(false)
      prog.set_min_value(0.0)
      prog.set_max_value(1.0)
      prog.set_double_value(0.0)
      let base = make_base_node(id, kind, prog.as_nsview())
      { ..base, progress: Some(prog), }
    }
    Image => {
      let iv = @AppKit.NSImageView::new()
      iv.set_image_scaling(
        @AppKit.NSImageScaling::scale_proportionally_up_or_down(),
      )
      iv.as_nsview().set_wants_layer(true)
      let base = make_base_node(id, kind, iv.as_nsview())
      { ..base, image_view: Some(iv), }
    }
    RefreshControl => {
      let prog = @AppKit.NSProgressIndicator::new()
      prog.set_style(@AppKit.NSProgressIndicatorStyle::spinning())
      prog.set_indeterminate(true)
      prog.as_nsview().set_hidden(true)
      let base = make_base_node(id, kind, prog.as_nsview())
      { ..base, progress: Some(prog), }
    }
    Custom(_) => {
      let view = make_flipped_container_view()
      make_base_node(id, kind, view)
    }
  }
  self.nodes[id] = node
  id
}

///|
fn remove_child_id(children : Array[Int32], child_id : Int32) -> Unit {
  let mut idx = -1
  for i in 0..<children.length() {
    if children[i] == child_id {
      idx = i
      break
    }
  }
  if idx >= 0 {
    ignore(children.remove(idx))
  }
}

///|
fn AppKitSurface::detach_node(self : AppKitSurface, node_id : Int32) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  if node.parent_id >= 0 {
    match self.nodes.get(node.parent_id) {
      Some(parent) => remove_child_id(parent.children, node_id)
      None => ()
    }
    node.parent_id = -1
  }
  node.view.remove_from_superview()
}

///|
fn AppKitSurface::insert_before(
  self : AppKitSurface,
  parent_id : Int32,
  child_id : Int32,
  before_id : Int32?,
) -> Unit {
  guard self.nodes.get(parent_id) is Some(parent) else { return }
  guard self.nodes.get(child_id) is Some(child) else { return }
  if child.parent_id >= 0 {
    self.detach_node(child_id)
  }

  let mut logical_idx = parent.children.length()
  match before_id {
    Some(bid) =>
      for i in 0..<parent.children.length() {
        if parent.children[i] == bid {
          logical_idx = i
          break
        }
      }
    None => ()
  }
  if logical_idx < parent.children.length() {
    parent.children.insert(logical_idx, child_id)
  } else {
    parent.children.push(child_id)
  }

  let host = parent.content_view
  let relative_view : @AppKit.NSView? = match before_id {
    Some(bid) =>
      match self.nodes.get(bid) {
        Some(before_node) => Some(before_node.view)
        None => None
      }
    None =>
      if parent.kind == RowButton {
        match parent.button {
          Some(hit) => Some(hit.as_nsview())
          None => None
        }
      } else if parent.kind != Scroll {
        match parent.border_box {
          Some(bx) => Some(bx.as_nsview())
          None => None
        }
      } else {
        None
      }
  }
  match relative_view {
    Some(rel) =>
      host.add_subview_positioned(
        child.view,
        @AppKit.NSWindowOrderingMode::below(),
        relative_to=rel,
      )
    None => host.add_subview(child.view)
  }
  child.parent_id = parent_id
}

///|
fn AppKitSurface::destroy_node(self : AppKitSurface, node_id : Int32) -> Unit {
  self.detach_node(node_id)
  match self.nodes.get(node_id) {
    Some(node) => {
      match node.popover {
        Some(pop) => {
          node.want_open = false
          if pop.is_shown() {
            node.applying.val = true
            pop.close()
            node.applying.val = false
          }
        }
        None => ()
      }
      match node.backdrop_view {
        Some(bv) => bv.remove_from_superview()
        None => ()
      }
      match node.border_box {
        Some(bx) => bx.as_nsview().remove_from_superview()
        None => ()
      }
      match node.hover_sub {
        Some(sub) => {
          sub.cancel()
          node.hover_sub = None
        }
        None => ()
      }
      for sub in node.subs {
        sub.cancel()
      }
      node.subs.clear()
      for sub in node.menu_subs {
        sub.cancel()
      }
      node.menu_subs.clear()
      if !node.testid.is_empty() {
        match self.by_testid.get(node.testid) {
          Some(existing_id) if existing_id == node_id =>
            self.by_testid.remove(node.testid)
          _ => ()
        }
      }
      if self.focused_node == Some(node_id) {
        self.focused_node = None
      }
      node.listener = None
      self.nodes.remove(node_id)
    }
    None => ()
  }
}

///|
fn surface_target_view(node : AppKitNode) -> @AppKit.NSView {
  if node.kind == Popover {
    node.content_view
  } else {
    node.view
  }
}

///|
fn apply_surface_and_chrome(node : AppKitNode) -> Unit {
  if node.kind == Spacer {
    return
  }
  let target = surface_target_view(node)
  match node.backdrop_view {
    Some(old_bv) => {
      old_bv.remove_from_superview()
      node.backdrop_view = None
    }
    None => ()
  }
  match node.surface_token {
    None | Window => target.set_background_rgba(0.0, 0.0, 0.0, 0.0)
    Sidebar => target.set_background_rgba(0.50, 0.52, 0.56, 0.06)
    Toolbar => target.set_background_rgba(0.50, 0.52, 0.56, 0.08)
    Card => {
      target.set_background_rgba(0.0, 0.0, 0.0, 0.0)
      let vev = @AppKit.make_visual_effect_view(
        target.bounds(),
        material=@AppKit.NSVisualEffectMaterial::content_background(),
        blending_mode=@AppKit.NSVisualEffectBlendingMode::within_window(),
        passthrough_hit_test=true,
      )
      if node.corner_radius > 0.0 {
        vev.set_corner_radius(node.corner_radius)
      }
      insert_backdrop_behind(target, vev)
      node.backdrop_view = Some(vev)
    }
    SelectedRow => target.set_background_rgba(0.50, 0.54, 0.62, 0.16)
    SubtleCard => target.set_background_rgba(0.50, 0.54, 0.62, 0.10)
    Banner => target.set_background_rgba(0.05, 0.48, 1.0, 0.11)
    Popover =>
      if node.kind == Popover {
        // NSPopover provides its own native translucent material.
        target.set_background_rgba(0.0, 0.0, 0.0, 0.0)
      } else {
        target.set_background_rgba(0.0, 0.0, 0.0, 0.0)
        let vev = @AppKit.make_visual_effect_view(
          target.bounds(),
          material=@AppKit.NSVisualEffectMaterial::popover(),
          blending_mode=@AppKit.NSVisualEffectBlendingMode::within_window(),
          passthrough_hit_test=true,
        )
        if node.corner_radius > 0.0 {
          vev.set_corner_radius(node.corner_radius)
        }
        insert_backdrop_behind(target, vev)
        node.backdrop_view = Some(vev)
      }
  }
  target.set_corner_radius(node.corner_radius)
  if node.has_border {
    match node.border_box {
      Some(bx) => {
        bx.set_corner_radius(node.corner_radius)
        bx.as_nsview().set_frame(target.bounds())
      }
      None => {
        let bx = make_passthrough_border_box(node.corner_radius)
        bx.as_nsview().set_frame(target.bounds())
        target.add_subview(bx.as_nsview())
        node.border_box = Some(bx)
      }
    }
  } else {
    match node.border_box {
      Some(bx) => {
        bx.as_nsview().remove_from_superview()
        node.border_box = None
      }
      None => ()
    }
  }
}

///|
fn refresh_text_style(node : AppKitNode) -> Unit {
  guard node.field is Some(tf) else { return }
  tf
  .as_nscontrol()
  .set_font(
    Some(resolve_font(node.text_role, node.font_size, node.font_weight)),
  )
  tf.set_text_color(Some(resolve_color(node.color)))
  if (node.kind == Label || node.kind == Paragraph) &&
    (node.last_frame.w > 0.0 || node.last_frame.h > 0.0) {
    layout_text_child(node, node.last_frame.w, node.last_frame.h)
  }
}

///|
fn sync_segmented_selection(
  node : AppKitNode,
  seg : @AppKit.NSSegmentedControl,
) -> Unit {
  if node.selected_id.is_empty() {
    return
  }
  let mut target = -1L
  for i in 0..<node.items.length() {
    if node.items[i].0 == node.selected_id {
      target = i.to_int64()
      break
    }
  }
  if target >= 0L && seg.selected_segment() != target {
    node.applying.val = true
    seg.set_selected_segment(target)
    node.applying.val = false
  }
}

///|
fn try_open_popover(node : AppKitNode) -> Unit {
  guard node.popover is Some(pop) else { return }
  guard node.button is Some(btn) else { return }
  if pop.is_shown() {
    return
  }
  let anchor = btn.as_nsview()
  guard anchor.window() is Some(_) else { return }
  let w = if node.popover_width > 0.0 { node.popover_width } else { 240.0 }
  let h = if node.popover_height > 0.0 { node.popover_height } else { 120.0 }
  node.content_view.set_frame(@CoreFoundation.CGRect::new(0.0, 0.0, w, h))
  pop.set_content_size(@CoreFoundation.CGSize::new(w, h))
  pop.show_relative_to_rect(
    anchor.bounds(),
    of_view=anchor,
    preferred_edge=@Foundation.NSRectEdge::max_y(),
  )
}

///|
fn AppKitSurface::set_prop(
  self : AppKitSurface,
  node_id : Int32,
  prop : @UiNativeReconciler.NativeProp,
) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  node.props[prop.key()] = prop

  match prop {
    TestId(id_str) => {
      if !node.testid.is_empty() {
        match self.by_testid.get(node.testid) {
          Some(existing) if existing == node_id =>
            self.by_testid.remove(node.testid)
          _ => ()
        }
      }
      node.testid = id_str
      if !id_str.is_empty() {
        self.by_testid[id_str] = node_id
      }
    }
    Tooltip(tip) =>
      if tip.is_empty() {
        node.view.set_tool_tip(None)
      } else {
        node.view.set_tool_tip(Some(@Foundation.NSString::of(tip)))
      }
    Padding(insets) => {
      node.insets = insets
      if (node.kind == Label || node.kind == Paragraph) &&
        (node.last_frame.w > 0.0 || node.last_frame.h > 0.0) {
        layout_text_child(node, node.last_frame.w, node.last_frame.h)
      }
    }
    Align(a) =>
      match node.field {
        Some(tf) if node.kind == Label || node.kind == Paragraph =>
          tf.as_nscontrol().set_alignment(resolve_text_alignment(a))
        _ => ()
      }
    Wrap(w) => {
      node.wrap_mode = w
      if node.kind == Label {
        match node.field {
          Some(tf) =>
            match w {
              Wrap => {
                tf.set_maximum_number_of_lines(0L)
                tf
                .as_nscontrol()
                .set_line_break_mode(
                  @AppKit.NSLineBreakMode::by_word_wrapping(),
                )
              }
              NoWrap => {
                tf.set_maximum_number_of_lines(1L)
                tf
                .as_nscontrol()
                .set_line_break_mode(
                  @AppKit.NSLineBreakMode::by_truncating_tail(),
                )
              }
            }
          None => ()
        }
        if node.last_frame.w > 0.0 || node.last_frame.h > 0.0 {
          layout_text_child(node, node.last_frame.w, node.last_frame.h)
        }
      }
    }
    Width(w) => if node.kind == Popover && w > 0.0 { node.popover_width = w }
    Height(h) => if node.kind == Popover && h > 0.0 { node.popover_height = h }
    Spacing(_)
    | Grow(_)
    | FlexGrow(_)
    | FlexShrink(_)
    | FillCross(_)
    | Justify(_)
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
    Vertical(v) =>
      match node.slider {
        Some(sl) => sl.set_vertical(v)
        None => ()
      }
    Horizontal(h) =>
      if node.kind == Scroll {
        match node.scroll_view {
          Some(sv) => {
            sv.set_has_horizontal_scroller(h)
            sv.set_has_vertical_scroller(!h)
          }
          None => ()
        }
      }
    Surface(tok) =>
      if node.kind != Spacer && node.surface_token != tok {
        node.surface_token = tok
        apply_surface_and_chrome(node)
      }
    CornerRadius(r) =>
      if node.kind != Spacer {
        node.corner_radius = if r > 0.0 { r } else { 0.0 }
        let target = surface_target_view(node)
        target.set_corner_radius(node.corner_radius)
        match node.backdrop_view {
          Some(bv) => bv.set_corner_radius(node.corner_radius)
          None => ()
        }
        match node.border_box {
          Some(bx) => bx.set_corner_radius(node.corner_radius)
          None => ()
        }
      }
    Border(b) =>
      if node.kind != Spacer && node.has_border != b {
        node.has_border = b
        apply_surface_and_chrome(node)
      }
    Variant(v) => {
      node.button_variant = v
      match node.button {
        Some(btn) if node.kind != RowButton && node.kind != Checkbox => {
          configure_button_variant(btn, v, is_menu=node.kind == MenuButton)
          refresh_button_tint(node)
        }
        _ => ()
      }
    }
    TextRole(role) => {
      node.text_role = role
      refresh_text_style(node)
    }
    FontSize(sz) => {
      node.font_size = sz
      if node.kind == Icon {
        ()
      } else if node.kind == Checkbox ||
        node.kind == Button ||
        node.kind == MenuButton ||
        node.kind == Popover {
        match node.button {
          Some(btn) => {
            let eff = if sz > 0.0 { sz } else { 13.0 }
            btn
            .as_nscontrol()
            .set_font(Some(@AppKit.NSFont::system_font_of_size(eff)))
          }
          None => ()
        }
      } else {
        refresh_text_style(node)
      }
    }
    FontWeight(w) => {
      node.font_weight = Some(w)
      refresh_text_style(node)
    }
    Color(c) => {
      node.color = c
      if node.kind == Icon {
        match node.image_view {
          Some(iv) => iv.set_content_tint_color(Some(resolve_color(c)))
          None => ()
        }
      } else if node.kind == Button ||
        node.kind == MenuButton ||
        node.kind == Popover ||
        node.kind == Checkbox {
        refresh_button_tint(node)
      } else {
        refresh_text_style(node)
      }
    }
    Selectable(sel) =>
      match node.field {
        Some(tf) if node.kind == Label || node.kind == Paragraph =>
          tf.set_selectable(sel)
        _ => ()
      }
    Text(txt) =>
      match node.field {
        Some(tf) =>
          if tf.text() != txt {
            tf.set_text(txt)
            if (node.kind == Label || node.kind == Paragraph) &&
              (node.last_frame.w > 0.0 || node.last_frame.h > 0.0) {
              layout_text_child(node, node.last_frame.w, node.last_frame.h)
            }
          }
        None => ()
      }
    Title(t) =>
      if node.kind == Switch {
        match node.field {
          Some(tf) => {
            tf.set_text(t)
            tf.as_nsview().set_hidden(t.is_empty())
            if node.last_frame.w > 0.0 || node.last_frame.h > 0.0 {
              layout_switch_children(node, node.last_frame.w, node.last_frame.h)
            }
          }
          None => ()
        }
      } else {
        match node.button {
          Some(btn) => {
            node.button_title = t
            btn.set_title(t)
            if !node.button_symbol.is_empty() {
              configure_button_symbol(btn, node.button_symbol, !t.is_empty())
              refresh_button_tint(node)
            }
          }
          None => ()
        }
      }
    Value(v) =>
      match node.field {
        Some(tf) if node.kind == TextField || node.kind == SearchField =>
          if !has_active_ime_marked_text(tf) && tf.text() != v {
            node.applying.val = true
            node.last_text_value = v
            tf.set_text(v)
            node.applying.val = false
          }
        Some(tf) => if tf.text() != v { tf.set_text(v) }
        None => ()
      }
    NumValue(v) => {
      match node.slider {
        Some(sl) =>
          if sl.as_nscontrol().double_value() != v {
            node.applying.val = true
            sl.as_nscontrol().set_double_value(v)
            node.applying.val = false
          }
        None => ()
      }
      match node.progress {
        Some(prog) => prog.set_double_value(v)
        None => ()
      }
    }
    Checked(b) => {
      let target_state = if b { 1L } else { 0L }
      if node.kind == Checkbox {
        match node.button {
          Some(btn) =>
            if btn.state() != target_state {
              node.applying.val = true
              btn.set_state(target_state)
              node.applying.val = false
            }
          None => ()
        }
      } else if node.kind == Switch {
        match node.switch_ {
          Some(sw) =>
            if sw.state() != target_state {
              node.applying.val = true
              sw.set_state(target_state)
              node.applying.val = false
            }
          None => ()
        }
      } else if node.kind == RefreshControl {
        match node.progress {
          Some(prog) => {
            prog.as_nsview().set_hidden(!b)
            if b {
              prog.start_animation()
            } else {
              prog.stop_animation()
            }
          }
          None => ()
        }
      }
    }
    Selected(sel_id) => {
      node.selected_id = sel_id
      match node.segmented {
        Some(seg) => sync_segmented_selection(node, seg)
        None => ()
      }
    }
    Min(v) => {
      node.slider_min = v
      match node.slider {
        Some(sl) => sl.set_min_value(v)
        None => ()
      }
      match node.progress {
        Some(prog) => prog.set_min_value(v)
        None => ()
      }
    }
    Max(v) => {
      node.slider_max = v
      match node.slider {
        Some(sl) => sl.set_max_value(v)
        None => ()
      }
      match node.progress {
        Some(prog) => prog.set_max_value(v)
        None => ()
      }
    }
    Step(s) => {
      node.slider_step = s
      match node.slider {
        Some(sl) => if s > 0.0 { sl.set_alt_increment_value(s) }
        None => ()
      }
    }
    Indeterminate(ind) =>
      match node.progress {
        Some(prog) => {
          prog.set_indeterminate(ind)
          if ind {
            prog.start_animation()
          } else {
            prog.stop_animation()
          }
        }
        None => ()
      }
    Placeholder(ph) =>
      match node.field {
        Some(tf) =>
          tf.set_placeholder_string(
            if ph.is_empty() {
              None
            } else {
              Some(@Foundation.NSString::of(ph))
            },
          )
        None => ()
      }
    Symbol(sym) => {
      match node.image_view {
        Some(iv) =>
          if sym.is_empty() {
            iv.set_image(None)
          } else {
            match @AppKit.NSImage::image_with_system_symbol_name(sym) {
              Some(img) => {
                img.set_template(true)
                iv.set_image(Some(img))
                iv.set_content_tint_color(Some(resolve_color(node.color)))
              }
              None => iv.set_image(None)
            }
          }
        None => ()
      }
      match node.button {
        Some(btn) if node.kind != RowButton && node.kind != Checkbox => {
          node.button_symbol = sym
          configure_button_symbol(btn, sym, !node.button_title.is_empty())
          refresh_button_tint(node)
        }
        _ => ()
      }
    }
    Items(pairs) => {
      node.items = pairs
      match node.segmented {
        Some(seg) => {
          node.applying.val = true
          seg.set_segment_count(pairs.length().to_int64())
          for i in 0..<pairs.length() {
            seg.set_label(pairs[i].1, for_segment=i.to_int64())
          }
          node.applying.val = false
          sync_segmented_selection(node, seg)
        }
        None => ()
      }
    }
    Open(is_open) =>
      match node.popover {
        Some(pop) => {
          node.want_open = is_open
          if !is_open && pop.is_shown() {
            node.applying.val = true
            pop.perform_close()
            if pop.is_shown() {
              pop.close()
            }
            node.applying.val = false
          }
        }
        None => ()
      }
    Disabled(d) => {
      let enabled = !d
      match node.button {
        Some(btn) => btn.as_nscontrol().set_enabled(enabled)
        None => ()
      }
      match node.switch_ {
        Some(sw) => sw.as_nscontrol().set_enabled(enabled)
        None => ()
      }
      match node.segmented {
        Some(seg) => seg.as_nscontrol().set_enabled(enabled)
        None => ()
      }
      match node.slider {
        Some(sl) => sl.as_nscontrol().set_enabled(enabled)
        None => ()
      }
      match node.field {
        Some(tf) if node.kind == TextField || node.kind == SearchField =>
          tf.as_nscontrol().set_enabled(enabled)
        _ => ()
      }
      if node.kind == RowButton {
        node.view.set_alpha_value(if d { 0.5 } else { node.opacity })
      }
    }
    Opacity(op) => {
      let clamped = if op < 0.0 { 0.0 } else if op > 1.0 { 1.0 } else { op }
      node.opacity = clamped
      node.view.set_alpha_value(clamped)
    }
    TranslateX(tx) => {
      node.translate_x = tx
      apply_transformed_frame(node)
    }
    TranslateY(ty) => {
      node.translate_y = ty
      apply_transformed_frame(node)
    }
    ScaleX(sx) => {
      node.scale_x = sx
      apply_transformed_frame(node)
    }
    ScaleY(sy) => {
      node.scale_y = sy
      apply_transformed_frame(node)
    }
    ImageSource(src) =>
      match node.image_view {
        Some(iv) => {
          let loaded : @AppKit.NSImage? = match src {
            FilePath(path) =>
              if path.is_empty() {
                None
              } else {
                let url = @Foundation.NSURL::file_url_with_path(path)
                @AppKit.NSImage::new_with_contents_of_url(url)
              }
            RawBytes(data) =>
              if data.length() == 0 {
                None
              } else {
                @AppKit.NSImage::from_bytes(data)
              }
            Symbol(sym) =>
              if sym.is_empty() {
                None
              } else {
                match @AppKit.NSImage::image_with_system_symbol_name(sym) {
                  Some(img) => {
                    img.set_template(true)
                    Some(img)
                  }
                  None => None
                }
              }
          }
          match loaded {
            Some(img) => {
              let sz = img.size()
              node.image_intrinsic_w = sz.width
              node.image_intrinsic_h = sz.height
              iv.set_image(Some(img))
              if node.color != Primary {
                iv.set_content_tint_color(Some(resolve_color(node.color)))
              }
            }
            None => {
              node.image_intrinsic_w = 0.0
              node.image_intrinsic_h = 0.0
              iv.set_image(None)
            }
          }
        }
        None => ()
      }
    ImageFit(fit) =>
      match node.image_view {
        Some(iv) => {
          let scaling = match fit {
            Contain => @AppKit.NSImageScaling::scale_proportionally_up_or_down()
            Cover => @AppKit.NSImageScaling::scale_proportionally_up_or_down()
            Fill => @AppKit.NSImageScaling::scale_axes_independently()
            Center => @AppKit.NSImageScaling::scale_none()
          }
          iv.set_image_scaling(scaling)
        }
        None => ()
      }
    HoverEnabled(en) => {
      node.hover_enabled = en
      self.sync_hover_tracking(node)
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
fn rgba_to_nscolor(c : @TailwindTokens.RgbaColor) -> @AppKit.NSColor {
  @AppKit.NSColor::color_with_srgb_red(
    c.r().to_double() / 255.0,
    green=c.g().to_double() / 255.0,
    blue=c.b().to_double() / 255.0,
    alpha=c.a().to_double() / 255.0,
  )
}

///|
fn map_ns_control_size(sz : @FabricStyle.ControlSize) -> @AppKit.NSControlSize {
  match sz {
    Mini => @AppKit.NSControlSize::mini()
    Small => @AppKit.NSControlSize::small()
    Regular => @AppKit.NSControlSize::regular()
    Large => @AppKit.NSControlSize::large()
  }
}

///|
fn appkit_weight_from_css(w : Int32) -> Double {
  if w >= 700 {
    0.40
  } else if w >= 600 {
    0.30
  } else if w >= 500 {
    0.23
  } else {
    0.0
  }
}

///|
fn appkit_border_from_visuals(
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
fn appkit_resolve_visual_font(
  size : Double,
  weight : Int32,
  family : String?,
  italic : Bool,
) -> @AppKit.NSFont {
  let font_sz = if size > 0.0 { size } else { 13.0 }
  let fw = appkit_weight_from_css(weight)
  let base = match family {
    Some("mono") | Some("monospace") =>
      @AppKit.NSFont::monospaced_system_font_of_size(font_sz, weight=fw)
    Some(fam) if fam != "" && fam != "sans" && fam != "system" =>
      @AppKit.NSFont::font_with_name_size(fam, font_sz).unwrap_or(
        if fw == 0.0 {
          @AppKit.NSFont::system_font_of_size(font_sz)
        } else {
          @AppKit.NSFont::system_font_of_size_weight(font_sz, fw)
        },
      )
    _ =>
      if fw == 0.0 {
        @AppKit.NSFont::system_font_of_size(font_sz)
      } else {
        @AppKit.NSFont::system_font_of_size_weight(font_sz, fw)
      }
  }
  if !italic {
    return base
  }
  let name = base.font_name()
  if !name.is_empty() {
    match @AppKit.NSFont::font_with_name_size("\{name}-Italic", font_sz) {
      Some(f) => f
      None => base
    }
  } else {
    base
  }
}

///|
fn AppKitSurface::apply_visuals(
  self : AppKitSurface,
  node_id : Int32,
  visuals : @FabricStyle.NodeVisuals,
  _patch : @FabricStyle.VisualPatch,
) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  let target = surface_target_view(node)
  node.view.set_hidden(visuals.view.hidden)
  let op = if visuals.view.opacity < 0.0 {
    0.0
  } else if visuals.view.opacity > 1.0 {
    1.0
  } else {
    visuals.view.opacity
  }
  node.opacity = op
  node.view.set_alpha_value(op)
  let tr = visuals.view.transform
  if node.translate_x != tr.tx ||
    node.translate_y != tr.ty ||
    node.scale_x != tr.sx ||
    node.scale_y != tr.sy {
    node.translate_x = tr.tx
    node.translate_y = tr.ty
    node.scale_x = tr.sx
    node.scale_y = tr.sy
    apply_transformed_frame(node)
  }
  match visuals.chrome_mode {
    Styled => {
      match node.button {
        Some(btn) if node.kind != RowButton && node.kind != Checkbox => {
          btn.set_bordered(false)
          btn.set_bezel_color(None)
        }
        _ => ()
      }
      match node.backdrop_view {
        Some(old_bv) => {
          old_bv.remove_from_superview()
          node.backdrop_view = None
        }
        None => ()
      }
      let bg = visuals.view.background
      target.set_background_rgba(
        bg.r().to_double() / 255.0,
        bg.g().to_double() / 255.0,
        bg.b().to_double() / 255.0,
        bg.a().to_double() / 255.0,
      )
      let rad = match visuals.view.corner_radii {
        Some(cr) => cr.tl.max(0.0)
        None => 0.0
      }
      node.corner_radius = rad
      target.set_corner_radius(rad)
      target.set_clips_to_bounds(
        rad > 0.0 || visuals.view.clips || node.kind == Image,
      )
      match appkit_border_from_visuals(visuals.view.border_sides) {
        Some((bw, bc)) => {
          node.has_border = true
          let bx = match node.border_box {
            Some(existing) => existing
            None => {
              let created = make_passthrough_border_box(rad)
              target.add_subview(created.as_nsview())
              node.border_box = Some(created)
              created
            }
          }
          bx.set_border_width(bw)
          bx.set_border_color(rgba_to_nscolor(bc))
          bx.set_corner_radius(rad)
          bx.as_nsview().set_frame(target.bounds())
        }
        None => {
          node.has_border = false
          match node.border_box {
            Some(bx) => {
              bx.as_nsview().remove_from_superview()
              node.border_box = None
            }
            None => ()
          }
        }
      }
      let ns_font = appkit_resolve_visual_font(
        visuals.text.font_size,
        visuals.text.font_weight,
        visuals.text.font_family,
        visuals.text.italic,
      )
      let has_text_col = visuals.text.color_explicit ||
        visuals.text.color.a() > 0
      match node.field {
        Some(tf) => {
          tf.as_nscontrol().set_font(Some(ns_font))
          if has_text_col {
            tf.set_text_color(Some(rgba_to_nscolor(visuals.text.color)))
          } else {
            tf.set_text_color(Some(resolve_color(node.color)))
          }
          let align = match visuals.text.text_align {
            1 => @AppKit.NSTextAlignment(2L)
            2 => @AppKit.NSTextAlignment(1L)
            3 => @AppKit.NSTextAlignment::justified()
            _ => @AppKit.NSTextAlignment::left()
          }
          tf.as_nscontrol().set_alignment(align)
        }
        None => ()
      }
      match node.button {
        Some(btn) if node.kind != RowButton => {
          btn.as_nscontrol().set_font(Some(ns_font))
          if has_text_col {
            btn.set_content_tint_color(
              Some(rgba_to_nscolor(visuals.text.color)),
            )
          } else {
            btn.set_content_tint_color(None)
          }
        }
        _ => ()
      }
    }
    System(_) => {
      // Suppress conflicting outer box fills & borders so OS controls never get double bezels.
      target.set_background_rgba(0.0, 0.0, 0.0, 0.0)
      node.corner_radius = 0.0
      node.has_border = false
      target.set_corner_radius(0.0)
      target.set_clips_to_bounds(false)
      match node.border_box {
        Some(bx) => {
          bx.as_nsview().remove_from_superview()
          node.border_box = None
        }
        None => ()
      }
      match visuals.system {
        Some(sys) => {
          let cs = map_ns_control_size(sys.control_size)
          let sys_font = appkit_resolve_visual_font(
            sys.font_size,
            sys.font_weight,
            sys.font_family,
            false,
          )
          match node.button {
            Some(btn) => {
              btn.as_nscontrol().set_control_size(cs)
              match sys.kind {
                Button(bezel) if node.kind != Checkbox && node.kind != RowButton => {
                  btn.set_bezel_color(None)
                  match bezel {
                    Borderless => btn.set_bordered(false)
                    Glass => {
                      btn.set_bordered(true)
                      btn.set_bezel_style(@AppKit.NSBezelStyle::glass())
                    }
                    Capsule => {
                      btn.set_bordered(true)
                      btn.set_bezel_style(
                        @AppKit.NSBezelStyle::accessory_bar_action(),
                      )
                    }
                    Toolbar => {
                      btn.set_bordered(true)
                      btn.set_bezel_style(@AppKit.NSBezelStyle::toolbar())
                    }
                    AccentPush => {
                      btn.set_bordered(true)
                      btn.set_bezel_style(@AppKit.NSBezelStyle::push())
                      btn.set_bezel_color(
                        Some(@AppKit.NSColor::control_accent_color()),
                      )
                    }
                    DestructivePush => {
                      btn.set_bordered(true)
                      btn.set_bezel_style(@AppKit.NSBezelStyle::push())
                      btn.set_bezel_color(
                        Some(@AppKit.NSColor::system_red_color()),
                      )
                    }
                    Push => {
                      btn.set_bordered(true)
                      btn.set_bezel_style(@AppKit.NSBezelStyle::push())
                    }
                  }
                  match sys.tint_color {
                    Some(tc) => btn.set_bezel_color(Some(rgba_to_nscolor(tc)))
                    None => ()
                  }
                }
                _ => ()
              }
              btn.as_nscontrol().set_font(Some(sys_font))
              match sys.text_color {
                Some(tc) => btn.set_content_tint_color(Some(rgba_to_nscolor(tc)))
                None => btn.set_content_tint_color(None)
              }
            }
            None => ()
          }
          match node.switch_ {
            Some(sw) => sw.as_nscontrol().set_control_size(cs)
            None => ()
          }
          match node.segmented {
            Some(seg) => seg.as_nscontrol().set_control_size(cs)
            None => ()
          }
          match node.slider {
            Some(sl) => sl.as_nscontrol().set_control_size(cs)
            None => ()
          }
          match node.field {
            Some(tf) => {
              if node.kind == SearchField || node.kind == TextField {
                tf.as_nscontrol().set_control_size(cs)
              }
              if sys.font_size > 0.0 {
                tf.as_nscontrol().set_font(Some(sys_font))
              }
              match sys.text_color {
                Some(tc) => tf.set_text_color(Some(rgba_to_nscolor(tc)))
                None => tf.set_text_color(Some(@AppKit.NSColor::label_color()))
              }
            }
            None => ()
          }
        }
        None => ()
      }
    }
  }
}

///|
fn AppKitSurface::set_listener(
  self : AppKitSurface,
  node_id : Int32,
  listener : ((@UiNativeReconciler.NativeEvent) -> Unit)?,
) -> Unit {
  match self.nodes.get(node_id) {
    Some(node) => node.listener = listener
    None => ()
  }
}

///|
fn AppKitSurface::viewport_size(
  self : AppKitSurface,
) -> (Double, Double, Double) {
  self.sync_root_frame()
  let (w, h) = match self.window.content_view() {
    Some(cv) => {
      let b = cv.bounds()
      (b.size.width, b.size.height)
    }
    None => (1280.0, 800.0)
  }
  let raw_scale = self.window.backing_scale_factor()
  let scale = if raw_scale > 0.0 { raw_scale } else { 1.0 }
  (w, h, scale)
}

///|
fn AppKitSurface::titlebar_safe_insets(
  self : AppKitSurface,
) -> @UiNative.Insets {
  let mask = self.window.style_mask()
  if mask.contains(@AppKit.NSWindowStyleMask::full_size_content_view()) {
    @UiNative.Insets::make(left=76.0)
  } else {
    @UiNative.Insets::zero()
  }
}

///|
fn AppKitSurface::measure_leaf(
  self : AppKitSurface,
  node_id : Int32,
  avail_w : Double?,
  avail_h : Double?,
) -> (Double, Double) {
  guard self.nodes.get(node_id) is Some(node) else { return (0.0, 0.0) }
  let pad_w = node.insets.left + node.insets.right
  let pad_h = node.insets.top + node.insets.bottom
  let aw = avail_w.unwrap_or(10000.0)
  let ah = avail_h.unwrap_or(10000.0)
  match node.kind {
    Label | Paragraph =>
      match node.field {
        Some(tf) => {
          let is_wrapping = node.kind == Paragraph || node.wrap_mode == Wrap
          let inner_avail_w = match avail_w {
            Some(v) => (v - pad_w).max(1.0)
            None => 10000.0
          }
          if is_wrapping {
            tf.set_preferred_max_layout_width(
              match avail_w {
                Some(_) => inner_avail_w
                None => 0.0
              },
            )
          } else {
            tf.set_preferred_max_layout_width(0.0)
          }
          let sz = tf
            .as_nscontrol()
            .size_that_fits(@CoreFoundation.CGSize::new(inner_avail_w, 10000.0))
          (sz.width.ceil() + pad_w, sz.height.ceil() + pad_h)
        }
        None => (pad_w, pad_h)
      }
    Icon => {
      let sz = if node.font_size > 0.0 { node.font_size } else { 16.0 }
      (sz + pad_w, sz + pad_h)
    }
    Button | MenuButton | Popover | Checkbox =>
      match node.button {
        Some(btn) => {
          let sz = btn
            .as_nscontrol()
            .size_that_fits(@CoreFoundation.CGSize::new(aw, ah))
          let w = if sz.width > 0.0 { sz.width.ceil() } else { 24.0 }
          let h = if sz.height > 0.0 { sz.height.ceil() } else { 22.0 }
          (w, h)
        }
        None => (24.0, 22.0)
      }
    Switch =>
      match node.switch_ {
        Some(sw) => {
          let (sw_w, sw_h, tf_w, tf_h, has_title) = measure_switch_parts(
            sw,
            node.field,
          )
          if has_title {
            (sw_w + 8.0 + tf_w, sw_h.max(tf_h))
          } else {
            (sw_w, sw_h)
          }
        }
        None => (38.0, 22.0)
      }
    Segmented =>
      match node.segmented {
        Some(seg) => {
          let sz = seg
            .as_nscontrol()
            .size_that_fits(@CoreFoundation.CGSize::new(aw, ah))
          let w = if sz.width > 0.0 { sz.width.ceil() } else { 80.0 }
          let h = if sz.height > 0.0 { sz.height.ceil() } else { 24.0 }
          (w, h)
        }
        None => (80.0, 24.0)
      }
    SearchField | TextField =>
      match node.field {
        Some(tf) => {
          let sz = tf
            .as_nscontrol()
            .size_that_fits(@CoreFoundation.CGSize::new(aw, ah))
          let min_w = match avail_w {
            Some(v) => 120.0.min(v)
            None => 120.0
          }
          let w = sz.width.ceil().max(min_w)
          let h = sz.height.ceil().max(22.0)
          (w, h)
        }
        None => (120.0, 22.0)
      }
    Slider =>
      match node.slider {
        Some(sl) => {
          let sz = sl
            .as_nscontrol()
            .size_that_fits(@CoreFoundation.CGSize::new(aw, ah))
          let min_w = match avail_w {
            Some(v) => 120.0.min(v)
            None => 120.0
          }
          let w = sz.width.ceil().max(min_w)
          let h = sz.height.ceil().max(20.0)
          (w, h)
        }
        None => (120.0, 20.0)
      }
    Progress =>
      match node.progress {
        Some(prog) => {
          let isz = prog.as_nsview().intrinsic_content_size()
          let raw_w = if isz.width > 0.0 { isz.width.ceil() } else { 120.0 }
          let w = match avail_w {
            Some(v) => raw_w.min(v)
            None => raw_w
          }
          let h = if isz.height > 0.0 { isz.height.ceil() } else { 16.0 }
          (w, h)
        }
        None => (120.0, 16.0)
      }
    Image => {
      let w = if node.image_intrinsic_w > 0.0 {
        node.image_intrinsic_w.ceil()
      } else {
        64.0
      }
      let h = if node.image_intrinsic_h > 0.0 {
        node.image_intrinsic_h.ceil()
      } else {
        64.0
      }
      (w, h)
    }
    RefreshControl =>
      match node.props.get("checked") {
        Some(Checked(true)) => (avail_w.unwrap_or(140.0), 36.0)
        _ => (0.0, 0.0)
      }
    _ => (0.0, 0.0)
  }
}

///|
fn apply_transformed_frame(node : AppKitNode) -> Unit {
  let f = node.last_frame
  let sx = if node.scale_x > 0.0 { node.scale_x } else { 1.0 }
  let sy = if node.scale_y > 0.0 { node.scale_y } else { 1.0 }
  let w = f.w * sx
  let h = f.h * sy
  let x = f.x + node.translate_x + (f.w - w) * 0.5
  let y = f.y + node.translate_y + (f.h - h) * 0.5
  node.view.set_frame(@CoreFoundation.CGRect::new(x, y, w, h))
}

///|
fn AppKitSurface::set_frame(
  self : AppKitSurface,
  node_id : Int32,
  x : Double,
  y : Double,
  w : Double,
  h : Double,
) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  node.last_frame = @Taffy.Rect::new(x~, y~, w~, h~)
  apply_transformed_frame(node)
  if node.kind != Popover {
    match node.backdrop_view {
      Some(bv) => bv.set_frame(@CoreFoundation.CGRect::new(0.0, 0.0, w, h))
      None => ()
    }
    match node.border_box {
      Some(bx) =>
        bx.as_nsview().set_frame(@CoreFoundation.CGRect::new(0.0, 0.0, w, h))
      None => ()
    }
  }
  if node.kind == RowButton {
    match node.button {
      Some(hit) =>
        hit.as_nsview().set_frame(@CoreFoundation.CGRect::new(0.0, 0.0, w, h))
      None => ()
    }
  } else if node.kind == Label || node.kind == Paragraph {
    layout_text_child(node, w, h)
  } else if node.kind == Switch {
    layout_switch_children(node, w, h)
  }
}

///|
fn AppKitSurface::set_scroll_content_size(
  self : AppKitSurface,
  node_id : Int32,
  doc_w : Double,
  doc_h : Double,
) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  if node.kind != Scroll {
    return
  }
  node.content_view.set_frame(
    @CoreFoundation.CGRect::new(0.0, 0.0, doc_w, doc_h),
  )
}

///|
fn AppKitSurface::set_scroll_offset(
  self : AppKitSurface,
  node_id : Int32,
  x : Double,
  y : Double,
) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  if node.kind != Scroll {
    return
  }
  guard node.scroll_view is Some(sv) else { return }
  guard node.clip_view is Some(clip) else { return }
  let cur = clip.as_nsview().bounds().origin
  let scale = self.window.backing_scale_factor().max(1.0)
  let same_x = (cur.x * scale).round() == (x * scale).round()
  let same_y = (cur.y * scale).round() == (y * scale).round()
  if same_x && same_y {
    return
  }
  node.applying.val = true
  clip.scroll_to_point(@CoreFoundation.CGPoint::new(x, y))
  sv.reflect_scrolled_clip_view(clip)
  node.applying.val = false
}

///|
fn AppKitSurface::bring_to_front(
  self : AppKitSurface,
  parent_id : Int32,
  child_id : Int32,
) -> Unit {
  guard self.nodes.get(parent_id) is Some(parent) else { return }
  guard self.nodes.get(child_id) is Some(child) else { return }
  // Re-adding a subview to FlippedContainerView raises it to the front z-order for pinned sticky headers.
  parent.content_view.add_subview(child.view)
}

///|
fn AppKitSurface::set_popover_frame(
  self : AppKitSurface,
  node_id : Int32,
  pop_w : Double,
  pop_h : Double,
) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  if node.kind != Popover {
    return
  }
  let w = if pop_w > 0.0 { pop_w } else { 1.0 }
  let h = if pop_h > 0.0 { pop_h } else { 1.0 }
  node.popover_width = w
  node.popover_height = h
  node.content_view.set_frame(@CoreFoundation.CGRect::new(0.0, 0.0, w, h))
  match node.backdrop_view {
    Some(bv) => bv.set_frame(@CoreFoundation.CGRect::new(0.0, 0.0, w, h))
    None => ()
  }
  match node.border_box {
    Some(bx) =>
      bx.as_nsview().set_frame(@CoreFoundation.CGRect::new(0.0, 0.0, w, h))
    None => ()
  }
  match node.popover {
    Some(pop) => pop.set_content_size(@CoreFoundation.CGSize::new(w, h))
    None => ()
  }
}

///|
fn focusable_responder(node : AppKitNode) -> @AppKit.NSResponder {
  match node.field {
    Some(tf) if node.kind == TextField || node.kind == SearchField =>
      tf.as_nsresponder()
    _ =>
      match node.button {
        Some(btn) => btn.as_nsresponder()
        None =>
          match node.switch_ {
            Some(sw) => sw.as_nsresponder()
            None =>
              match node.segmented {
                Some(seg) => seg.as_nsresponder()
                None =>
                  match node.slider {
                    Some(sl) => sl.as_nsresponder()
                    None => node.view.as_nsresponder()
                  }
              }
          }
      }
  }
}

///|
fn AppKitSurface::set_window_title(
  self : AppKitSurface,
  title : String,
) -> Unit {
  self.window_title = title
  if !title.is_empty() {
    self.window.set_title(title)
  }
}

///|
fn AppKitSurface::run_host_effect(
  self : AppKitSurface,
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
      ignore(@AppKit.set_clipboard_text(arg))
      "ok"
    }
    "native_focus" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) => {
              let ok = self.window.make_first_responder(
                Some(focusable_responder(node)),
              )
              if ok {
                match self.focused_node {
                  Some(prev) if prev != id => self.emit_event(prev, Focus(false))
                  _ => ()
                }
                self.focused_node = Some(id)
                self.emit_event(id, Focus(true))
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
          if self.focused_node == Some(id) {
            ignore(self.window.make_first_responder(None))
            self.focused_node = None
            self.emit_event(id, Focus(false))
            "true"
          } else {
            match self.nodes.get(id) {
              Some(node) =>
                match self.window.first_responder() {
                  Some(fr) if fr == focusable_responder(node) => {
                    ignore(self.window.make_first_responder(None))
                    self.focused_node = None
                    self.emit_event(id, Focus(false))
                    "true"
                  }
                  _ => "false"
                }
              None => "false"
            }
          }
        None => "false"
      }
    "set_selection" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) =>
              match node.field {
                Some(tf) => {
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
                        ignore(
                          self.window.make_first_responder(
                            Some(focusable_responder(node)),
                          ),
                        )
                        match tf.as_nscontrol().current_editor() {
                          Some(editor) => {
                            editor.set_selected_range(
                              @Foundation.NSRange::new(
                                start.to_uint64(),
                                (end - start).to_uint64(),
                              ),
                            )
                            "true"
                          }
                          None => "true"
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
        None => "false"
      }
    "clear_text" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) =>
              match node.field {
                Some(tf) => {
                  node.applying.val = true
                  node.last_text_value = ""
                  tf.set_text("")
                  node.applying.val = false
                  self.emit_event(id, Edit(""))
                  "true"
                }
                None => "false"
              }
            None => "false"
          }
        None => "false"
      }
    "dismiss_keyboard" => {
      ignore(self.window.make_first_responder(None))
      self.focused_node = None
      "true"
    }
    "open_url" =>
      if arg.is_empty() {
        "false"
      } else {
        match @Foundation.NSURL::url_with_string(arg) {
          Some(url) =>
            if @AppKit.NSWorkspace::shared_workspace().open_url(url) {
              "true"
            } else {
              "false"
            }
          None => "false"
        }
      }
    "native_share" => {
      self.last_shared = arg
      match self.share_handler {
        Some(cb) => if cb(arg) { "true" } else { "false" }
        None => {
          let ns_str = @Foundation.NSString::of(arg)
          let items = @Foundation.NSArray::array_with_object(
            ns_str.as_nsobject(),
          )
          let picker = @AppKit.NSSharingServicePicker::alloc().init_with_items(
            items,
          )
          match self.window.content_view() {
            Some(cv) => {
              let b = cv.bounds()
              picker.show_relative_to_rect(
                @CoreFoundation.CGRect::new(
                  b.size.width * 0.5,
                  b.size.height * 0.5,
                  1.0,
                  1.0,
                ),
                of_view=cv,
                preferred_edge=@Foundation.NSRectEdge::min_y(),
              )
              "true"
            }
            None => "false"
          }
        }
      }
    }
    "native_vibrate" => {
      self.vibrate_count += 1
      let ok = @AppKit.perform_haptic(arg)
      if !ok {
        @AppKit.perform_generic_haptic()
      }
      "true"
    }
    "status_bar_style" => "true"
    "accessibility_announce" => "true"
    "back_exit" => "true"
    _ => ""
  }
}

///|
fn AppKitSurface::schedule_frame(
  self : AppKitSurface,
  frame_cb : () -> Unit,
) -> Unit {
  if self.closed {
    return
  }
  match self.frame_timer {
    Some(old) => old.invalidate()
    None => ()
  }
  let timer = @Foundation.NSTimer::scheduled_timer_with_time_interval_repeats(
    0.0166667,
    false,
    block=fn(_t) {
      self.frame_timer = None
      if !self.closed {
        frame_cb()
      }
    },
  )
  self.frame_timer = Some(timer)
  @Foundation.NSRunLoop::main_run_loop().add_timer(
    timer,
    for_mode="kCFRunLoopCommonModes",
  )
}

///|
fn AppKitSurface::schedule_flush(
  self : AppKitSurface,
  flush_cb : () -> Unit,
) -> Unit {
  if self.closed {
    return
  }
  match self.flush_timer {
    Some(old) => old.invalidate()
    None => ()
  }
  let timer = @Foundation.NSTimer::scheduled_timer_with_time_interval_repeats(
    0.0,
    false,
    block=fn(_t) {
      self.flush_timer = None
      if !self.closed {
        flush_cb()
      }
    },
  )
  self.flush_timer = Some(timer)
  @Foundation.NSRunLoop::main_run_loop().add_timer(
    timer,
    for_mode="kCFRunLoopCommonModes",
  )
}

///|
fn AppKitSurface::commit(self : AppKitSurface) -> Unit {
  if self.closed {
    return
  }
  // Open any popovers requested open after layout_popover_subpass has sized them.
  for _, node in self.nodes {
    if node.kind == Popover && node.want_open {
      try_open_popover(node)
    }
  }
}

fn AppKitSurface::attach_field_focus_notifications(
  self : AppKitSurface,
  id : Int32,
  node : AppKitNode,
  tf : @AppKit.NSTextField,
) -> Unit {
  match @AppKit.ns_control_text_did_begin_editing_notification() {
    Some(name) =>
      node.subs.push(
        @Foundation.NSNotificationCenter::default_center().on_notification(
          name,
          object=tf.as_nsobject(),
          fn(_) {
            if self.focused_node != Some(id) {
              match self.focused_node {
                Some(prev) => self.emit_event(prev, Focus(false))
                None => ()
              }
              self.focused_node = Some(id)
              self.emit_event(id, Focus(true))
            }
          },
        ),
      )
    None => ()
  }
  match @AppKit.ns_control_text_did_end_editing_notification() {
    Some(name) =>
      node.subs.push(
        @Foundation.NSNotificationCenter::default_center().on_notification(
          name,
          object=tf.as_nsobject(),
          fn(_) {
            if self.focused_node == Some(id) {
              self.focused_node = None
              self.emit_event(id, Focus(false))
            }
          },
        ),
      )
    None => ()
  }
}

///|
fn AppKitSurface::sync_hover_tracking(
  self : AppKitSurface,
  node : AppKitNode,
) -> Unit {
  let want = node.hover_enabled ||
    (node.tracked_states & @UiNativeReconciler.TRACKED_STATE_HOVERED) != 0U
  if !want {
    match node.hover_sub {
      Some(sub) => {
        sub.cancel()
        node.hover_sub = None
      }
      None => ()
    }
    return
  }
  if node.hover_sub is Some(_) {
    return
  }
  let node_id = node.id
  let sub = node.view.on_mouse_tracking(
    on_entered=fn(_) { self.emit_event(node_id, Hover(true)) },
    on_exited=fn(_) { self.emit_event(node_id, Hover(false)) },
  )
  node.hover_sub = Some(sub)
}

///|
fn AppKitSurface::set_tracked_states(
  self : AppKitSurface,
  node_id : Int32,
  mask : UInt32,
) -> Unit {
  match self.nodes.get(node_id) {
    Some(node) =>
      if node.tracked_states != mask {
        node.tracked_states = mask
        self.sync_hover_tracking(node)
      }
    None => ()
  }
}

///|
/// Build the `HostOps[Int32]` capability table connecting `UiNativeReconciler` to `self`.
pub fn AppKitSurface::host_ops(
  self : AppKitSurface,
) -> @UiNativeReconciler.HostOps[Int32] {
  @UiNativeReconciler.HostOps::make(
    root_node=fn() { 0 },
    create_node=fn(kind) { self.create_node(kind) },
    insert_before=fn(parent, child, before) {
      self.insert_before(parent, child, before)
    },
    detach_node=fn(id) { self.detach_node(id) },
    destroy_node=fn(id) { self.destroy_node(id) },
    set_prop=fn(id, prop) { self.set_prop(id, prop) },
    set_listener=fn(id, listener) { self.set_listener(id, listener) },
    run_host_effect=fn(kind, target, arg) {
      self.run_host_effect(kind, target, arg)
    },
    set_window_title=fn(title) { self.set_window_title(title) },
    schedule_flush=fn(cb) { self.schedule_flush(cb) },
    schedule_frame=fn(cb) { self.schedule_frame(cb) },
    commit=fn() { self.commit() },
    engine_layout=true,
    viewport_size=fn() { self.viewport_size() },
    titlebar_safe_insets=fn() { self.titlebar_safe_insets() },
    measure_leaf=fn(id, avail_w, avail_h) {
      self.measure_leaf(id, avail_w, avail_h)
    },
    set_frame=fn(id, x, y, w, h) { self.set_frame(id, x, y, w, h) },
    set_scroll_content_size=fn(id, doc_w, doc_h) {
      self.set_scroll_content_size(id, doc_w, doc_h)
    },
    set_scroll_offset=fn(id, x, y) { self.set_scroll_offset(id, x, y) },
    bring_to_front=fn(parent_id, child_id) {
      self.bring_to_front(parent_id, child_id)
    },
    set_popover_frame=fn(id, pop_w, pop_h) {
      self.set_popover_frame(id, pop_w, pop_h)
    },
    apply_visuals=fn(id, vis, patch) { self.apply_visuals(id, vis, patch) },
    set_tracked_states=fn(id, mask) { self.set_tracked_states(id, mask) },
    custom_views=self.custom_views,
  )
}

///|
/// Look up the live host node id registered under `testid`.
pub fn AppKitSurface::node_by_testid(
  self : AppKitSurface,
  testid : String,
) -> Int32? {
  self.by_testid.get(testid)
}

///|
/// Return the underlying `NSView` for `node_id`, if it exists.
pub fn AppKitSurface::view_of(
  self : AppKitSurface,
  node_id : Int32,
) -> @AppKit.NSView? {
  match self.nodes.get(node_id) {
    Some(n) => Some(n.view)
    None => None
  }
}

///|
/// Return the live native frame (`@Taffy.Rect`) of the widget identified by `testid`.
pub fn AppKitSurface::frame_by_testid(
  self : AppKitSurface,
  testid : String,
) -> @Taffy.Rect? {
  match self.by_testid.get(testid) {
    Some(id) =>
      match self.nodes.get(id) {
        Some(node) => {
          let fr = node.view.frame()
          Some(
            @Taffy.Rect::new(
              x=fr.origin.x,
              y=fr.origin.y,
              w=fr.size.width,
              h=fr.size.height,
            ),
          )
        }
        None => None
      }
    None => None
  }
}

///|
/// Return the live native text/title string of the widget identified by `testid`.
pub fn AppKitSurface::text_by_testid(
  self : AppKitSurface,
  testid : String,
) -> String? {
  match self.by_testid.get(testid) {
    Some(id) =>
      match self.nodes.get(id) {
        Some(node) =>
          match node.field {
            Some(tf) => Some(tf.text())
            None =>
              match node.button {
                Some(btn) => Some(btn.title())
                None => None
              }
          }
        None => None
      }
    None => None
  }
}

///|
/// Programmatically scroll a `Scroll` view identified by `testid` to `(x, y)`
/// and emit its `NativeEvent::Scroll`.
pub fn AppKitSurface::scroll_testid(
  self : AppKitSurface,
  testid : String,
  x : Double,
  y : Double,
) -> Bool {
  guard self.by_testid.get(testid) is Some(id) else { return false }
  guard self.nodes.get(id) is Some(node) else { return false }
  if node.kind != Scroll {
    return false
  }
  guard node.scroll_view is Some(sv) else { return false }
  guard node.clip_view is Some(clip) else { return false }
  node.applying.val = true
  clip.scroll_to_point(@CoreFoundation.CGPoint::new(x, y))
  sv.reflect_scrolled_clip_view(clip)
  node.applying.val = false
  let b = clip.as_nsview().bounds()
  self.emit_event(id, Scroll(b.origin.x, b.origin.y))
  true
}

///|
/// Programmatically click the button/row/checkbox/popover trigger identified by `testid`.
pub fn AppKitSurface::click_testid(
  self : AppKitSurface,
  testid : String,
) -> Bool {
  guard self.by_testid.get(testid) is Some(id) else { return false }
  guard self.nodes.get(id) is Some(node) else { return false }
  match node.button {
    Some(btn) => {
      if !btn.as_nscontrol().is_enabled() {
        return false
      }
      if node.kind == MenuButton {
        // Avoid blocking the run loop with a modal NSMenu popup in automated clicks.
        return false
      }
      btn.as_nscontrol().perform_click()
      true
    }
    None => false
  }
}

///|
/// Programmatically edit a `TextField` or `SearchField` identified by `testid`.
pub fn AppKitSurface::edit_testid(
  self : AppKitSurface,
  testid : String,
  value : String,
) -> Bool {
  guard self.by_testid.get(testid) is Some(id) else { return false }
  guard self.nodes.get(id) is Some(node) else { return false }
  if node.kind != TextField && node.kind != SearchField {
    return false
  }
  guard node.field is Some(tf) else { return false }
  if !tf.as_nscontrol().is_enabled() {
    return false
  }
  node.applying.val = true
  node.last_text_value = value
  tf.set_text(value)
  node.applying.val = false
  self.emit_event(id, Edit(value))
  true
}

///|
/// Programmatically toggle a `Checkbox` or `Switch` identified by `testid` to `checked`.
pub fn AppKitSurface::toggle_testid(
  self : AppKitSurface,
  testid : String,
  checked : Bool,
) -> Bool {
  guard self.by_testid.get(testid) is Some(id) else { return false }
  guard self.nodes.get(id) is Some(node) else { return false }
  let target_state = if checked { 1L } else { 0L }
  if node.kind == Checkbox {
    guard node.button is Some(btn) else { return false }
    if !btn.as_nscontrol().is_enabled() {
      return false
    }
    node.applying.val = true
    btn.set_state(target_state)
    node.applying.val = false
    self.emit_event(id, ChangeBool(checked))
    true
  } else if node.kind == Switch {
    guard node.switch_ is Some(sw) else { return false }
    if !sw.as_nscontrol().is_enabled() {
      return false
    }
    node.applying.val = true
    sw.set_state(target_state)
    node.applying.val = false
    self.emit_event(id, ChangeBool(checked))
    true
  } else {
    false
  }
}

///|
/// Programmatically select `item_id` on a `Segmented` or `MenuButton` identified by `testid`.
pub fn AppKitSurface::select_testid(
  self : AppKitSurface,
  testid : String,
  item_id : String,
) -> Bool {
  guard self.by_testid.get(testid) is Some(id) else { return false }
  guard self.nodes.get(id) is Some(node) else { return false }
  if node.kind == Segmented {
    guard node.segmented is Some(seg) else { return false }
    if !seg.as_nscontrol().is_enabled() {
      return false
    }
    let mut found = -1L
    for i in 0..<node.items.length() {
      if node.items[i].0 == item_id {
        found = i.to_int64()
        break
      }
    }
    if found < 0L {
      return false
    }
    node.applying.val = true
    seg.set_selected_segment(found)
    node.selected_id = item_id
    node.applying.val = false
    self.emit_event(id, ChangeStr(item_id))
    true
  } else if node.kind == MenuButton {
    match node.button {
      Some(btn) if !btn.as_nscontrol().is_enabled() => return false
      _ => ()
    }
    let mut exists = false
    for pair in node.items {
      if pair.0 == item_id {
        exists = true
        break
      }
    }
    if !exists {
      return false
    }
    self.emit_event(id, ChangeStr(item_id))
    true
  } else {
    false
  }
}

///|
/// Programmatically dismiss an open `Popover` identified by `testid`.
pub fn AppKitSurface::dismiss_testid(
  self : AppKitSurface,
  testid : String,
) -> Bool {
  guard self.by_testid.get(testid) is Some(id) else { return false }
  guard self.nodes.get(id) is Some(node) else { return false }
  if node.kind != Popover {
    return false
  }
  guard node.popover is Some(pop) else { return false }
  node.want_open = false
  if pop.is_shown() {
    node.applying.val = true
    pop.close()
    node.applying.val = false
  }
  self.emit_event(id, Dismiss)
  true
}

///|
/// Programmatically move a `Slider` identified by `testid` to `value`.
pub fn AppKitSurface::set_num_testid(
  self : AppKitSurface,
  testid : String,
  value : Double,
) -> Bool {
  guard self.by_testid.get(testid) is Some(id) else { return false }
  guard self.nodes.get(id) is Some(node) else { return false }
  guard node.slider is Some(sl) else { return false }
  if !sl.as_nscontrol().is_enabled() {
    return false
  }
  let val = snap_slider_value(
    value,
    node.slider_min,
    node.slider_max,
    node.slider_step,
  )
  node.applying.val = true
  sl.as_nscontrol().set_double_value(val)
  node.applying.val = false
  self.emit_event(id, ChangeNum(val))
  true
}

///|
/// Programmatically deliver a `KeyDown(key)` event to the widget identified by `testid`.
pub fn AppKitSurface::press_key_testid(
  self : AppKitSurface,
  testid : String,
  key : String,
) -> Bool {
  guard self.by_testid.get(testid) is Some(id) else { return false }
  guard self.nodes.get(id) is Some(_) else { return false }
  self.emit_event(id, KeyDown(key))
  true
}

///|
fn prop_to_json(prop : @UiNativeReconciler.NativeProp) -> @json.Json {
  match prop {
    Padding(ins) =>
      @json.Json::object(
        Map([
          ("top", @json.Json::number(ins.top)),
          ("right", @json.Json::number(ins.right)),
          ("bottom", @json.Json::number(ins.bottom)),
          ("left", @json.Json::number(ins.left)),
        ]),
      )
    Spacing(v)
    | FlexGrow(v)
    | FlexShrink(v)
    | Width(v)
    | Height(v)
    | MinWidth(v)
    | MaxWidth(v)
    | MinHeight(v)
    | MaxHeight(v)
    | RowGap(v)
    | ColumnGap(v)
    | CornerRadius(v)
    | FontSize(v)
    | NumValue(v)
    | Min(v)
    | Max(v)
    | Step(v)
    | AnchorWidth(v)
    | Opacity(v)
    | TranslateX(v)
    | TranslateY(v)
    | ScaleX(v)
    | ScaleY(v)
    | PanThreshold(v)
    | PressedOpacity(v)
    | ScrollOffsetX(v)
    | ScrollOffsetY(v) => @json.Json::number(v)
    Grow(b)
    | FillCross(b)
    | TitlebarSafeArea(b)
    | Vertical(b)
    | Horizontal(b)
    | Sticky(b)
    | Border(b)
    | Selectable(b)
    | Checked(b)
    | Indeterminate(b)
    | Open(b)
    | PanEnabled(b)
    | PanCapture(b)
    | PanCancelable(b)
    | HoverEnabled(b)
    | Disabled(b) => @json.Json::boolean(b)
    Align(a) => @json.Json::string(a.to_token())
    Justify(j) => @json.Json::string(j.to_token())
    Wrap(w) => @json.Json::string(w.to_token())
    Surface(s) | PressedSurface(s) | HoverSurface(s) =>
      @json.Json::string(s.to_token())
    TextRole(r) => @json.Json::string(r.to_token())
    FontWeight(w) => @json.Json::string(w.to_token())
    Color(c) => @json.Json::string(c.to_token())
    ImageSource(src) => @json.Json::string(Show::to_string(src))
    ImageFit(fit) => @json.Json::string(fit.to_token())
    PanAxis(a) => @json.Json::string(a.to_token())
    CustomProp(_, v) =>
      match v {
        Str(s) => @json.Json::string(s)
        Bool(b) => @json.Json::boolean(b)
        Num(n) => @json.Json::number(n)
      }
    GridColumns(tracks) | GridRows(tracks) => {
      let arr : Array[@json.Json] = Array(capacity=tracks.length())
      for t in tracks {
        arr.push(@json.Json::string(t.to_token()))
      }
      @json.Json::array(arr)
    }
    Chrome(m) => @json.Json::string(@UiNative.encode_chrome_mode(m))
    ClassName(s)
    | Variant(s)
    | Text(s)
    | Title(s)
    | Value(s)
    | Selected(s)
    | Placeholder(s)
    | Symbol(s)
    | TestId(s)
    | Tooltip(s) => @json.Json::string(s)
    Items(pairs) => {
      let arr : Array[@json.Json] = Array(capacity=pairs.length())
      for p in pairs {
        arr.push(
          @json.Json::array([@json.Json::string(p.0), @json.Json::string(p.1)]),
        )
      }
      @json.Json::array(arr)
    }
  }
}

///|
/// Export a deterministic JSON snapshot of the live AppKit widget tree and host state.
pub fn AppKitSurface::snapshot_json(self : AppKitSurface) -> @json.Json {
  fn node_json(id : Int32) -> @json.Json {
    match self.nodes.get(id) {
      Some(n) => {
        let prop_obj : Map[String, @json.Json] = Map([])
        for k, v in n.props {
          prop_obj[k] = prop_to_json(v)
        }
        let native_obj : Map[String, @json.Json] = Map([])
        let fr = n.view.frame()
        native_obj["frame"] = @json.Json::array([
          @json.Json::number(fr.origin.x),
          @json.Json::number(fr.origin.y),
          @json.Json::number(fr.size.width),
          @json.Json::number(fr.size.height),
        ])
        match n.field {
          Some(tf) => native_obj["text"] = @json.Json::string(tf.text())
          None => ()
        }
        match n.button {
          Some(btn) => {
            native_obj["title"] = @json.Json::string(btn.title())
            if n.kind == Checkbox {
              native_obj["checked"] = @json.Json::boolean(btn.state() == 1L)
            }
          }
          None => ()
        }
        match n.switch_ {
          Some(sw) =>
            native_obj["checked"] = @json.Json::boolean(sw.state() == 1L)
          None => ()
        }
        match n.segmented {
          Some(seg) => {
            let idx = seg.selected_segment().to_int()
            native_obj["selected_index"] = @json.Json::number(idx.to_double())
            if idx >= 0 && idx < n.items.length() {
              native_obj["selected_id"] = @json.Json::string(n.items[idx].0)
            }
          }
          None => ()
        }
        match n.slider {
          Some(sl) =>
            native_obj["double_value"] = @json.Json::number(
              sl.as_nscontrol().double_value(),
            )
          None => ()
        }
        match n.progress {
          Some(prog) => {
            native_obj["double_value"] = @json.Json::number(prog.double_value())
            native_obj["indeterminate"] = @json.Json::boolean(
              prog.is_indeterminate(),
            )
          }
          None => ()
        }
        match n.popover {
          Some(pop) => {
            native_obj["popover_shown"] = @json.Json::boolean(pop.is_shown())
            native_obj["popover_size"] = @json.Json::array([
              @json.Json::number(n.popover_width),
              @json.Json::number(n.popover_height),
            ])
          }
          None => ()
        }
        let kids : Array[@json.Json] = Array(capacity=n.children.length())
        for cid in n.children {
          kids.push(node_json(cid))
        }
        let obj : Map[String, @json.Json] = Map([])
        obj["id"] = @json.Json::number(n.id.to_double())
        obj["kind"] = @json.Json::string(n.kind.tag())
        if !n.testid.is_empty() {
          obj["testid"] = @json.Json::string(n.testid)
        }
        obj["props"] = @json.Json::object(prop_obj)
        obj["native"] = @json.Json::object(native_obj)
        obj["children"] = @json.Json::array(kids)
        @json.Json::object(obj)
      }
      None => @json.Json::null()
    }
  }
  let root_obj : Map[String, @json.Json] = Map([])
  root_obj["window_title"] = @json.Json::string(self.window_title)
  root_obj["clipboard_text"] = @json.Json::string(self.last_clipboard)
  root_obj["node_count"] = @json.Json::number(self.nodes.length().to_double())
  root_obj["focused_node"] = match self.focused_node {
    Some(id) => @json.Json::number(id.to_double())
    None => @json.Json::null()
  }
  root_obj["tree"] = node_json(0)
  @json.Json::object(root_obj)
}

///|
/// Capture the window's live content view directly into a Retina PNG at `path`
/// using in-process AppKit display caching (100% TCC / Screen-Recording free).
pub fn AppKitSurface::capture_window_png(
  self : AppKitSurface,
  path : String,
) -> Bool {
  guard self.window.content_view() is Some(content) else { return false }
  content.layout_subtree_if_needed()
  let bounds = content.bounds()
  if bounds.size.width <= 0.0 || bounds.size.height <= 0.0 {
    return false
  }
  guard content.bitmap_image_rep_for_caching_display_in_rect(bounds)
    is Some(rep) else {
    return false
  }
  content.cache_display_in_rect(bounds, to_bitmap_image_rep=rep)
  guard rep.representation_using_type(
      @AppKit.NSBitmapImageFileType::png(),
      properties=@Foundation.NSDictionary::new(),
    )
    is Some(png_data) else {
    return false
  }
  png_data.write_to_file(path, atomically=true)
}

///|
/// Tear down all live AppKit widgets, cancel subscriptions, and invalidate pending timers.
pub fn AppKitSurface::close(self : AppKitSurface) -> Unit {
  if self.closed {
    return
  }
  self.closed = true
  match self.flush_timer {
    Some(t) => {
      t.invalidate()
      self.flush_timer = None
    }
    None => ()
  }
  match self.frame_timer {
    Some(t) => {
      t.invalidate()
      self.frame_timer = None
    }
    None => ()
  }
  for sub in self.window_subs {
    sub.cancel()
  }
  self.window_subs.clear()
  let ids : Array[Int32] = []
  for id, _ in self.nodes {
    if id != 0 {
      ids.push(id)
    }
  }
  for id in ids {
    self.destroy_node(id)
  }
  match self.nodes.get(0) {
    Some(root) => {
      root.children.clear()
      root.view.remove_from_superview()
    }
    None => ()
  }
  self.by_testid.clear()
  self.focused_node = None
}

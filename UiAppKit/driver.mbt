///|
/// Pure-MoonBit macOS AppKit host driver (`AppKitSurface`) implementing
/// `UiNativeReconciler.HostOps[Int32]` across all 21 `NativeKind`s and 38
/// `NativeProp`s, plus E2E inspection helpers and TCC-free Retina PNG capture.

///|
priv struct AppKitNode {
  id : Int32
  kind : @UiNative.NativeKind
  view : @AppKit.NSView
  container_stack : @AppKit.NSStackView?
  scroll_view : @AppKit.NSScrollView?
  clip_view : @AppKit.NSClipView?
  scroll_doc_constraints : Array[@AppKit.NSLayoutConstraint]
  is_zstack : Bool
  mut is_vertical_stack : Bool
  mut fill_cross : Bool
  mut align : @UiNative.Align
  mut insets : @UiNative.Insets
  cross_constraints : Map[Int32, @AppKit.NSLayoutConstraint]
  root_height_constraints : Map[Int32, @AppKit.NSLayoutConstraint]
  z_constraints : Map[Int32, Array[@AppKit.NSLayoutConstraint]]
  label_inset_constraints : Array[@AppKit.NSLayoutConstraint]
  mut width_constraint : @AppKit.NSLayoutConstraint?
  mut height_constraint : @AppKit.NSLayoutConstraint?
  mut min_width_constraint : @AppKit.NSLayoutConstraint?
  mut min_height_constraint : @AppKit.NSLayoutConstraint?
  mut divider_constraint : @AppKit.NSLayoutConstraint?
  mut icon_w_constraint : @AppKit.NSLayoutConstraint?
  mut icon_h_constraint : @AppKit.NSLayoutConstraint?
  field : @AppKit.NSTextField?
  button : @AppKit.NSButton?
  switch_ : @AppKit.NSSwitch?
  image_view : @AppKit.NSImageView?
  segmented : @AppKit.NSSegmentedControl?
  slider : @AppKit.NSSlider?
  progress : @AppKit.NSProgressIndicator?
  popover : @AppKit.NSPopover?
  mut backdrop_view : @AppKit.NSView?
  backdrop_constraints : Array[@AppKit.NSLayoutConstraint]
  mut border_box : @AppKit.NSBox?
  border_constraints : Array[@AppKit.NSLayoutConstraint]
  mut surface_token : @UiNative.SurfaceToken
  mut corner_radius : Double
  mut has_border : Bool
  mut popover_width : Double
  mut popover_height : Double
  mut want_open : Bool
  mut items : Array[(String, String)]
  mut selected_id : String
  mut text_role : @UiNative.TextRole
  mut font_size : Double
  mut font_weight : @UiNative.FontWeight?
  mut color : @UiNative.ColorToken
  mut button_title : String
  mut button_symbol : String
  mut last_text_value : String
  mut slider_min : Double
  mut slider_max : Double
  mut slider_step : Double
  mut parent_id : Int32
  children : Array[Int32]
  mut testid : String
  props : Map[String, @UiNativeReconciler.NativeProp]
  mut listener : ((@UiNativeReconciler.NativeEvent) -> Unit)?
  applying : Ref[Bool]
  subs : Array[@Objc2Runtime.Subscription]
  menu_subs : Array[@Objc2Runtime.Subscription]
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
  priv mut focused_node : Int32?
  priv mut flush_timer : @Foundation.NSTimer?
  priv mut closed : Bool
}

///|
fn make_base_node(
  id : Int32,
  kind : @UiNative.NativeKind,
  view : @AppKit.NSView,
) -> AppKitNode {
  {
    id,
    kind,
    view,
    container_stack: None,
    scroll_view: None,
    clip_view: None,
    scroll_doc_constraints: [],
    is_zstack: false,
    is_vertical_stack: true,
    fill_cross: false,
    align: Start,
    insets: @UiNative.Insets::zero(),
    cross_constraints: Map([]),
    root_height_constraints: Map([]),
    z_constraints: Map([]),
    label_inset_constraints: [],
    width_constraint: None,
    height_constraint: None,
    min_width_constraint: None,
    min_height_constraint: None,
    divider_constraint: None,
    icon_w_constraint: None,
    icon_h_constraint: None,
    field: None,
    button: None,
    switch_: None,
    image_view: None,
    segmented: None,
    slider: None,
    progress: None,
    popover: None,
    backdrop_view: None,
    backdrop_constraints: [],
    border_box: None,
    border_constraints: [],
    surface_token: None,
    corner_radius: 0.0,
    has_border: false,
    popover_width: 290.0,
    popover_height: 200.0,
    want_open: false,
    items: [],
    selected_id: "",
    text_role: Body,
    font_size: 0.0,
    font_weight: None,
    color: Primary,
    button_title: "",
    button_symbol: "",
    last_text_value: "",
    slider_min: 0.0,
    slider_max: 1.0,
    slider_step: 0.0,
    parent_id: -1,
    children: [],
    testid: "",
    props: Map([]),
    listener: None,
    applying: { val: false, },
    subs: [],
    menu_subs: [],
  }
}

///|
/// Create a new `AppKitSurface` attached to `window`'s content view.
pub fn AppKitSurface::new(window : @AppKit.NSWindow) -> AppKitSurface {
  let root_stack = make_stack(true)
  root_stack.set_spacing(0.0)
  let root_view = root_stack.as_nsview()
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
  content.add_subview(root_view)
  ignore(pin_all_edges(root_view, content))

  let root_base = make_base_node(0, Root, root_view)
  let root_node : AppKitNode = {
    ..root_base,
    container_stack: Some(root_stack),
    is_vertical_stack: true,
    fill_cross: true,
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
    focused_node: None,
    flush_timer: None,
    closed: false,
  }
}

///|
/// Return the underlying `NSWindow` managed by `self`.
pub fn AppKitSurface::window(self : AppKitSurface) -> @AppKit.NSWindow {
  self.window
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
fn pin_scroll_doc(node : AppKitNode, horizontal : Bool) -> Unit {
  deactivate_constraints(node.scroll_doc_constraints)
  guard node.container_stack is Some(doc_stack) else { return }
  guard node.clip_view is Some(clip) else { return }
  let dv = doc_stack.as_nsview()
  let cv = clip.as_nsview()
  let c_lead = dv
    .leading_anchor()
    .as_nslayoutanchor()
    .constraint_equal_to_anchor(cv.leading_anchor().as_nslayoutanchor())
  let c_top = dv
    .top_anchor()
    .as_nslayoutanchor()
    .constraint_equal_to_anchor(cv.top_anchor().as_nslayoutanchor())
  let c_cross = if horizontal {
    dv
    .height_anchor()
    .as_nslayoutanchor()
    .constraint_equal_to_anchor(cv.height_anchor().as_nslayoutanchor())
  } else {
    dv
    .width_anchor()
    .as_nslayoutanchor()
    .constraint_equal_to_anchor(cv.width_anchor().as_nslayoutanchor())
  }
  c_lead.set_active(true)
  c_top.set_active(true)
  c_cross.set_active(true)
  node.scroll_doc_constraints.push(c_lead)
  node.scroll_doc_constraints.push(c_top)
  node.scroll_doc_constraints.push(c_cross)
}

///|
fn configure_divider_orientation(node : AppKitNode, vertical : Bool) -> Unit {
  match node.divider_constraint {
    Some(old) => old.set_active(false)
    None => ()
  }
  let c = if vertical {
    node.view.set_content_hugging_priority(
      1000.0,
      for_orientation=@AppKit.NSLayoutConstraintOrientation::horizontal(),
    )
    node.view.set_content_hugging_priority(
      1.0,
      for_orientation=@AppKit.NSLayoutConstraintOrientation::vertical(),
    )
    node.view.width_anchor().constraint_equal_to_constant(1.0)
  } else {
    node.view.set_content_hugging_priority(
      1.0,
      for_orientation=@AppKit.NSLayoutConstraintOrientation::horizontal(),
    )
    node.view.set_content_hugging_priority(
      1000.0,
      for_orientation=@AppKit.NSLayoutConstraintOrientation::vertical(),
    )
    node.view.height_anchor().constraint_equal_to_constant(1.0)
  }
  c.set_active(true)
  node.divider_constraint = Some(c)
}

///|
fn AppKitSurface::create_node(
  self : AppKitSurface,
  kind : @UiNative.NativeKind,
) -> Int32 {
  let id = self.next_node_id.val
  self.next_node_id.val = id + 1

  let node : AppKitNode = match kind {
    Root | VStack => {
      let s = make_stack(true)
      let base = make_base_node(id, kind, s.as_nsview())
      {
        ..base,
        container_stack: Some(s),
        is_vertical_stack: true,
        fill_cross: true,
      }
    }
    HStack => {
      let s = make_stack(false)
      let base = make_base_node(id, kind, s.as_nsview())
      {
        ..base,
        container_stack: Some(s),
        is_vertical_stack: false,
        fill_cross: false,
        align: Center,
      }
    }
    ZStack => {
      let v = @AppKit.NSView::with_frame(
        @CoreFoundation.CGRect::new(0.0, 0.0, 10.0, 10.0),
      )
      v.set_translates_autoresizing_mask_into_constraints(false)
      let base = make_base_node(id, kind, v)
      { ..base, is_zstack: true, align: Stretch, }
    }
    Scroll => {
      let sv = @AppKit.NSScrollView::new()
      sv.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
      sv.set_has_vertical_scroller(true)
      sv.set_has_horizontal_scroller(false)
      sv.set_autohides_scrollers(true)
      sv.set_draws_background(false)
      sv
      .as_nsview()
      .set_content_hugging_priority(
        1.0,
        for_orientation=@AppKit.NSLayoutConstraintOrientation::vertical(),
      )
      sv
      .as_nsview()
      .set_content_hugging_priority(
        1.0,
        for_orientation=@AppKit.NSLayoutConstraintOrientation::horizontal(),
      )
      let clip = make_flipped_clip_view()
      clip.set_draws_background(false)
      sv.set_content_view(clip)
      let doc_stack = make_flipped_stack_view()
      sv.set_document_view(Some(doc_stack.as_nsview()))
      let base = make_base_node(id, kind, sv.as_nsview())
      let n : AppKitNode = {
        ..base,
        container_stack: Some(doc_stack),
        scroll_view: Some(sv),
        clip_view: Some(clip),
        is_vertical_stack: true,
        fill_cross: true,
      }
      pin_scroll_doc(n, false)
      n
    }
    Spacer => {
      let v = @AppKit.NSView::with_frame(
        @CoreFoundation.CGRect::new(0.0, 0.0, 1.0, 1.0),
      )
      v.set_translates_autoresizing_mask_into_constraints(false)
      v.set_content_hugging_priority(
        1.0,
        for_orientation=@AppKit.NSLayoutConstraintOrientation::horizontal(),
      )
      v.set_content_hugging_priority(
        1.0,
        for_orientation=@AppKit.NSLayoutConstraintOrientation::vertical(),
      )
      v.set_content_compression_resistance_priority(
        1.0,
        for_orientation=@AppKit.NSLayoutConstraintOrientation::horizontal(),
      )
      v.set_content_compression_resistance_priority(
        1.0,
        for_orientation=@AppKit.NSLayoutConstraintOrientation::vertical(),
      )
      make_base_node(id, kind, v)
    }
    Divider => {
      let bx = @AppKit.NSBox::new()
      bx.set_box_type(@AppKit.NSBoxType::separator())
      let v = bx.as_nsview()
      v.set_translates_autoresizing_mask_into_constraints(false)
      let n = make_base_node(id, kind, v)
      configure_divider_orientation(n, false)
      n
    }
    Popover => {
      let btn = @AppKit.NSButton::button_with_title("")
      btn.set_bordered(false)
      btn.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
      let pop = @AppKit.NSPopover::new()
      pop.set_behavior(@AppKit.NSPopoverBehavior::transient())
      let vc = @AppKit.NSViewController::new()
      let pop_stack = make_stack(true)
      pop_stack.set_spacing(8.0)
      pop_stack.set_edge_insets(
        @Foundation.NSEdgeInsets::new(14.0, 14.0, 14.0, 14.0),
      )
      vc.set_view(pop_stack.as_nsview())
      pop.set_content_view_controller(Some(vc))
      let base = make_base_node(id, kind, btn.as_nsview())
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
        container_stack: Some(pop_stack),
        button: Some(btn),
        popover: Some(pop),
        is_vertical_stack: true,
        fill_cross: true,
        insets: @UiNative.Insets::all(14.0),
      }
    }
    Label => {
      let host = @AppKit.NSView::with_frame(
        @CoreFoundation.CGRect::new(0.0, 0.0, 10.0, 10.0),
      )
      host.set_translates_autoresizing_mask_into_constraints(false)
      let tf = @AppKit.NSTextField::label("")
      tf.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
      tf
      .as_nsview()
      .set_content_compression_resistance_priority(
        250.0,
        for_orientation=@AppKit.NSLayoutConstraintOrientation::horizontal(),
      )
      host.add_subview(tf.as_nsview())
      let inset_cs = pin_all_edges(tf.as_nsview(), host)
      let base = make_base_node(id, kind, host)
      { ..base, field: Some(tf), label_inset_constraints: inset_cs, }
    }
    Paragraph => {
      let tf = @AppKit.NSTextField::wrapping_label_with_string("")
      tf.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
      tf.set_selectable(true)
      tf
      .as_nsview()
      .set_content_compression_resistance_priority(
        250.0,
        for_orientation=@AppKit.NSLayoutConstraintOrientation::horizontal(),
      )
      let base = make_base_node(id, kind, tf.as_nsview())
      { ..base, field: Some(tf), }
    }
    Icon => {
      let iv = @AppKit.NSImageView::new()
      iv.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
      iv.set_image_scaling(
        @AppKit.NSImageScaling::scale_proportionally_up_or_down(),
      )
      let base = make_base_node(id, kind, iv.as_nsview())
      { ..base, image_view: Some(iv), }
    }
    Button => {
      let btn = @AppKit.NSButton::button_with_title("")
      btn.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
      let base = make_base_node(id, kind, btn.as_nsview())
      base.subs.push(btn.on_click(fn(_) { self.emit_event(id, Press) }))
      { ..base, button: Some(btn), }
    }
    RowButton => {
      let host = @AppKit.NSView::with_frame(
        @CoreFoundation.CGRect::new(0.0, 0.0, 120.0, 29.0),
      )
      host.set_translates_autoresizing_mask_into_constraints(false)
      let s = make_stack(false)
      host.add_subview(s.as_nsview())
      ignore(pin_all_edges(s.as_nsview(), host))
      let hit = @AppKit.NSButton::button_with_title("")
      hit.set_bordered(false)
      hit.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
      host.add_subview(hit.as_nsview())
      ignore(pin_all_edges(hit.as_nsview(), host))
      let base = make_base_node(id, kind, host)
      base.subs.push(hit.on_click(fn(_) { self.emit_event(id, Press) }))
      {
        ..base,
        container_stack: Some(s),
        button: Some(hit),
        is_vertical_stack: false,
        align: Center,
      }
    }
    Checkbox => {
      let btn = @AppKit.NSButton::checkbox_with_title("")
      btn.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
      btn
      .as_nsview()
      .set_content_compression_resistance_priority(
        250.0,
        for_orientation=@AppKit.NSLayoutConstraintOrientation::horizontal(),
      )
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
      let row = make_stack(false)
      row.set_spacing(8.0)
      let sw = @AppKit.NSSwitch::new()
      sw.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
      let title_tf = @AppKit.NSTextField::label("")
      title_tf
      .as_nsview()
      .set_translates_autoresizing_mask_into_constraints(false)
      title_tf.as_nsview().set_hidden(true)
      row.add_arranged_subview(sw.as_nsview())
      row.add_arranged_subview(title_tf.as_nsview())
      let base = make_base_node(id, kind, row.as_nsview())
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
      seg.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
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
      btn.set_bezel_style(@AppKit.NSBezelStyle::glass())
      btn.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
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
      { ..base, button: Some(btn), }
    }
    SearchField => {
      let sf = @AppKit.NSSearchField::new()
      let tf = sf.as_nstextfield()
      tf.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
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
      { ..base, field: Some(tf), }
    }
    TextField => {
      let tf = @AppKit.NSTextField::text_field_with_string("")
      tf.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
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
      { ..base, field: Some(tf), }
    }
    Slider => {
      let sl = @AppKit.NSSlider::slider_with_value(
        0.0,
        min_value=0.0,
        max_value=1.0,
      )
      sl.as_nscontrol().set_continuous(true)
      sl.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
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
      prog.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
      let base = make_base_node(id, kind, prog.as_nsview())
      { ..base, progress: Some(prog), }
    }
  }
  self.nodes[id] = node
  id
}

///|
fn apply_cross_constraint(parent : AppKitNode, child : AppKitNode) -> Unit {
  if !parent.fill_cross {
    return
  }
  guard parent.container_stack is Some(p_stack) else { return }
  match parent.cross_constraints.get(child.id) {
    Some(old) => {
      old.set_active(false)
      parent.cross_constraints.remove(child.id)
    }
    None => ()
  }
  let p_view = p_stack.as_nsview()
  let c = if parent.is_vertical_stack {
    let inset = -(parent.insets.left + parent.insets.right)
    child.view
    .width_anchor()
    .as_nslayoutanchor()
    .constraint_equal_to_anchor_constant(
      p_view.width_anchor().as_nslayoutanchor(),
      inset,
    )
  } else {
    let inset = -(parent.insets.top + parent.insets.bottom)
    child.view
    .height_anchor()
    .as_nslayoutanchor()
    .constraint_equal_to_anchor_constant(
      p_view.height_anchor().as_nslayoutanchor(),
      inset,
    )
  }
  c.set_priority(999.0)
  c.set_active(true)
  parent.cross_constraints[child.id] = c
}

///|
fn AppKitSurface::refresh_stack_cross_constraints(
  self : AppKitSurface,
  parent : AppKitNode,
) -> Unit {
  for _, c in parent.cross_constraints {
    c.set_active(false)
  }
  parent.cross_constraints.clear()
  if !parent.fill_cross {
    return
  }
  for cid in parent.children {
    match self.nodes.get(cid) {
      Some(child) => apply_cross_constraint(parent, child)
      None => ()
    }
  }
}

///|
fn AppKitSurface::refresh_zstack_constraints(
  self : AppKitSurface,
  parent : AppKitNode,
) -> Unit {
  if !parent.is_zstack {
    return
  }
  for _, cs in parent.z_constraints {
    deactivate_constraints(cs)
  }
  parent.z_constraints.clear()
  for cid in parent.children {
    match self.nodes.get(cid) {
      Some(child) =>
        parent.z_constraints[cid] = pin_zstack_child(
          child.view,
          parent.view,
          parent.insets,
          parent.align,
        )
      None => ()
    }
  }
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
      Some(parent) => {
        remove_child_id(parent.children, node_id)
        match parent.cross_constraints.get(node_id) {
          Some(c) => {
            c.set_active(false)
            parent.cross_constraints.remove(node_id)
          }
          None => ()
        }
        match parent.root_height_constraints.get(node_id) {
          Some(c) => {
            c.set_active(false)
            parent.root_height_constraints.remove(node_id)
          }
          None => ()
        }
        match parent.z_constraints.get(node_id) {
          Some(cs) => {
            deactivate_constraints(cs)
            parent.z_constraints.remove(node_id)
          }
          None => ()
        }
        match parent.container_stack {
          Some(ps) => ps.remove_arranged_subview(node.view)
          None => ()
        }
      }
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

  // Record logical child order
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

  if parent.is_zstack {
    match before_id {
      Some(bid) =>
        match self.nodes.get(bid) {
          Some(before_node) =>
            parent.view.add_subview_positioned(
              child.view,
              @AppKit.NSWindowOrderingMode::below(),
              relative_to=before_node.view,
            )
          None => parent.view.add_subview(child.view)
        }
      None => parent.view.add_subview(child.view)
    }
    child.parent_id = parent_id
    parent.z_constraints[child_id] = pin_zstack_child(
      child.view,
      parent.view,
      parent.insets,
      parent.align,
    )
    return
  }

  guard parent.container_stack is Some(p_stack) else { return }
  match before_id {
    Some(bid) =>
      match self.nodes.get(bid) {
        Some(before_node) => {
          let arranged = p_stack.arranged_subviews()
          let count = arranged.len()
          let mut insert_idx = -1L
          for i in 0..<count {
            match arranged.get_as(i) {
              Some(v) =>
                if v == before_node.view {
                  insert_idx = i.to_int64()
                  break
                }
              None => ()
            }
          }
          if insert_idx >= 0L {
            p_stack.insert_arranged_subview(child.view, at_index=insert_idx)
          } else {
            p_stack.add_arranged_subview(child.view)
          }
        }
        None => p_stack.add_arranged_subview(child.view)
      }
    None => p_stack.add_arranged_subview(child.view)
  }
  child.parent_id = parent_id
  apply_cross_constraint(parent, child)
  if parent_id == 0 {
    let hc = child.view
      .height_anchor()
      .as_nslayoutanchor()
      .constraint_equal_to_anchor(
        parent.view.height_anchor().as_nslayoutanchor(),
      )
    hc.set_priority(999.0)
    hc.set_active(true)
    parent.root_height_constraints[child_id] = hc
  }
}

///|
fn deactivate_opt_constraint(c : @AppKit.NSLayoutConstraint?) -> Unit {
  match c {
    Some(constraint) => constraint.set_active(false)
    None => ()
  }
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
      for _, c in node.cross_constraints {
        c.set_active(false)
      }
      node.cross_constraints.clear()
      for _, c in node.root_height_constraints {
        c.set_active(false)
      }
      node.root_height_constraints.clear()
      for _, cs in node.z_constraints {
        deactivate_constraints(cs)
      }
      node.z_constraints.clear()
      deactivate_constraints(node.scroll_doc_constraints)
      deactivate_constraints(node.label_inset_constraints)
      deactivate_constraints(node.backdrop_constraints)
      deactivate_constraints(node.border_constraints)
      deactivate_opt_constraint(node.width_constraint)
      deactivate_opt_constraint(node.height_constraint)
      deactivate_opt_constraint(node.min_width_constraint)
      deactivate_opt_constraint(node.min_height_constraint)
      deactivate_opt_constraint(node.divider_constraint)
      deactivate_opt_constraint(node.icon_w_constraint)
      deactivate_opt_constraint(node.icon_h_constraint)
      match node.backdrop_view {
        Some(bv) => bv.remove_from_superview()
        None => ()
      }
      match node.border_box {
        Some(bx) => bx.as_nsview().remove_from_superview()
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
  match (node.kind, node.container_stack) {
    (Popover, Some(pop_stack)) => pop_stack.as_nsview()
    _ => node.view
  }
}

///|
fn apply_surface_and_chrome(node : AppKitNode) -> Unit {
  let target = surface_target_view(node)
  // Remove previous backdrop NSVisualEffectView if present
  match node.backdrop_view {
    Some(old_bv) => {
      deactivate_constraints(node.backdrop_constraints)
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
        @CoreFoundation.CGRect::new(0.0, 0.0, 100.0, 100.0),
        material=@AppKit.NSVisualEffectMaterial::content_background(),
        blending_mode=@AppKit.NSVisualEffectBlendingMode::within_window(),
        passthrough_hit_test=true,
      )
      if node.corner_radius > 0.0 {
        vev.set_corner_radius(node.corner_radius)
      }
      let cs = insert_backdrop_behind(target, vev)
      for c in cs {
        node.backdrop_constraints.push(c)
      }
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
          @CoreFoundation.CGRect::new(0.0, 0.0, 100.0, 100.0),
          material=@AppKit.NSVisualEffectMaterial::popover(),
          blending_mode=@AppKit.NSVisualEffectBlendingMode::within_window(),
          passthrough_hit_test=true,
        )
        if node.corner_radius > 0.0 {
          vev.set_corner_radius(node.corner_radius)
        }
        let cs = insert_backdrop_behind(target, vev)
        for c in cs {
          node.backdrop_constraints.push(c)
        }
        node.backdrop_view = Some(vev)
      }
  }
  target.set_corner_radius(node.corner_radius)
  if node.has_border {
    match node.border_box {
      Some(bx) => bx.set_corner_radius(node.corner_radius)
      None => {
        let bx = make_passthrough_border_box(node.corner_radius)
        target.add_subview(bx.as_nsview())
        let cs = pin_all_edges(bx.as_nsview(), target)
        for c in cs {
          node.border_constraints.push(c)
        }
        node.border_box = Some(bx)
      }
    }
  } else {
    match node.border_box {
      Some(bx) => {
        deactivate_constraints(node.border_constraints)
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
  pop.set_content_size(
    @CoreFoundation.CGSize::new(node.popover_width, node.popover_height),
  )
  pop.show_relative_to_rect(
    anchor.bounds(),
    of_view=anchor,
    preferred_edge=@Foundation.NSRectEdge::max_y(),
  )
}

///|
fn set_fixed_width(
  node : AppKitNode,
  target : @AppKit.NSView,
  w : Double,
) -> Unit {
  deactivate_opt_constraint(node.width_constraint)
  node.width_constraint = None
  if w > 0.0 {
    let c = target.width_anchor().constraint_equal_to_constant(w)
    c.set_active(true)
    node.width_constraint = Some(c)
    target.set_content_hugging_priority(
      1000.0,
      for_orientation=@AppKit.NSLayoutConstraintOrientation::horizontal(),
    )
  }
}

///|
fn set_fixed_height(
  node : AppKitNode,
  target : @AppKit.NSView,
  h : Double,
) -> Unit {
  deactivate_opt_constraint(node.height_constraint)
  node.height_constraint = None
  if h > 0.0 {
    let c = target.height_anchor().constraint_equal_to_constant(h)
    c.set_active(true)
    node.height_constraint = Some(c)
  }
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
      match node.container_stack {
        Some(st) => {
          st.set_edge_insets(
            @Foundation.NSEdgeInsets::new(
              insets.top,
              insets.left,
              insets.bottom,
              insets.right,
            ),
          )
          self.refresh_stack_cross_constraints(node)
        }
        None => ()
      }
      if node.is_zstack {
        self.refresh_zstack_constraints(node)
      }
      if node.kind == Label && node.label_inset_constraints.length() == 4 {
        node.label_inset_constraints[0].set_constant(insets.top)
        node.label_inset_constraints[1].set_constant(insets.left)
        node.label_inset_constraints[2].set_constant(-insets.bottom)
        node.label_inset_constraints[3].set_constant(-insets.right)
      }
    }
    Spacing(s) =>
      match node.container_stack {
        Some(st) => st.set_spacing(s)
        None => ()
      }
    Grow(g) => {
      let prio = if g { 1.0 } else { 250.0 }
      node.view.set_content_hugging_priority(
        prio,
        for_orientation=@AppKit.NSLayoutConstraintOrientation::horizontal(),
      )
      node.view.set_content_hugging_priority(
        prio,
        for_orientation=@AppKit.NSLayoutConstraintOrientation::vertical(),
      )
    }
    FillCross(fc) =>
      if node.fill_cross != fc {
        node.fill_cross = fc
        self.refresh_stack_cross_constraints(node)
      }
    Align(a) => {
      node.align = a
      match node.container_stack {
        Some(st) =>
          st.set_alignment(resolve_stack_alignment(node.is_vertical_stack, a))
        None => ()
      }
      if node.is_zstack {
        self.refresh_zstack_constraints(node)
      }
      match node.field {
        Some(tf) if node.kind == Label || node.kind == Paragraph =>
          tf.as_nscontrol().set_alignment(resolve_text_alignment(a))
        _ => ()
      }
    }
    Width(w) =>
      if node.kind == Popover {
        node.popover_width = if w > 0.0 { w } else { 290.0 }
        match node.popover {
          Some(pop) if pop.is_shown() =>
            pop.set_content_size(
              @CoreFoundation.CGSize::new(
                node.popover_width,
                node.popover_height,
              ),
            )
          _ => ()
        }
      } else {
        set_fixed_width(node, node.view, w)
      }
    Height(h) =>
      if node.kind == Popover {
        node.popover_height = if h > 0.0 { h } else { 200.0 }
        match node.popover {
          Some(pop) if pop.is_shown() =>
            pop.set_content_size(
              @CoreFoundation.CGSize::new(
                node.popover_width,
                node.popover_height,
              ),
            )
          _ => ()
        }
      } else {
        set_fixed_height(node, node.view, h)
      }
    MinWidth(w) => {
      deactivate_opt_constraint(node.min_width_constraint)
      node.min_width_constraint = None
      if w > 0.0 {
        let c = node.view
          .width_anchor()
          .constraint_greater_than_or_equal_to_constant(w)
        c.set_active(true)
        node.min_width_constraint = Some(c)
      }
    }
    MinHeight(h) => {
      deactivate_opt_constraint(node.min_height_constraint)
      node.min_height_constraint = None
      if h > 0.0 {
        let c = node.view
          .height_anchor()
          .constraint_greater_than_or_equal_to_constant(h)
        c.set_active(true)
        node.min_height_constraint = Some(c)
      }
    }
    Vertical(v) =>
      if node.kind == Divider {
        configure_divider_orientation(node, v)
      } else {
        match node.slider {
          Some(sl) => sl.set_vertical(v)
          None => ()
        }
      }
    Horizontal(h) =>
      if node.kind == Scroll {
        match (node.scroll_view, node.container_stack) {
          (Some(sv), Some(doc_stack)) => {
            sv.set_has_horizontal_scroller(h)
            sv.set_has_vertical_scroller(!h)
            node.is_vertical_stack = !h
            if h {
              doc_stack.set_orientation(
                @AppKit.NSUserInterfaceLayoutOrientation::horizontal(),
              )
              doc_stack.set_alignment(@AppKit.NSLayoutAttribute::center_y())
            } else {
              doc_stack.set_orientation(
                @AppKit.NSUserInterfaceLayoutOrientation::vertical(),
              )
              doc_stack.set_alignment(@AppKit.NSLayoutAttribute::leading())
            }
            pin_scroll_doc(node, h)
            self.refresh_stack_cross_constraints(node)
          }
          _ => ()
        }
      }
    Surface(tok) =>
      if node.surface_token != tok {
        node.surface_token = tok
        apply_surface_and_chrome(node)
      }
    CornerRadius(r) => {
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
      if node.has_border != b {
        node.has_border = b
        apply_surface_and_chrome(node)
      }
    Variant(v) =>
      match node.button {
        Some(btn) if node.kind != RowButton && node.kind != Checkbox =>
          configure_button_variant(btn, v)
        _ => ()
      }
    TextRole(role) => {
      node.text_role = role
      refresh_text_style(node)
    }
    FontSize(sz) => {
      node.font_size = sz
      if node.kind == Icon {
        deactivate_opt_constraint(node.icon_w_constraint)
        deactivate_opt_constraint(node.icon_h_constraint)
        node.icon_w_constraint = None
        node.icon_h_constraint = None
        if sz > 0.0 {
          match node.image_view {
            Some(iv) => {
              let cw = iv
                .as_nsview()
                .width_anchor()
                .constraint_equal_to_constant(sz)
              let ch = iv
                .as_nsview()
                .height_anchor()
                .constraint_equal_to_constant(sz)
              cw.set_active(true)
              ch.set_active(true)
              node.icon_w_constraint = Some(cw)
              node.icon_h_constraint = Some(ch)
            }
            None => ()
          }
        }
      } else if node.kind == Checkbox || node.kind == Button {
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
      } else if node.kind == Button || node.kind == Checkbox {
        match node.button {
          Some(btn) => btn.set_content_tint_color(Some(resolve_color(c)))
          None => ()
        }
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
        Some(tf) => if tf.text() != txt { tf.set_text(txt) }
        None => ()
      }
    Title(t) =>
      if node.kind == Switch {
        match node.field {
          Some(tf) => {
            tf.set_text(t)
            tf.as_nsview().set_hidden(t.is_empty())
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
            iv.set_image(@AppKit.NSImage::image_with_system_symbol_name(sym))
          }
        None => ()
      }
      match node.button {
        Some(btn) if node.kind != RowButton && node.kind != Checkbox => {
          node.button_symbol = sym
          configure_button_symbol(btn, sym, !node.button_title.is_empty())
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
          if is_open {
            try_open_popover(node)
          } else if pop.is_shown() {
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
    AnchorWidth(w) =>
      if node.kind == Popover {
        set_fixed_width(node, node.view, w)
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
        node.view.set_alpha_value(if d { 0.5 } else { 1.0 })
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
                self.focused_node = Some(id)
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
            "true"
          } else {
            match self.nodes.get(id) {
              Some(node) =>
                match self.window.first_responder() {
                  Some(fr) if fr == focusable_responder(node) => {
                    ignore(self.window.make_first_responder(None))
                    self.focused_node = None
                    "true"
                  }
                  _ => "false"
                }
              None => "false"
            }
          }
        None => "false"
      }
    _ => ""
  }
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
  // Realize any popovers requested open before their anchor joined a window.
  for _, node in self.nodes {
    if node.kind == Popover && node.want_open {
      try_open_popover(node)
    }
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
    commit=fn() { self.commit() },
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
    | Width(v)
    | Height(v)
    | MinWidth(v)
    | MinHeight(v)
    | CornerRadius(v)
    | FontSize(v)
    | NumValue(v)
    | Min(v)
    | Max(v)
    | Step(v)
    | AnchorWidth(v) => @json.Json::number(v)
    Grow(b)
    | FillCross(b)
    | Vertical(b)
    | Horizontal(b)
    | Border(b)
    | Selectable(b)
    | Checked(b)
    | Indeterminate(b)
    | Open(b)
    | Disabled(b) => @json.Json::boolean(b)
    Align(a) => @json.Json::string(a.to_token())
    Surface(s) => @json.Json::string(s.to_token())
    TextRole(r) => @json.Json::string(r.to_token())
    FontWeight(w) => @json.Json::string(w.to_token())
    Color(c) => @json.Json::string(c.to_token())
    Variant(s)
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
          Some(pop) =>
            native_obj["popover_shown"] = @json.Json::boolean(pop.is_shown())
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
      for _, c in root.cross_constraints {
        c.set_active(false)
      }
      root.cross_constraints.clear()
      for _, c in root.root_height_constraints {
        c.set_active(false)
      }
      root.root_height_constraints.clear()
      root.children.clear()
      root.view.remove_from_superview()
    }
    None => ()
  }
  self.by_testid.clear()
  self.focused_node = None
}

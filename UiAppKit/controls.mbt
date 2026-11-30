///|
/// Pure-MoonBit macOS AppKit widget helpers: flipped scroll views, passthrough
/// hairline borders, semantic color/font/alignment resolvers, button styling,
/// and AutoLayout pinning utilities.

///|
let flipped_clip_decl : Ref[@Objc2Runtime.ClassDecl?] = { val: None, }

///|
let flipped_stack_decl : Ref[@Objc2Runtime.ClassDecl?] = { val: None, }

///|
let passthrough_box_decl : Ref[@Objc2Runtime.ClassDecl?] = { val: None, }

///|
fn make_flipped_clip_view() -> @AppKit.NSClipView {
  let decl = match flipped_clip_decl.val {
    Some(d) => d
    None => {
      let d = @Objc2Runtime.ClassDecl::deriving(
          "MbtUiAppKitFlippedClipView_\{@Objc2Runtime.image_id()}",
          @AppKit.NSClipView::static_class(),
        )
        |> @AppKit.NSView::on_is_flipped(fn(_) { true })
      flipped_clip_decl.val = Some(d)
      d
    }
  }
  match decl.instance() {
    Some(obj) => @AppKit.NSClipView::from_object(obj)
    None => @AppKit.NSClipView::alloc().init()
  }
}

///|
fn make_flipped_stack_view() -> @AppKit.NSStackView {
  let decl = match flipped_stack_decl.val {
    Some(d) => d
    None => {
      let d = @Objc2Runtime.ClassDecl::deriving(
          "MbtUiAppKitFlippedStackView_\{@Objc2Runtime.image_id()}",
          @AppKit.NSStackView::static_class(),
        )
        |> @AppKit.NSView::on_is_flipped(fn(_) { true })
      flipped_stack_decl.val = Some(d)
      d
    }
  }
  let s = match decl.instance() {
    Some(obj) => @AppKit.NSStackView::from_object(obj)
    None => @AppKit.NSStackView::new()
  }
  s.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
  s.set_orientation(@AppKit.NSUserInterfaceLayoutOrientation::vertical())
  s.set_alignment(@AppKit.NSLayoutAttribute::leading())
  s.set_distribution(@AppKit.NSStackViewDistribution::fill())
  s.set_spacing(0.0)
  s
}

///|
fn make_passthrough_border_box(corner_radius : Double) -> @AppKit.NSBox {
  let decl = match passthrough_box_decl.val {
    Some(d) => d
    None => {
      let d = @Objc2Runtime.ClassDecl::deriving(
          "MbtUiAppKitBorderBox_\{@Objc2Runtime.image_id()}",
          @AppKit.NSBox::static_class(),
        )
        |> @AppKit.NSView::on_hit_test(fn(_me, _pt) { None })
      passthrough_box_decl.val = Some(d)
      d
    }
  }
  let bx = match decl.instance() {
    Some(obj) => @AppKit.NSBox::from_object(obj)
    None => @AppKit.NSBox::new()
  }
  bx.set_box_type(@AppKit.NSBoxType::custom())
  bx.set_border_type(@AppKit.NSBorderType::line_border())
  bx.set_border_width(1.0)
  bx.set_border_color(@AppKit.NSColor::separator_color())
  bx.set_fill_color(@AppKit.NSColor::clear_color())
  bx.set_corner_radius(corner_radius)
  bx.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
  bx
}

///|
fn make_stack(vertical : Bool) -> @AppKit.NSStackView {
  let s = @AppKit.NSStackView::new()
  s.as_nsview().set_translates_autoresizing_mask_into_constraints(false)
  if vertical {
    s.set_orientation(@AppKit.NSUserInterfaceLayoutOrientation::vertical())
    s.set_alignment(@AppKit.NSLayoutAttribute::leading())
  } else {
    s.set_orientation(@AppKit.NSUserInterfaceLayoutOrientation::horizontal())
    s.set_alignment(@AppKit.NSLayoutAttribute::center_y())
  }
  s.set_distribution(@AppKit.NSStackViewDistribution::fill())
  s.set_spacing(0.0)
  s
}

///|
fn pin_all_edges(
  child : @AppKit.NSView,
  parent : @AppKit.NSView,
) -> Array[@AppKit.NSLayoutConstraint] {
  child.set_translates_autoresizing_mask_into_constraints(false)
  let c_lead = child
    .leading_anchor()
    .as_nslayoutanchor()
    .constraint_equal_to_anchor(parent.leading_anchor().as_nslayoutanchor())
  let c_trail = child
    .trailing_anchor()
    .as_nslayoutanchor()
    .constraint_equal_to_anchor(parent.trailing_anchor().as_nslayoutanchor())
  let c_top = child
    .top_anchor()
    .as_nslayoutanchor()
    .constraint_equal_to_anchor(parent.top_anchor().as_nslayoutanchor())
  let c_bot = child
    .bottom_anchor()
    .as_nslayoutanchor()
    .constraint_equal_to_anchor(parent.bottom_anchor().as_nslayoutanchor())
  c_lead.set_active(true)
  c_trail.set_active(true)
  c_top.set_active(true)
  c_bot.set_active(true)
  [c_top, c_lead, c_bot, c_trail]
}

///|
fn pin_zstack_child(
  child : @AppKit.NSView,
  parent : @AppKit.NSView,
  insets : @UiNative.Insets,
  align : @UiNative.Align,
) -> Array[@AppKit.NSLayoutConstraint] {
  child.set_translates_autoresizing_mask_into_constraints(false)
  let out : Array[@AppKit.NSLayoutConstraint] = []
  match align {
    Stretch => {
      let c_top = child
        .top_anchor()
        .as_nslayoutanchor()
        .constraint_equal_to_anchor_constant(
          parent.top_anchor().as_nslayoutanchor(),
          insets.top,
        )
      let c_lead = child
        .leading_anchor()
        .as_nslayoutanchor()
        .constraint_equal_to_anchor_constant(
          parent.leading_anchor().as_nslayoutanchor(),
          insets.left,
        )
      let c_bot = child
        .bottom_anchor()
        .as_nslayoutanchor()
        .constraint_equal_to_anchor_constant(
          parent.bottom_anchor().as_nslayoutanchor(),
          -insets.bottom,
        )
      let c_trail = child
        .trailing_anchor()
        .as_nslayoutanchor()
        .constraint_equal_to_anchor_constant(
          parent.trailing_anchor().as_nslayoutanchor(),
          -insets.right,
        )
      out.push(c_top)
      out.push(c_lead)
      out.push(c_bot)
      out.push(c_trail)
    }
    Start => {
      let c_top = child
        .top_anchor()
        .as_nslayoutanchor()
        .constraint_equal_to_anchor_constant(
          parent.top_anchor().as_nslayoutanchor(),
          insets.top,
        )
      let c_lead = child
        .leading_anchor()
        .as_nslayoutanchor()
        .constraint_equal_to_anchor_constant(
          parent.leading_anchor().as_nslayoutanchor(),
          insets.left,
        )
      let c_bot = child
        .bottom_anchor()
        .as_nslayoutanchor()
        .constraint_less_than_or_equal_to_anchor_constant(
          parent.bottom_anchor().as_nslayoutanchor(),
          -insets.bottom,
        )
      let c_trail = child
        .trailing_anchor()
        .as_nslayoutanchor()
        .constraint_less_than_or_equal_to_anchor_constant(
          parent.trailing_anchor().as_nslayoutanchor(),
          -insets.right,
        )
      out.push(c_top)
      out.push(c_lead)
      out.push(c_bot)
      out.push(c_trail)
    }
    Center => {
      let c_cx = child
        .center_x_anchor()
        .as_nslayoutanchor()
        .constraint_equal_to_anchor_constant(
          parent.center_x_anchor().as_nslayoutanchor(),
          (insets.left - insets.right) / 2.0,
        )
      let c_cy = child
        .center_y_anchor()
        .as_nslayoutanchor()
        .constraint_equal_to_anchor_constant(
          parent.center_y_anchor().as_nslayoutanchor(),
          (insets.top - insets.bottom) / 2.0,
        )
      let c_lead = child
        .leading_anchor()
        .as_nslayoutanchor()
        .constraint_greater_than_or_equal_to_anchor_constant(
          parent.leading_anchor().as_nslayoutanchor(),
          insets.left,
        )
      let c_top = child
        .top_anchor()
        .as_nslayoutanchor()
        .constraint_greater_than_or_equal_to_anchor_constant(
          parent.top_anchor().as_nslayoutanchor(),
          insets.top,
        )
      out.push(c_cx)
      out.push(c_cy)
      out.push(c_lead)
      out.push(c_top)
    }
    End => {
      let c_bot = child
        .bottom_anchor()
        .as_nslayoutanchor()
        .constraint_equal_to_anchor_constant(
          parent.bottom_anchor().as_nslayoutanchor(),
          -insets.bottom,
        )
      let c_trail = child
        .trailing_anchor()
        .as_nslayoutanchor()
        .constraint_equal_to_anchor_constant(
          parent.trailing_anchor().as_nslayoutanchor(),
          -insets.right,
        )
      let c_top = child
        .top_anchor()
        .as_nslayoutanchor()
        .constraint_greater_than_or_equal_to_anchor_constant(
          parent.top_anchor().as_nslayoutanchor(),
          insets.top,
        )
      let c_lead = child
        .leading_anchor()
        .as_nslayoutanchor()
        .constraint_greater_than_or_equal_to_anchor_constant(
          parent.leading_anchor().as_nslayoutanchor(),
          insets.left,
        )
      out.push(c_bot)
      out.push(c_trail)
      out.push(c_top)
      out.push(c_lead)
    }
  }
  for c in out {
    c.set_priority(999.0)
    c.set_active(true)
  }
  out
}

///|
fn deactivate_constraints(cs : Array[@AppKit.NSLayoutConstraint]) -> Unit {
  for c in cs {
    c.set_active(false)
  }
  cs.clear()
}

///|
fn resolve_color(color : @UiNative.ColorToken) -> @AppKit.NSColor {
  match color {
    Primary => @AppKit.NSColor::label_color()
    Secondary => @AppKit.NSColor::secondary_label_color()
    Tertiary => @AppKit.NSColor::tertiary_label_color()
    Accent => @AppKit.NSColor::control_accent_color()
    Blue => @AppKit.NSColor::system_blue_color()
    Green => @AppKit.NSColor::system_green_color()
    Orange => @AppKit.NSColor::system_orange_color()
    Teal => @AppKit.NSColor::system_teal_color()
    Purple => @AppKit.NSColor::system_purple_color()
    Pink => @AppKit.NSColor::system_pink_color()
    Danger => @AppKit.NSColor::system_red_color()
  }
}

///|
fn font_weight_raw(weight : @UiNative.FontWeight) -> Double {
  match weight {
    Regular => 0.0
    Medium => 0.23
    Semibold => 0.30
    Bold => 0.40
  }
}

///|
fn resolve_font(
  role : @UiNative.TextRole,
  explicit_size : Double,
  explicit_weight : @UiNative.FontWeight?,
) -> @AppKit.NSFont {
  let sz = if explicit_size > 0.0 {
    explicit_size
  } else {
    role.default_font_size()
  }
  let weight = explicit_weight.unwrap_or(role.default_weight())
  let w = font_weight_raw(weight)
  if role == Mono {
    @AppKit.NSFont::monospaced_system_font_of_size(sz, weight=w)
  } else if w == 0.0 {
    @AppKit.NSFont::system_font_of_size(sz)
  } else {
    @AppKit.NSFont::system_font_of_size_weight(sz, w)
  }
}

///|
fn resolve_text_alignment(align : @UiNative.Align) -> @AppKit.NSTextAlignment {
  match align {
    Start => @AppKit.NSTextAlignment::left()
    Center => @AppKit.NSTextAlignment(2L)
    End => @AppKit.NSTextAlignment(1L)
    Stretch => @AppKit.NSTextAlignment::justified()
  }
}

///|
fn resolve_stack_alignment(
  vertical : Bool,
  align : @UiNative.Align,
) -> @AppKit.NSLayoutAttribute {
  if vertical {
    match align {
      Start | Stretch => @AppKit.NSLayoutAttribute::leading()
      Center => @AppKit.NSLayoutAttribute::center_x()
      End => @AppKit.NSLayoutAttribute::trailing()
    }
  } else {
    match align {
      Start => @AppKit.NSLayoutAttribute::top()
      Center | Stretch => @AppKit.NSLayoutAttribute::center_y()
      End => @AppKit.NSLayoutAttribute::bottom()
    }
  }
}

///|
fn has_active_ime_marked_text(tf : @AppKit.NSTextField) -> Bool {
  match tf.as_nscontrol().current_editor() {
    Some(ed) =>
      match @AppKit.NSTextView::cast(ed) {
        Some(tv) => tv.as_nstextinputclient().has_marked_text()
        None => false
      }
    None => false
  }
}

///|
fn configure_button_variant(btn : @AppKit.NSButton, variant : String) -> Unit {
  btn.set_bezel_color(None)
  match variant {
    "plain" | "ghost" | "borderless" => btn.set_bordered(false)
    "glass" => {
      btn.set_bordered(true)
      btn.set_bezel_style(@AppKit.NSBezelStyle::glass())
    }
    "capsule" | "pill" => {
      btn.set_bordered(true)
      btn.set_bezel_style(@AppKit.NSBezelStyle::accessory_bar_action())
    }
    "accent" | "primary" => {
      btn.set_bordered(true)
      btn.set_bezel_style(@AppKit.NSBezelStyle::push())
      btn.set_bezel_color(Some(@AppKit.NSColor::control_accent_color()))
    }
    "danger" | "destructive" => {
      btn.set_bordered(true)
      btn.set_bezel_style(@AppKit.NSBezelStyle::push())
      btn.set_bezel_color(Some(@AppKit.NSColor::system_red_color()))
    }
    "toolbar" | "textured" => {
      btn.set_bordered(true)
      btn.set_bezel_style(@AppKit.NSBezelStyle::toolbar())
    }
    _ => {
      btn.set_bordered(true)
      btn.set_bezel_style(@AppKit.NSBezelStyle::push())
    }
  }
}

///|
fn configure_button_symbol(
  btn : @AppKit.NSButton,
  symbol : String,
  has_title : Bool,
) -> Unit {
  if symbol.is_empty() {
    btn.set_image(None)
    btn.set_image_position(@AppKit.NSCellImagePosition::no_image())
    return
  }
  match @AppKit.NSImage::image_with_system_symbol_name(symbol) {
    Some(img) => {
      btn.set_image(Some(img))
      if has_title {
        btn.set_image_position(@AppKit.NSCellImagePosition::image_leading())
        btn.set_image_hugs_title(true)
      } else {
        btn.set_image_position(@AppKit.NSCellImagePosition::image_only())
      }
    }
    None => ()
  }
}

///|
fn insert_backdrop_behind(
  parent : @AppKit.NSView,
  backdrop : @AppKit.NSView,
) -> Array[@AppKit.NSLayoutConstraint] {
  backdrop.set_translates_autoresizing_mask_into_constraints(false)
  let subs = parent.subviews()
  match subs.get_as(0) {
    Some(first) =>
      parent.add_subview_positioned(
        backdrop,
        @AppKit.NSWindowOrderingMode::below(),
        relative_to=first,
      )
    None => parent.add_subview(backdrop)
  }
  pin_all_edges(backdrop, parent)
}

///|
fn snap_slider_value(
  raw : Double,
  min_val : Double,
  max_val : Double,
  step : Double,
) -> Double {
  let clamped = if raw < min_val {
    min_val
  } else if raw > max_val {
    max_val
  } else {
    raw
  }
  if step <= 0.0 {
    return clamped
  }
  let steps = ((clamped - min_val) / step + 0.5).floor()
  let snapped = min_val + steps * step
  if snapped < min_val {
    min_val
  } else if snapped > max_val {
    max_val
  } else {
    snapped
  }
}

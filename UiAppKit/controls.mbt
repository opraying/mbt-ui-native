///|
/// Pure-MoonBit macOS AppKit widget helpers: flipped frame-driven containers,
/// flipped scroll clip views, passthrough hairline borders, semantic
/// color/font/alignment resolvers, and Light/Dark-aware button & symbol styling.

///|
let flipped_container_decl : Ref[@Objc2Runtime.ClassDecl?] = { val: None, }

///|
let flipped_clip_decl : Ref[@Objc2Runtime.ClassDecl?] = { val: None, }

///|
let passthrough_box_decl : Ref[@Objc2Runtime.ClassDecl?] = { val: None, }

///|
fn make_flipped_container_view() -> @AppKit.NSView {
  let decl = match flipped_container_decl.val {
    Some(d) => d
    None => {
      let d = @Objc2Runtime.ClassDecl::deriving(
          "MbtUiAppKitFlippedContainerView_\{@Objc2Runtime.image_id()}",
          @AppKit.NSView::static_class(),
        )
        |> @AppKit.NSView::on_is_flipped(fn(_) { true })
      flipped_container_decl.val = Some(d)
      d
    }
  }
  let v = match decl.instance() {
    Some(obj) => @AppKit.NSView::from_object(obj)
    None =>
      @AppKit.NSView::with_frame(
        @CoreFoundation.CGRect::new(0.0, 0.0, 0.0, 0.0),
      )
  }
  v.set_translates_autoresizing_mask_into_constraints(true)
  v
}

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
  bx.as_nsview().set_translates_autoresizing_mask_into_constraints(true)
  bx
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
fn is_filled_button_variant(variant : String) -> Bool {
  match variant {
    "accent" | "primary" | "danger" | "destructive" => true
    _ => false
  }
}

///|
fn configure_button_variant(
  btn : @AppKit.NSButton,
  variant : String,
  is_menu~ : Bool = false,
) -> Unit {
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
      if is_menu {
        btn.set_bezel_style(@AppKit.NSBezelStyle::toolbar())
      } else {
        btn.set_bezel_style(@AppKit.NSBezelStyle::push())
      }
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
      img.set_template(true)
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
) -> Unit {
  backdrop.set_translates_autoresizing_mask_into_constraints(true)
  backdrop.set_frame(parent.bounds())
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

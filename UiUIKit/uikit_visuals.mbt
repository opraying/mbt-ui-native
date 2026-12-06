///|
fn UIKitSurface::surface_target_view(node : UIKitNode) -> @UIKit.UIView {
  if node.kind == Popover {
    node.content_view
  } else {
    node.view
  }
}

///|
fn UIKitSurface::apply_node_chrome(
  self : UIKitSurface,
  node : UIKitNode,
) -> Unit {
  if node.kind == Spacer {
    return
  }
  let target = UIKitSurface::surface_target_view(node)
  let effective_surface = if node.is_pressed && node.pressed_surface != None {
    node.pressed_surface
  } else {
    node.surface_token
  }
  if node.kind == Button {
    if !is_filled_button_variant(node.button_variant) {
      match resolve_surface_uicolor(effective_surface) {
        Some(bg) => target.set_background_color(Some(bg))
        None =>
          if node.button_variant == "bezel" ||
            node.button_variant == "toolbar" ||
            node.button_variant == "capsule" ||
            node.button_variant == "pill" ||
            node.button_variant == "glass" ||
            node.button_variant.is_empty() {
            target.set_background_color(
              Some(@UIKit.UIColor::tertiary_system_fill_color()),
            )
          } else {
            target.set_background_color(Some(@UIKit.UIColor::clear_color()))
          }
      }
    }
  } else if node.kind == Divider {
    target.set_background_color(Some(@UIKit.UIColor::separator_color()))
  } else if node.kind == Popover {
    let bg = resolve_surface_uicolor(
      if effective_surface == None {
        Popover
      } else {
        effective_surface
      },
    )
    target.set_background_color(bg)
  } else if node.kind != TextField && node.kind != SearchField {
    match resolve_surface_uicolor(effective_surface) {
      Some(bg) => target.set_background_color(Some(bg))
      None => target.set_background_color(Some(@UIKit.UIColor::clear_color()))
    }
  }

  let layer = target.layer()
  let radius = if node.kind == Popover && node.corner_radius <= 0.0 {
    12.0
  } else if node.kind == Button &&
    node.corner_radius <= 0.0 &&
    node.button_variant != "plain" &&
    node.button_variant != "ghost" &&
    node.button_variant != "borderless" {
    7.0
  } else {
    node.corner_radius
  }
  layer.set_corner_radius(radius)
  target.set_clips_to_bounds(radius > 0.0 || node.kind == Image)

  let traits = self.current_trait_collection()
  let want_border = node.has_border || node.kind == Popover
  if want_border {
    let sep = @UIKit.UIColor::separator_color().resolved_color_with_trait_collection(
      traits,
    )
    defer @Objc2Runtime.keep_alive(sep)
    layer.set_border_width(1.0)
    layer.set_border_color(Some(sep.cg_color()))
  } else {
    layer.set_border_width(0.0)
    layer.set_border_color(None)
  }
}

///|
fn UIKitSurface::refresh_all_chrome(self : UIKitSurface) -> Unit {
  for _, node in self.nodes {
    if !node.visuals_active {
      self.apply_node_chrome(node)
    }
  }
  self.window.as_uiview().set_needs_display()
  self.root_view.set_needs_display()
}

///|
fn uikit_weight_from_css(weight : Int32) -> Double {
  if weight >= 700 {
    0.40
  } else if weight >= 600 {
    0.30
  } else if weight >= 500 {
    0.23
  } else if weight > 0 && weight <= 300 {
    -0.40
  } else {
    0.0
  }
}

///|
fn rgba_to_uicolor(c : @TailwindTokens.RgbaColor) -> @UIKit.UIColor {
  @UIKit.UIColor::color_with_red(
    c.r().to_double() / 255.0,
    green=c.g().to_double() / 255.0,
    blue=c.b().to_double() / 255.0,
    alpha=c.a().to_double() / 255.0,
  )
}

///|
fn uikit_border_from_visuals(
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
fn UIKitSurface::resolve_cached_font(
  self : UIKitSurface,
  size : Double,
  weight : Int32,
  family : String?,
  italic : Bool,
) -> @UIKit.UIFont? {
  let font_sz = if size > 0.0 { size } else { 14.0 }
  let key : UIKitFontKey = {
    size_bits: font_sz.reinterpret_as_int64(),
    weight,
    family: family.unwrap_or(""),
    italic,
  }
  match self.font_cache.get(key) {
    Some(cached) => Some(cached)
    None => {
      if self.font_cache.length() >= 256 {
        self.font_cache.clear()
      }
      match
        @UIKit.UIFont::resolve_styled(
          size=font_sz,
          weight=uikit_weight_from_css(weight),
          family?,
          italic~,
        ) {
        Some(resolved) => {
          self.font_cache[key] = resolved
          Some(resolved)
        }
        None => None
      }
    }
  }
}

///|
fn uikit_node_has_text_control(node : UIKitNode) -> Bool {
  node.label is Some(_) ||
  node.field is Some(_) ||
  (node.button is Some(_) && node.kind != RowButton)
}

///|
fn UIKitSurface::apply_visuals(
  self : UIKitSurface,
  node_id : Int32,
  visuals : @FabricStyle.NodeVisuals,
  patch : @FabricStyle.VisualPatch,
) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  let full = !node.visuals_applied || !(patch.chrome_mode is Keep)
  node.visuals_applied = true
  node.visuals_active = true
  if full || !(patch.hidden is Keep) {
    node.view.set_hidden(visuals.view.hidden)
  }
  if full || !(patch.opacity is Keep) {
    let op = if visuals.view.opacity < 0.0 {
      0.0
    } else if visuals.view.opacity > 1.0 {
      1.0
    } else {
      visuals.view.opacity
    }
    node.opacity = op
    node.view.set_alpha(op)
  }
  if full || !(patch.transform is Keep) {
    let tr = visuals.view.transform
    if node.translate_x != tr.tx ||
      node.translate_y != tr.ty ||
      node.scale_x != tr.sx ||
      node.scale_y != tr.sy {
      node.translate_x = tr.tx
      node.translate_y = tr.ty
      node.scale_x = tr.sx
      node.scale_y = tr.sy
      apply_node_transform(node)
    }
  }
  match visuals.chrome_mode {
    Styled => {
      if full || !(patch.background is Keep) {
        node.view.set_background_color(
          Some(rgba_to_uicolor(visuals.view.background)),
        )
      }
      if full || !(patch.corner_radii is Keep) || !(patch.clips is Keep) {
        let layer = node.view.layer()
        let rad = match visuals.view.corner_radii {
          Some(cr) => cr.tl.max(0.0)
          None => 0.0
        }
        node.corner_radius = rad
        layer.set_corner_radius(rad)
        node.view.set_clips_to_bounds(
          rad > 0.0 || visuals.view.clips || node.kind == Image,
        )
      }
      if full || !(patch.border_sides is Keep) {
        match uikit_border_from_visuals(visuals.view.border_sides) {
          Some((bw, bc)) => {
            node.has_border = true
            node.view.set_border_rgba(
              bc.r().to_double() / 255.0,
              bc.g().to_double() / 255.0,
              bc.b().to_double() / 255.0,
              bc.a().to_double() / 255.0,
              width=bw,
            )
          }
          None => {
            node.has_border = false
            let layer = node.view.layer()
            layer.set_border_width(0.0)
            layer.set_border_color(None)
          }
        }
      }
      let has_text_ctl = uikit_node_has_text_control(node)
      let font_dirty = full ||
        !(patch.font_size is Keep) ||
        !(patch.font_weight is Keep) ||
        !(patch.font_family is Keep) ||
        !(patch.italic is Keep)
      if font_dirty && has_text_ctl {
        match
          self.resolve_cached_font(
            visuals.text.font_size,
            visuals.text.font_weight,
            visuals.text.font_family,
            visuals.text.italic,
          ) {
          Some(ui_font) => {
            match node.label {
              Some(lbl) => lbl.set_font(ui_font)
              None => ()
            }
            match node.field {
              Some(tf) => tf.set_font(Some(ui_font))
              None => ()
            }
            match node.button {
              Some(btn) if node.kind != RowButton =>
                match btn.title_label() {
                  Some(lbl) => lbl.set_font(ui_font)
                  None => ()
                }
              _ => ()
            }
          }
          None => ()
        }
      }
      if (full || !(patch.text_color is Keep)) && has_text_ctl {
        let has_text_col = visuals.text.color_explicit ||
          visuals.text.color.a() > 0
        let text_col = rgba_to_uicolor(visuals.text.color)
        match node.label {
          Some(lbl) =>
            if has_text_col {
              lbl.set_text_color(text_col)
            } else {
              lbl.set_text_color(resolve_uicolor(node.color))
            }
          None => ()
        }
        match node.field {
          Some(tf) =>
            if has_text_col {
              tf.set_text_color(Some(text_col))
            } else {
              tf.set_text_color(Some(@UIKit.UIColor::label_color()))
            }
          None => ()
        }
        match node.button {
          Some(btn) if node.kind != RowButton =>
            if has_text_col {
              btn.set_title_color(
                color=text_col,
                for_state=@UIKit.UIControlState::normal(),
              )
              btn.set_tint_color(text_col)
            } else {
              let fg = if node.button_variant == "accent" ||
                node.button_variant == "primary" ||
                node.button_variant == "danger" ||
                node.button_variant == "destructive" {
                @UIKit.UIColor::white_color()
              } else {
                @UIKit.UIColor::system_blue_color()
              }
              btn.set_title_color(
                color=fg,
                for_state=@UIKit.UIControlState::normal(),
              )
              btn.set_tint_color(fg)
            }
          _ => ()
        }
      }
      if full || !(patch.text_align is Keep) {
        let align = match visuals.text.text_align {
          1 => @UIKit.NSTextAlignment(@UIKit.NS_TEXT_ALIGNMENT_CENTER)
          2 => @UIKit.NSTextAlignment(@UIKit.NS_TEXT_ALIGNMENT_RIGHT)
          3 => @UIKit.NSTextAlignment(@UIKit.NS_TEXT_ALIGNMENT_JUSTIFIED)
          _ => @UIKit.NSTextAlignment(@UIKit.NS_TEXT_ALIGNMENT_LEFT)
        }
        match node.label {
          Some(lbl) => lbl.set_text_alignment(align)
          None => ()
        }
        match node.field {
          Some(tf) => tf.set_text_alignment(align)
          None => ()
        }
      }
    }
    System(_) => {
      if full {
        // Suppress conflicting outer box fills & borders so OS controls never get double chrome.
        let layer = node.view.layer()
        node.view.set_background_color(Some(@UIKit.UIColor::clear_color()))
        node.corner_radius = 0.0
        node.has_border = false
        layer.set_corner_radius(0.0)
        layer.set_border_width(0.0)
        layer.set_border_color(None)
      }
      if full || !(patch.system is Keep) {
        match visuals.system {
          Some(sys) => {
            match sys.tint_color {
              Some(tc) => node.view.set_tint_color(rgba_to_uicolor(tc))
              None => ()
            }
            if sys.font_size > 0.0 {
              match
                self.resolve_cached_font(
                  sys.font_size,
                  sys.font_weight,
                  sys.font_family,
                  false,
                ) {
                Some(sys_font) => {
                  match node.label {
                    Some(lbl) => lbl.set_font(sys_font)
                    None => ()
                  }
                  match node.field {
                    Some(tf) => tf.set_font(Some(sys_font))
                    None => ()
                  }
                  match node.button {
                    Some(btn) if node.kind != RowButton =>
                      match btn.title_label() {
                        Some(lbl) => lbl.set_font(sys_font)
                        None => ()
                      }
                    _ => ()
                  }
                }
                None => ()
              }
            }
            match sys.text_color {
              Some(tc) => {
                let col = rgba_to_uicolor(tc)
                match node.label {
                  Some(lbl) => lbl.set_text_color(col)
                  None => ()
                }
                match node.field {
                  Some(tf) => tf.set_text_color(Some(col))
                  None => ()
                }
                match node.button {
                  Some(btn) if node.kind != RowButton =>
                    btn.set_title_color(
                      color=col,
                      for_state=@UIKit.UIControlState::normal(),
                    )
                  _ => ()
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
}

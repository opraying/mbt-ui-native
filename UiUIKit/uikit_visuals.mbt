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
    self.apply_node_chrome(node)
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
fn UIKitSurface::apply_visuals(
  self : UIKitSurface,
  node_id : Int32,
  visuals : @FabricStyle.NodeVisuals,
  _patch : @FabricStyle.VisualPatch,
) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  node.view.set_hidden(visuals.view.hidden)
  let op = if visuals.view.opacity < 0.0 {
    0.0
  } else if visuals.view.opacity > 1.0 {
    1.0
  } else {
    visuals.view.opacity
  }
  node.opacity = op
  node.view.set_alpha(op)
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
  let layer = node.view.layer()
  match visuals.chrome_mode {
    Styled => {
      node.view.set_background_color(
        Some(rgba_to_uicolor(visuals.view.background)),
      )
      let rad = match visuals.view.corner_radii {
        Some(cr) => cr.tl.max(0.0)
        None => 0.0
      }
      node.corner_radius = rad
      layer.set_corner_radius(rad)
      node.view.set_clips_to_bounds(
        rad > 0.0 || visuals.view.clips || node.kind == Image,
      )
      match uikit_border_from_visuals(visuals.view.border_sides) {
        Some((bw, bc)) => {
          node.has_border = true
          layer.set_border_width(bw)
          layer.set_border_color(Some(rgba_to_uicolor(bc).cg_color()))
        }
        None => {
          node.has_border = false
          layer.set_border_width(0.0)
          layer.set_border_color(None)
        }
      }
      let font_sz = if visuals.text.font_size > 0.0 {
        visuals.text.font_size
      } else {
        14.0
      }
      let fw = uikit_weight_from_css(visuals.text.font_weight)
      let ui_font = if fw == 0.0 {
        @UIKit.UIFont::system_font_of_size(font_sz)
      } else {
        @UIKit.UIFont::system_font_of_size_weight(font_sz, fw)
      }
      let has_text_col = visuals.text.color_explicit ||
        visuals.text.color.a() > 0
      let text_col = rgba_to_uicolor(visuals.text.color)
      match node.label {
        Some(lbl) => {
          lbl.set_font(ui_font)
          if has_text_col {
            lbl.set_text_color(text_col)
          } else {
            lbl.set_text_color(resolve_uicolor(node.color))
          }
        }
        None => ()
      }
      match node.field {
        Some(tf) => {
          tf.set_font(Some(ui_font))
          if has_text_col {
            tf.set_text_color(Some(text_col))
          } else {
            tf.set_text_color(Some(@UIKit.UIColor::label_color()))
          }
        }
        None => ()
      }
      match node.button {
        Some(btn) if node.kind != RowButton => {
          match btn.title_label() {
            Some(lbl) => lbl.set_font(ui_font)
            None => ()
          }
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
        }
        _ => ()
      }
    }
    System(_) => {
      // Suppress conflicting outer box fills & borders so OS controls never get double chrome.
      node.view.set_background_color(Some(@UIKit.UIColor::clear_color()))
      node.corner_radius = 0.0
      node.has_border = false
      layer.set_corner_radius(0.0)
      layer.set_border_width(0.0)
      layer.set_border_color(None)
      match visuals.system {
        Some(sys) => {
          match sys.tint_color {
            Some(tc) => node.view.set_tint_color(rgba_to_uicolor(tc))
            None => ()
          }
          if sys.font_size > 0.0 {
            let fw = uikit_weight_from_css(sys.font_weight)
            let sys_font = if fw == 0.0 {
              @UIKit.UIFont::system_font_of_size(sys.font_size)
            } else {
              @UIKit.UIFont::system_font_of_size_weight(sys.font_size, fw)
            }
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

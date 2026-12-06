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
  } else if w > 0 && w <= 300 {
    -0.40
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
fn AppKitSurface::resolve_cached_font(
  self : AppKitSurface,
  size : Double,
  weight : Int32,
  family : String?,
  italic : Bool,
) -> @AppKit.NSFont {
  let font_sz = if size > 0.0 { size } else { 13.0 }
  let key : AppKitFontKey = {
    size_bits: font_sz.reinterpret_as_int64(),
    weight,
    family: family.unwrap_or(""),
    italic,
  }
  match self.font_cache.get(key) {
    Some(cached) => cached
    None => {
      if self.font_cache.length() >= 256 {
        self.font_cache.clear()
      }
      let resolved = @AppKit.NSFont::resolve_styled(
        size=font_sz,
        weight=appkit_weight_from_css(weight),
        family?,
        italic~,
      )
      self.font_cache[key] = resolved
      resolved
    }
  }
}

///|
fn appkit_node_has_text_control(node : AppKitNode) -> Bool {
  node.field is Some(_) || (node.button is Some(_) && node.kind != RowButton)
}

///|
fn AppKitSurface::apply_visuals(
  self : AppKitSurface,
  node_id : Int32,
  visuals : @FabricStyle.NodeVisuals,
  patch : @FabricStyle.VisualPatch,
) -> Unit {
  guard self.nodes.get(node_id) is Some(node) else { return }
  self.apply_visuals_on_node(node, visuals, patch)
}

///|
#inline(never)
fn AppKitSurface::apply_visuals_on_node(
  self : AppKitSurface,
  node : AppKitNode,
  visuals : @FabricStyle.NodeVisuals,
  patch : @FabricStyle.VisualPatch,
) -> Unit {
  let full = !node.visuals_applied || !(patch.chrome_mode is Keep)
  node.visuals_applied = true
  let target = surface_target_view(node)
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
    node.view.set_alpha_value(op)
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
      apply_transformed_frame(node)
    }
  }
  match visuals.chrome_mode {
    Styled => {
      if full {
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
        match node.border_box {
          Some(bx) => {
            bx.as_nsview().remove_from_superview()
            node.border_box = None
          }
          None => ()
        }
      }
      if full || !(patch.background is Keep) {
        let bg = visuals.view.background
        target.set_background_rgba(
          bg.r().to_double() / 255.0,
          bg.g().to_double() / 255.0,
          bg.b().to_double() / 255.0,
          bg.a().to_double() / 255.0,
        )
      }
      if full || !(patch.corner_radii is Keep) || !(patch.clips is Keep) {
        let rad = match visuals.view.corner_radii {
          Some(cr) => cr.tl.max(0.0)
          None => 0.0
        }
        let clips = rad > 0.0 || visuals.view.clips || node.kind == Image
        node.corner_radius = rad
        target.set_corner_radius(rad, masks_to_bounds=clips)
        target.set_clips_to_bounds(clips)
      }
      if full || !(patch.border_sides is Keep) {
        match node.border_box {
          Some(bx) => {
            bx.as_nsview().remove_from_superview()
            node.border_box = None
          }
          None => ()
        }
        match appkit_border_from_visuals(visuals.view.border_sides) {
          Some((bw, bc)) => {
            node.has_border = true
            target.set_border_rgba(
              bc.r().to_double() / 255.0,
              bc.g().to_double() / 255.0,
              bc.b().to_double() / 255.0,
              bc.a().to_double() / 255.0,
              width=bw,
            )
          }
          None => {
            node.has_border = false
            target.set_border_rgba(0.0, 0.0, 0.0, 0.0, width=0.0)
          }
        }
      }
      let has_text_ctl = appkit_node_has_text_control(node)
      let font_dirty = full ||
        !(patch.font_size is Keep) ||
        !(patch.font_weight is Keep) ||
        !(patch.font_family is Keep) ||
        !(patch.italic is Keep)
      if font_dirty && has_text_ctl {
        let ns_font = self.resolve_cached_font(
          visuals.text.font_size,
          visuals.text.font_weight,
          visuals.text.font_family,
          visuals.text.italic,
        )
        match node.field {
          Some(tf) => tf.as_nscontrol().set_font(Some(ns_font))
          None => ()
        }
        match node.button {
          Some(btn) if node.kind != RowButton =>
            btn.as_nscontrol().set_font(Some(ns_font))
          _ => ()
        }
      }
      if (full || !(patch.text_color is Keep)) && has_text_ctl {
        let has_text_col = visuals.text.color_explicit ||
          visuals.text.color.a() > 0
        match node.field {
          Some(tf) =>
            if has_text_col {
              tf.set_text_color(Some(rgba_to_nscolor(visuals.text.color)))
            } else {
              tf.set_text_color(Some(resolve_color(node.color)))
            }
          None => ()
        }
        match node.button {
          Some(btn) if node.kind != RowButton =>
            if has_text_col {
              btn.set_content_tint_color(
                Some(rgba_to_nscolor(visuals.text.color)),
              )
            } else {
              btn.set_content_tint_color(None)
            }
          _ => ()
        }
      }
      if full || !(patch.text_align is Keep) {
        match node.field {
          Some(tf) => {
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
      }
    }
    System(_) => {
      if full {
        // Suppress conflicting outer box fills & borders so OS controls never get double bezels.
        target.set_background_rgba(0.0, 0.0, 0.0, 0.0)
        node.corner_radius = 0.0
        node.has_border = false
        target.set_corner_radius(0.0, masks_to_bounds=false)
        target.set_clips_to_bounds(false)
        target.set_border_rgba(0.0, 0.0, 0.0, 0.0, width=0.0)
        match node.border_box {
          Some(bx) => {
            bx.as_nsview().remove_from_superview()
            node.border_box = None
          }
          None => ()
        }
      }
      if full || !(patch.system is Keep) {
        match visuals.system {
          Some(sys) => {
            let cs = map_ns_control_size(sys.control_size)
            let sys_font = self.resolve_cached_font(
              sys.font_size,
              sys.font_weight,
              sys.font_family,
              false,
            )
            match node.button {
              Some(btn) => {
                btn.as_nscontrol().set_control_size(cs)
                match sys.kind {
                  Button(bezel) if node.kind != Checkbox &&
                    node.kind != RowButton => {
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
                  Some(tc) =>
                    btn.set_content_tint_color(Some(rgba_to_nscolor(tc)))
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
                  None =>
                    tf.set_text_color(Some(@AppKit.NSColor::label_color()))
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

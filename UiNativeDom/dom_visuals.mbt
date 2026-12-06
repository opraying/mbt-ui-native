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
    match visuals.view.pointer_events {
      Some(pe) => pe.to_web_css()
      None => ""
    },
  )
  set_style(
    outer,
    "cursor",
    match visuals.view.cursor {
      Some(c) => c.to_css()
      None => ""
    },
  )
  set_style(
    outer,
    "touchAction",
    if visuals.view.touch_action.is_specified() {
      visuals.view.touch_action.to_css()
    } else {
      ""
    },
  )
  match visuals.chrome_mode {
    Styled => {
      set_style(outer, "appearance", "none")
      set_style(outer, "accentColor", "")
      set_style(outer, "backgroundColor", dom_rgba_css(visuals.view.background))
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
          set_style(
            outer,
            "outline",
            "\{o.width}px \{o.style.name()} \{dom_rgba_css(oc)}",
          )
          set_style(outer, "outlineOffset", "\{o.offset}px")
        }
        _ => {
          set_style(outer, "outline", "")
          set_style(outer, "outlineOffset", "")
        }
      }
      if node.kind != Scroll {
        set_style(
          outer,
          "overflow",
          if visuals.view.clips {
            "hidden"
          } else {
            ""
          },
        )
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
        if visuals.text.italic {
          "italic"
        } else {
          ""
        },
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
            if sys.font_size > 0.0 {
              "\{sys.font_size}px"
            } else {
              ""
            },
          )
          set_style(
            outer,
            "fontWeight",
            if sys.font_weight > 0 {
              sys.font_weight.to_string()
            } else {
              ""
            },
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

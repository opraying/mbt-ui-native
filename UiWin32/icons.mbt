///|
/// Map an SF Symbol name to a Segoe Fluent Icons glyph codepoint string (or a
/// crisp Unicode fallback when rendered with Segoe UI / fallback fonts).
///
/// The returned tuple `(segoe_fluent_glyph, unicode_fallback)` allows Win32
/// labels/buttons to pick the Segoe Fluent Icons Private Use Area glyph when
/// using the `Segoe Fluent Icons` / `Segoe MDL2 Assets` font, or fall back to
/// universally supported Unicode symbols on standard `Segoe UI` controls.
pub fn sf_symbol_to_segoe_pair(symbol : String) -> (String, String) {
  match symbol {
    "" => ("", "")
    // Navigation & actions
    "plus" | "plus.circle" | "plus.circle.fill" => ("\u{E710}", "+")
    "minus" | "minus.circle" | "minus.circle.fill" => ("\u{E738}", "\u{2212}")
    "xmark" | "xmark.circle" | "xmark.circle.fill" => ("\u{E711}", "\u{2715}")
    "checkmark" | "checkmark.circle" | "checkmark.circle.fill" =>
      ("\u{E73E}", "\u{2713}")
    "circle.lefthalf.filled" => ("\u{EA3A}", "\u{25D0}")
    "circle.dotted" | "circle" => ("\u{EA3A}", "\u{25CB}")
    "chevron.left" | "arrow.left" => ("\u{E76B}", "\u{2039}")
    "chevron.right" | "arrow.right" => ("\u{E76C}", "\u{203A}")
    "chevron.up" | "arrow.up" => ("\u{E70E}", "\u{25B4}")
    "chevron.down" | "arrow.down" => ("\u{E70D}", "\u{25BE}")
    "arrow.clockwise" | "arrow.triangle.2.circlepath" =>
      ("\u{E72C}", "\u{21BB}")
    "magnifyingglass" => ("\u{E721}", "\u{2315}")
    "line.3.horizontal" | "sidebar.left" => ("\u{E700}", "\u{2630}")
    "ellipsis" | "ellipsis.circle" => ("\u{E712}", "\u{2026}")
    "slider.horizontal.3" => ("\u{E9E9}", "\u{2699}")
    "gear" | "gearshape" | "gearshape.fill" => ("\u{E713}", "\u{2699}")
    // Documents, folders & editing
    "doc" | "doc.text" | "doc.text.fill" => ("\u{E8A5}", "\u{25A4}")
    "doc.on.doc" | "doc.on.clipboard" => ("\u{E8C8}", "\u{2398}")
    "folder" | "folder.fill" => ("\u{E8B7}", "\u{25A3}")
    "archivebox" | "archivebox.fill" => ("\u{E7B8}", "\u{25A2}")
    "trash" | "trash.fill" => ("\u{E74D}", "\u{2716}")
    "pencil" | "square.and.pencil" => ("\u{E70F}", "\u{270E}")
    "square.and.arrow.down" | "tray.and.arrow.down" => ("\u{E74E}", "\u{2193}")
    "square.and.arrow.up" => ("\u{E72D}", "\u{2197}")
    "paperclip" => ("\u{E723}", "\u{2387}")
    "link" => ("\u{E71B}", "\u{26D3}")
    "pin" | "pin.fill" => ("\u{E718}", "\u{25C6}")
    "bookmark" | "bookmark.fill" => ("\u{E8A4}", "\u{2605}")
    "star" | "star.fill" => ("\u{E734}", "\u{2605}")
    "heart" | "heart.fill" => ("\u{EB51}", "\u{2665}")
    "tag" | "tag.fill" => ("\u{E8EC}", "#")
    "tray" | "tray.fill" | "tray.full" => ("\u{E715}", "\u{25A1}")
    // Travel & notebook spaces
    "mountain.2" | "mountain.2.fill" => ("\u{E909}", "\u{25B2}")
    "tram" | "tram.fill" => ("\u{EB4D}", "\u{25A0}")
    "ferry" | "ferry.fill" => ("\u{E709}", "\u{25C7}")
    "fork.knife" => ("\u{ED56}", "\u{2726}")
    "map" | "map.fill" => ("\u{E707}", "\u{25C8}")
    "compass.drawing" | "safari" => ("\u{E707}", "\u{25CE}")
    // Communication & status
    "bell" | "bell.fill" => ("\u{EA8F}", "\u{25CF}")
    "envelope" | "envelope.fill" => ("\u{E715}", "\u{2709}")
    "bubble.left" | "message" | "message.fill" => ("\u{E8BD}", "\u{25CB}")
    "person" | "person.fill" | "person.circle" => ("\u{E77B}", "\u{25CF}")
    "person.2" | "person.2.fill" => ("\u{E716}", "\u{25CF}")
    "info.circle" | "info.circle.fill" => ("\u{E946}", "\u{2139}")
    "exclamationmark.triangle" | "exclamationmark.triangle.fill" =>
      ("\u{E7BA}", "\u{26A0}")
    "exclamationmark.circle" | "exclamationmark.octagon" => ("\u{E783}", "!")
    "questionmark.circle" => ("\u{E897}", "?")
    "lock" | "lock.fill" => ("\u{E72E}", "\u{25A0}")
    "lock.open" | "lock.open.fill" => ("\u{E785}", "\u{25A1}")
    "eye" | "eye.fill" => ("\u{E7B3}", "\u{25CE}")
    "eye.slash" | "eye.slash.fill" => ("\u{ED1A}", "\u{25CB}")
    // Media & controls
    "play" | "play.fill" => ("\u{E768}", "\u{25B6}")
    "pause" | "pause.fill" => ("\u{E769}", "\u{23F8}")
    "stop" | "stop.fill" => ("\u{E71A}", "\u{25A0}")
    "speaker.wave.2" | "speaker.wave.3" => ("\u{E767}", "\u{266A}")
    "speaker.slash" => ("\u{E74F}", "\u{2715}")
    "sun.max" | "sun.max.fill" => ("\u{E706}", "\u{2600}")
    "moon" | "moon.fill" => ("\u{E708}", "\u{263E}")
    "sparkles" | "wand.and.stars" => ("\u{E734}", "\u{2728}")
    "bolt" | "bolt.fill" => ("\u{E945}", "\u{26A1}")
    "clock" | "clock.fill" => ("\u{E823}", "\u{25F7}")
    "calendar" => ("\u{E787}", "\u{25A6}")
    "globe" => ("\u{E774}", "\u{25CE}")
    "wifi" => ("\u{E701}", "\u{25D4}")
    "house" | "house.fill" => ("\u{E80F}", "\u{2302}")
    "terminal" | "chevron.left.forwardslash.chevron.right" =>
      ("\u{E756}", ">_")
    "cpu" | "memorychip" => ("\u{E950}", "\u{25A3}")
    "chart.bar" | "chart.bar.fill" => ("\u{E9D2}", "\u{25AE}")
    "list.bullet" | "checklist" => ("\u{E8FD}", "\u{2611}")
    "square.grid.2x2" => ("\u{F0E2}", "\u{25A6}")
    "textformat.size" => ("\u{E8D2}", "Aa")
    other => (other, other)
  }
}

///|
/// Map an SF Symbol name to a Unicode fallback glyph suitable for standard
/// `Segoe UI` Win32 controls (buttons, labels, menu buttons).
pub fn sf_symbol_to_unicode_fallback(symbol : String) -> String {
  sf_symbol_to_segoe_pair(symbol).1
}

///|
/// Map an SF Symbol name to a Segoe Fluent Icons PUA glyph string.
pub fn sf_symbol_to_segoe_glyph(symbol : String) -> String {
  sf_symbol_to_segoe_pair(symbol).0
}

///|
/// Resolve a `@UiNative.SurfaceToken` to a Win32 `COLORREF` (`0x00BBGGRR`)
/// in Light or Dark mode. Returns `None` for transparent `SurfaceToken::None`.
pub fn win32_surface_colorref(
  tok : @UiNative.SurfaceToken,
  dark~ : Bool = false,
) -> UInt32? {
  if dark {
    match tok {
      None => Option::None
      Window => Some(@Wingdi.rgb(32, 32, 32))
      Sidebar => Some(@Wingdi.rgb(39, 39, 42))
      Toolbar => Some(@Wingdi.rgb(44, 44, 46))
      Card => Some(@Wingdi.rgb(45, 45, 48))
      SelectedRow => Some(@Wingdi.rgb(42, 69, 102))
      SubtleCard => Some(@Wingdi.rgb(52, 52, 56))
      Banner => Some(@Wingdi.rgb(35, 59, 86))
      Popover => Some(@Wingdi.rgb(48, 48, 52))
    }
  } else {
    match tok {
      None => Option::None
      Window => Some(@Wingdi.rgb(243, 243, 243))
      Sidebar => Some(@Wingdi.rgb(238, 240, 244))
      Toolbar => Some(@Wingdi.rgb(249, 249, 249))
      Card => Some(@Wingdi.rgb(255, 255, 255))
      SelectedRow => Some(@Wingdi.rgb(218, 232, 249))
      SubtleCard => Some(@Wingdi.rgb(235, 237, 240))
      Banner => Some(@Wingdi.rgb(227, 240, 252))
      Popover => Some(@Wingdi.rgb(255, 255, 255))
    }
  }
}

///|
/// Resolve a `@UiNative.ColorToken` to a Win32 `COLORREF` (`0x00BBGGRR`)
/// in Light or Dark mode.
pub fn win32_color_token_colorref(
  tok : @UiNative.ColorToken,
  dark~ : Bool = false,
) -> UInt32 {
  if dark {
    match tok {
      Primary => @Wingdi.rgb(245, 245, 247)
      Secondary => @Wingdi.rgb(174, 174, 178)
      Tertiary => @Wingdi.rgb(126, 126, 132)
      Accent => @Wingdi.rgb(96, 179, 255)
      Blue => @Wingdi.rgb(96, 179, 255)
      Green => @Wingdi.rgb(78, 201, 124)
      Orange => @Wingdi.rgb(255, 169, 77)
      Teal => @Wingdi.rgb(79, 209, 217)
      Purple => @Wingdi.rgb(191, 148, 255)
      Pink => @Wingdi.rgb(255, 126, 179)
      Danger => @Wingdi.rgb(255, 107, 107)
    }
  } else {
    match tok {
      Primary => @Wingdi.rgb(28, 28, 30)
      Secondary => @Wingdi.rgb(99, 99, 102)
      Tertiary => @Wingdi.rgb(142, 142, 147)
      Accent => @Wingdi.rgb(0, 103, 192)
      Blue => @Wingdi.rgb(0, 103, 192)
      Green => @Wingdi.rgb(15, 123, 15)
      Orange => @Wingdi.rgb(196, 85, 0)
      Teal => @Wingdi.rgb(0, 120, 130)
      Purple => @Wingdi.rgb(116, 77, 169)
      Pink => @Wingdi.rgb(194, 48, 120)
      Danger => @Wingdi.rgb(196, 43, 28)
    }
  }
}

///|
/// Resolve the Win32 `COLORREF` border stroke color for Light or Dark mode.
pub fn win32_border_colorref(dark~ : Bool = false) -> UInt32 {
  if dark {
    @Wingdi.rgb(68, 68, 72)
  } else {
    @Wingdi.rgb(212, 214, 218)
  }
}

///|
/// Convert `@UiNative.FontWeight` to a Win32 GDI `LOGFONTW.lfWeight` value.
pub fn win32_font_weight(weight : @UiNative.FontWeight) -> Int32 {
  match weight {
    Regular => 400
    Medium => 500
    Semibold => 600
    Bold => 700
  }
}

///|
/// Convert device-independent pixels (`dp`) to physical Win32 pixels (`px`)
/// using `dpi_scale` (`GetDpiForWindow(hwnd) / 96.0`).
pub fn dpi_scale_px(dp : Double, dpi_scale : Double) -> Int32 {
  let scale = if dpi_scale > 0.0 { dpi_scale } else { 1.0 }
  (dp * scale).round().to_int()
}

///|
/// Convert physical Win32 pixels (`px`) to device-independent pixels (`dp`)
/// using `dpi_scale` (`GetDpiForWindow(hwnd) / 96.0`).
pub fn px_to_dp(px : Int32, dpi_scale : Double) -> Double {
  let scale = if dpi_scale > 0.0 { dpi_scale } else { 1.0 }
  px.to_double() / scale
}

///|
/// Compute the final Win32 `MoveWindow` pixel rectangle `(x, y, w, h)` from
/// Taffy layout frame `(x, y, w, h)` in `dp`, animation transforms
/// (`translate_x`, `translate_y`, `scale_x`, `scale_y`), parent scroll offset
/// (`scroll_x`, `scroll_y`), and per-window `dpi_scale`.
pub fn compute_win32_frame_px(
  x~ : Double,
  y~ : Double,
  w~ : Double,
  h~ : Double,
  translate_x~ : Double = 0.0,
  translate_y~ : Double = 0.0,
  scale_x~ : Double = 1.0,
  scale_y~ : Double = 1.0,
  scroll_x~ : Double = 0.0,
  scroll_y~ : Double = 0.0,
  dpi_scale~ : Double = 1.0,
) -> (Int32, Int32, Int32, Int32) {
  let sx = if scale_x > 0.0 { scale_x } else { 1.0 }
  let sy = if scale_y > 0.0 { scale_y } else { 1.0 }
  let sw = w * sx
  let sh = h * sy
  let fx = x + translate_x - scroll_x + (w - sw) * 0.5
  let fy = y + translate_y - scroll_y + (h - sh) * 0.5
  let px_x = dpi_scale_px(fx, dpi_scale)
  let px_y = dpi_scale_px(fy, dpi_scale)
  let px_w = dpi_scale_px(sw, dpi_scale).max(0)
  let px_h = dpi_scale_px(sh, dpi_scale).max(0)
  (px_x, px_y, px_w, px_h)
}

///|
/// Clamp a scroll offset to `[0.0, max(0.0, content_len - viewport_len)]`.
pub fn clamp_scroll_offset(
  offset : Double,
  content_len : Double,
  viewport_len : Double,
) -> Double {
  let max_off = (content_len - viewport_len).max(0.0)
  if offset < 0.0 {
    0.0
  } else if offset > max_off {
    max_off
  } else {
    offset
  }
}

///|
/// Parse `(width, height)` in pixels from raw BMP (`BM`) or PNG (`\x89PNG`)
/// image bytes without requiring external decoders. Returns `None` if unrecognized.
pub fn parse_image_dimensions(bytes : Bytes) -> (Int32, Int32)? {
  let len = bytes.length()
  // PNG: 8-byte signature + IHDR chunk (length 4 + "IHDR" 4 + width 4 + height 4 = 24 bytes)
  if len >= 24 &&
    bytes[0] == b'\x89' &&
    bytes[1] == b'P' &&
    bytes[2] == b'N' &&
    bytes[3] == b'G' &&
    bytes[4] == b'\x0D' &&
    bytes[5] == b'\x0A' &&
    bytes[6] == b'\x1A' &&
    bytes[7] == b'\x0A' &&
    bytes[12] == b'I' &&
    bytes[13] == b'H' &&
    bytes[14] == b'D' &&
    bytes[15] == b'R' {
    let w = (bytes[16].to_int() << 24) |
      (bytes[17].to_int() << 16) |
      (bytes[18].to_int() << 8) |
      bytes[19].to_int()
    let h = (bytes[20].to_int() << 24) |
      (bytes[21].to_int() << 16) |
      (bytes[22].to_int() << 8) |
      bytes[23].to_int()
    if w > 0 && h > 0 {
      return Some((w, h))
    }
  }
  // BMP: "BM" header (14 bytes) + BITMAPINFOHEADER (>= 40 bytes, width@18, height@22 LE i32)
  if len >= 26 && bytes[0] == b'B' && bytes[1] == b'M' {
    let w = bytes[18].to_int() |
      (bytes[19].to_int() << 8) |
      (bytes[20].to_int() << 16) |
      (bytes[21].to_int() << 24)
    let raw_h = bytes[22].to_int() |
      (bytes[23].to_int() << 8) |
      (bytes[24].to_int() << 16) |
      (bytes[25].to_int() << 24)
    let h = if raw_h < 0 { -raw_h } else { raw_h }
    if w > 0 && h > 0 {
      return Some((w, h))
    }
  }
  None
}

///|
/// Host-safe deterministic intrinsic text measurement in `dp` (used as fallback
/// off Windows or when a GDI DC is unavailable).
pub fn measure_text_fallback(
  text : String,
  font_size : Double,
  weight : @UiNative.FontWeight,
  max_width : Double?,
  multiline : Bool,
) -> (Double, Double) {
  let fs = if font_size > 0.0 { font_size } else { 13.0 }
  let weight_factor = match weight {
    Regular => 0.56
    Medium => 0.58
    Semibold => 0.60
    Bold => 0.62
  }
  let char_w = fs * weight_factor
  let line_h = (fs * 1.4).ceil()
  if text.is_empty() {
    return (0.0, line_h)
  }
  let mut longest_line = 0.0
  let mut line_count = 0
  for part in text.split("\n") {
    let chars = part.iter().count()
    let lw = chars.to_double() * char_w
    if multiline {
      match max_width {
        Some(mw) if mw > 0.0 && lw > mw => {
          let wrapped = (lw / mw).ceil().to_int().max(1)
          line_count += wrapped
          if mw > longest_line {
            longest_line = mw
          }
        }
        _ => {
          line_count += 1
          if lw > longest_line {
            longest_line = lw
          }
        }
      }
    } else {
      line_count += 1
      if lw > longest_line {
        longest_line = lw
      }
    }
  }
  let total_lines = line_count.max(1)
  let raw_w = longest_line.ceil()
  let final_w = match max_width {
    Some(mw) if mw > 0.0 && raw_w > mw => mw
    _ => raw_w
  }
  (final_w, total_lines.to_double() * line_h)
}

///|
/// Normalize a Win32 virtual key code (`VK_*`) to a standard cross-platform
/// `NativeEvent::KeyDown` key name.
pub fn normalize_win32_vk(vk : UInt32) -> String {
  match vk {
    0x0DU => "Enter"
    0x1BU => "Escape"
    0x09U => "Tab"
    0x08U => "Backspace"
    0x2EU => "Delete"
    0x26U => "ArrowUp"
    0x28U => "ArrowDown"
    0x25U => "ArrowLeft"
    0x27U => "ArrowRight"
    0x24U => "Home"
    0x23U => "End"
    0x21U => "PageUp"
    0x22U => "PageDown"
    0x20U => " "
    _ =>
      if vk >= 0x30U && vk <= 0x39U {
        Int::unsafe_to_char(vk.reinterpret_as_int()).to_string()
      } else if vk >= 0x41U && vk <= 0x5AU {
        Int::unsafe_to_char(vk.reinterpret_as_int() + 32).to_string()
      } else {
        ""
      }
  }
}

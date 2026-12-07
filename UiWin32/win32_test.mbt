///|
/// Host-safe unit tests for `UiWin32`:
/// - Per-monitor DPI scaling math (`dpi_scale_px`, `px_to_dp`, `dpi_to_scale`)
/// - Win32 `COLORREF` Light & Dark semantic palettes
/// - Segoe Fluent Icons & Unicode fallback symbol mapping
/// - Frame layout + translate + scale + scroll offset math
/// - Raw BMP & PNG image dimension parsing
/// - Intrinsic text measurement & Win32 VK normalization
/// - Graceful `Win32Failure::is_unavailable()` skip on non-Windows hosts

///|
test "dpi scaling at 100%, 150%, 200%" {
  assert_eq(@Winuser.dpi_to_scale(96U), 1.0)
  assert_eq(@Winuser.dpi_to_scale(144U), 1.5)
  assert_eq(@Winuser.dpi_to_scale(192U), 2.0)
  assert_eq(@UiWin32.dpi_scale_px(100.0, 1.0), 100)
  assert_eq(@UiWin32.dpi_scale_px(100.0, 1.5), 150)
  assert_eq(@UiWin32.dpi_scale_px(13.5, 2.0), 27)
  assert_eq(@UiWin32.px_to_dp(150, 1.5), 100.0)
  assert_eq(@UiWin32.px_to_dp(200, 2.0), 100.0)
  // Zero/negative scale safely falls back to 1.0
  assert_eq(@UiWin32.dpi_scale_px(42.0, 0.0), 42)
  assert_eq(@UiWin32.px_to_dp(42, 0.0), 42.0)
}

///|
test "win32 colorref light and dark palettes" {
  // SurfaceToken::None is transparent in both themes
  assert_eq(@UiWin32.win32_surface_colorref(None, dark=false), None)
  assert_eq(@UiWin32.win32_surface_colorref(None, dark=true), None)
  // Light vs Dark surface tokens produce distinct Win32 COLORREFs (0x00BBGGRR)
  let light_win = @UiWin32.win32_surface_colorref(Window, dark=false)
  let dark_win = @UiWin32.win32_surface_colorref(Window, dark=true)
  assert_true(light_win is Some(_))
  assert_true(dark_win is Some(_))
  assert_true(light_win != dark_win)
  assert_eq(
    @UiWin32.win32_surface_colorref(Card, dark=false),
    Some(@Wingdi.rgb(255, 255, 255)),
  )
  assert_eq(
    @UiWin32.win32_surface_colorref(Card, dark=true),
    Some(@Wingdi.rgb(45, 45, 48)),
  )
  assert_true(
    @UiWin32.win32_surface_colorref(SelectedRow, dark=false) !=
    @UiWin32.win32_surface_colorref(SelectedRow, dark=true),
  )
  // Semantic text / accent colors differ cleanly between Light & Dark
  let light_fg = @UiWin32.win32_color_token_colorref(Primary, dark=false)
  let dark_fg = @UiWin32.win32_color_token_colorref(Primary, dark=true)
  assert_true(light_fg != dark_fg)
  let light_accent = @UiWin32.win32_color_token_colorref(Accent, dark=false)
  let dark_accent = @UiWin32.win32_color_token_colorref(Accent, dark=true)
  assert_true(light_accent != dark_accent)
  assert_true(
    @UiWin32.win32_border_colorref(dark=false) !=
    @UiWin32.win32_border_colorref(dark=true),
  )
  // Font weight mapping
  assert_eq(@UiWin32.win32_font_weight(Regular), 400)
  assert_eq(@UiWin32.win32_font_weight(Medium), 500)
  assert_eq(@UiWin32.win32_font_weight(Semibold), 600)
  assert_eq(@UiWin32.win32_font_weight(Bold), 700)
}

///|
test "segoe fluent and unicode fallback symbol mapping" {
  assert_eq(@UiWin32.sf_symbol_to_segoe_pair(""), ("", ""))
  assert_eq(@UiWin32.sf_symbol_to_segoe_glyph("plus"), "\u{E710}")
  assert_eq(@UiWin32.sf_symbol_to_unicode_fallback("plus"), "+")
  assert_eq(
    @UiWin32.sf_symbol_to_segoe_glyph("checkmark.circle.fill"),
    "\u{E73E}",
  )
  assert_eq(
    @UiWin32.sf_symbol_to_unicode_fallback("checkmark.circle.fill"),
    "\u{2713}",
  )
  assert_eq(@UiWin32.sf_symbol_to_segoe_glyph("magnifyingglass"), "\u{E721}")
  assert_eq(@UiWin32.sf_symbol_to_segoe_glyph("sidebar.left"), "\u{E700}")
  assert_eq(@UiWin32.sf_symbol_to_unicode_fallback("textformat.size"), "Aa")
  // Unknown symbol passes through untouched
  assert_eq(
    @UiWin32.sf_symbol_to_segoe_pair("custom-glyph"),
    ("custom-glyph", "custom-glyph"),
  )
}

///|
test "frame offset, animation translate/scale, scroll clamp, and dpi math" {
  // Base 1x frame with translate
  let f1 = @UiWin32.compute_win32_frame_px(
    x=10.0,
    y=20.0,
    w=200.0,
    h=40.0,
    translate_x=15.0,
    translate_y=-5.0,
    dpi_scale=1.0,
  )
  assert_eq(f1, (25, 15, 200, 40))
  // Centered scale (0.5x on 200x40 shifts origin by +50,+10) + scroll offset + 1.5x DPI
  let f2 = @UiWin32.compute_win32_frame_px(
    x=100.0,
    y=200.0,
    w=200.0,
    h=40.0,
    translate_x=10.0,
    translate_y=20.0,
    scale_x=0.5,
    scale_y=0.5,
    scroll_x=20.0,
    scroll_y=30.0,
    dpi_scale=1.5,
  )
  // fx = 100 + 10 - 20 + 50 = 140 -> *1.5 = 210
  // fy = 200 + 20 - 30 + 10 = 200 -> *1.5 = 300
  // sw = 100 -> *1.5 = 150, sh = 20 -> *1.5 = 30
  assert_eq(f2, (210, 300, 150, 30))
  // Scroll clamping
  assert_eq(@UiWin32.clamp_scroll_offset(-25.0, 1000.0, 400.0), 0.0)
  assert_eq(@UiWin32.clamp_scroll_offset(250.0, 1000.0, 400.0), 250.0)
  assert_eq(@UiWin32.clamp_scroll_offset(900.0, 1000.0, 400.0), 600.0)
  assert_eq(@UiWin32.clamp_scroll_offset(50.0, 200.0, 400.0), 0.0)
}

///|
test "parse PNG and BMP image dimensions" {
  // Minimal 24-byte PNG header (width=320, height=180)
  let png_buf = FixedArray::make(24, b'\x00')
  png_buf[0] = b'\x89'
  png_buf[1] = b'P'
  png_buf[2] = b'N'
  png_buf[3] = b'G'
  png_buf[4] = b'\x0D'
  png_buf[5] = b'\x0A'
  png_buf[6] = b'\x1A'
  png_buf[7] = b'\x0A'
  png_buf[12] = b'I'
  png_buf[13] = b'H'
  png_buf[14] = b'D'
  png_buf[15] = b'R'
  // 320 = 0x00000140
  png_buf[18] = b'\x01'
  png_buf[19] = b'\x40'
  // 180 = 0x000000B4
  png_buf[23] = b'\xB4'
  assert_eq(
    @UiWin32.parse_image_dimensions(Bytes::from_array(png_buf)),
    Some((320, 180)),
  )
  // Minimal 26-byte BMP header (width=64, height=-48 top-down -> 48)
  let bmp_buf = FixedArray::make(26, b'\x00')
  bmp_buf[0] = b'B'
  bmp_buf[1] = b'M'
  bmp_buf[18] = b'\x40' // 64 LE
  // -48 = 0xFFFFFFD0 LE
  bmp_buf[22] = b'\xD0'
  bmp_buf[23] = b'\xFF'
  bmp_buf[24] = b'\xFF'
  bmp_buf[25] = b'\xFF'
  assert_eq(
    @UiWin32.parse_image_dimensions(Bytes::from_array(bmp_buf)),
    Some((64, 48)),
  )
  // Unrecognized bytes return None
  assert_eq(@UiWin32.parse_image_dimensions(b"not-an-image"), None)
}

///|
test "text measurement fallback and virtual key normalization" {
  let (w1, h1) = @UiWin32.measure_text_fallback(
    "Hello Win32",
    14.0,
    Regular,
    None,
    false,
  )
  assert_true(w1 > 50.0 && h1 >= 19.0)
  let (w2, h2) = @UiWin32.measure_text_fallback(
    "A long paragraph that should wrap cleanly across multiple lines in Win32.",
    14.0,
    Regular,
    Some(120.0),
    true,
  )
  assert_true(w2 <= 120.0 && h2 > h1 * 2.0)
  assert_eq(@UiWin32.normalize_win32_vk(0x0DU), "Enter")
  assert_eq(@UiWin32.normalize_win32_vk(0x1BU), "Escape")
  assert_eq(@UiWin32.normalize_win32_vk(0x26U), "ArrowUp")
  assert_eq(@UiWin32.normalize_win32_vk(0x41U), "a")
}

///|
test "graceful host skip when Win32 HWND unavailable on non-Windows host" {
  let mut mounted_ok = false
  let mut skipped_unavailable = false
  @Winuser.run_app("UiWin32Test", on_create=win => {
    let hub = @UiNative.DeviceHub::new(initial={
      ..@UiNative.DeviceState::default(),
      safe_area: @UiNative.Insets::make(
        top=59.0,
        right=0.0,
        bottom=34.0,
        left=0.0,
      ),
    })
    let surface = @UiWin32.Win32Surface::new(win, device_hub=hub)
    mounted_ok = surface.root_id() == 0 &&
      hub.state().safe_area == @UiNative.Insets::zero()
    surface.close()
    win.close()
  }) catch {
    e =>
      if e.is_unavailable() {
        skipped_unavailable = true
      } else {
        abort("unexpected Win32Failure: \{e}")
      }
  }
  assert_true(mounted_ok || skipped_unavailable)
}

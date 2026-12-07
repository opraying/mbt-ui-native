///|
test "dp_to_px and px_to_dp scaling across Android densities" {
  assert_eq(@UiAndroid.dp_to_px(16.0, 1.0), 16)
  assert_eq(@UiAndroid.dp_to_px(16.0, 2.0), 32)
  assert_eq(@UiAndroid.dp_to_px(16.0, 2.75), 44)
  assert_eq(@UiAndroid.dp_to_px(12.5, 3.0), 38)
  // Zero / negative densities safely fall back to 1.0
  assert_eq(@UiAndroid.dp_to_px(20.0, 0.0), 20)
  assert_eq(@UiAndroid.dp_to_px(20.0, -2.0), 20)
  assert_eq(@UiAndroid.px_to_dp(48, 3.0), 16.0)
  assert_eq(@UiAndroid.px_to_dp(32, 0.0), 32.0)
}

///|
test "MeasureSpec bit-packing round-trips size and mode" {
  let unspec = @UiAndroid.measure_spec_make(
    0,
    @AndroidView.View_MeasureSpec_UNSPECIFIED,
  )
  assert_eq(
    @UiAndroid.measure_spec_mode(unspec),
    @AndroidView.View_MeasureSpec_UNSPECIFIED,
  )
  assert_eq(@UiAndroid.measure_spec_size(unspec), 0)

  let at_most = @UiAndroid.measure_spec_make(
    1080,
    @AndroidView.View_MeasureSpec_AT_MOST,
  )
  assert_eq(
    @UiAndroid.measure_spec_mode(at_most),
    @AndroidView.View_MeasureSpec_AT_MOST,
  )
  assert_eq(@UiAndroid.measure_spec_size(at_most), 1080)

  let exact = @UiAndroid.measure_spec_make(
    720,
    @AndroidView.View_MeasureSpec_EXACTLY,
  )
  assert_eq(
    @UiAndroid.measure_spec_mode(exact),
    @AndroidView.View_MeasureSpec_EXACTLY,
  )
  assert_eq(@UiAndroid.measure_spec_size(exact), 720)

  // Negative size clamps to 0 while preserving mode bits
  let neg = @UiAndroid.measure_spec_make(
    -42,
    @AndroidView.View_MeasureSpec_AT_MOST,
  )
  assert_eq(
    @UiAndroid.measure_spec_mode(neg),
    @AndroidView.View_MeasureSpec_AT_MOST,
  )
  assert_eq(@UiAndroid.measure_spec_size(neg), 0)
}

///|
test "Light and Dark ARGB token palettes are distinct and opaque" {
  assert_eq(@UiAndroid.surface_argb(None, dark=false), 0)
  assert_eq(@UiAndroid.surface_argb(None, dark=true), 0)
  let light_win = @UiAndroid.surface_argb(Window, dark=false)
  let dark_win = @UiAndroid.surface_argb(Window, dark=true)
  assert_true(light_win != dark_win)
  // Alpha byte 0xFF sets the sign bit in signed Int32
  assert_true(light_win < 0)
  assert_true(dark_win < 0)

  let light_card = @UiAndroid.surface_argb(Card, dark=false)
  let dark_card = @UiAndroid.surface_argb(Card, dark=true)
  assert_true(light_card != dark_card)
  assert_true(
    @UiAndroid.border_argb(dark=false) != @UiAndroid.border_argb(dark=true),
  )

  let light_primary = @UiAndroid.color_argb(Primary, dark=false)
  let dark_primary = @UiAndroid.color_argb(Primary, dark=true)
  assert_true(light_primary != dark_primary)
  let light_accent = @UiAndroid.color_argb(Accent, dark=false)
  let dark_accent = @UiAndroid.color_argb(Accent, dark=true)
  assert_true(light_accent != dark_accent)
  assert_true(
    @UiAndroid.color_argb(Danger, dark=false) !=
    @UiAndroid.color_argb(Green, dark=false),
  )
}

///|
test "SF Symbol to Android glyph mapping covers notebook icons" {
  assert_eq(@UiAndroid.sf_symbol_to_glyph(""), "")
  assert_eq(@UiAndroid.sf_symbol_to_glyph("plus"), "+")
  assert_eq(@UiAndroid.sf_symbol_to_glyph("xmark"), "✕")
  assert_eq(@UiAndroid.sf_symbol_to_glyph("checkmark.circle.fill"), "✓")
  assert_eq(@UiAndroid.sf_symbol_to_glyph("sidebar.left"), "☰")
  assert_eq(@UiAndroid.sf_symbol_to_glyph("magnifyingglass"), "🔍")
  assert_eq(@UiAndroid.sf_symbol_to_glyph("doc.on.clipboard"), "📋")
  assert_eq(@UiAndroid.sf_symbol_to_glyph("textformat.size"), "Aa")
  assert_eq(@UiAndroid.sf_symbol_to_glyph("custom_literal"), "custom_literal")
}

///|
test "Haptic constants and host-effect payload parsers" {
  assert_eq(
    @UiAndroid.haptic_token_to_android_constant("selection"),
    @AndroidView.HapticFeedbackConstants_CLOCK_TICK,
  )
  assert_eq(
    @UiAndroid.haptic_token_to_android_constant("impact"),
    @AndroidView.HapticFeedbackConstants_CONFIRM,
  )
  assert_eq(
    @UiAndroid.haptic_token_to_android_constant("generic"),
    @AndroidView.HapticFeedbackConstants_VIRTUAL_KEY,
  )
  assert_eq(@UiAndroid.parse_selection_range("2,9"), Some((2, 9)))
  assert_eq(@UiAndroid.parse_selection_range("5,2"), Some((5, 5)))
  assert_eq(@UiAndroid.parse_selection_range("bad"), None)
  let (subj, body) = @UiAndroid.parse_share_payload(
    "{\"title\":\"Trip\",\"text\":\"Naples\",\"url\":\"https://example.com\"}",
  )
  assert_eq(subj, "Trip")
  assert_eq(body, "Naples\nhttps://example.com")
  let (raw_subj, raw_body) = @UiAndroid.parse_share_payload("Plain text share")
  assert_eq(raw_subj, "")
  assert_eq(raw_body, "Plain text share")
  assert_eq(
    @UiAndroid.parse_alert_payload("Heads up\nLine 1\nLine 2"),
    ("Heads up", "Line 1\nLine 2"),
  )
}

///|
test "Non-JVM macOS/host guard reports Android runtime unavailable cleanly" {
  // On macOS/Linux host test runs without an Android JVM, `is_android_runtime()`
  // must return false without crashing or touching JNIEnv.
  assert_false(@UiAndroid.is_android_runtime())
}

///|
test "Android PanRecognizer cancel zeroes velocity and WindowInsets dp conversion is exact" {
  let rec = @UiNative.PanRecognizer::new(
    config=@UiNative.PanConfig::make(threshold=8.0),
  )
  ignore(rec.on_down(0.0, 0.0, 0.0))
  let moved = rec.on_move(0.0, 40.0, 10.0)
  assert_true(moved is Some(_))
  assert_true(rec.is_claimed())
  match rec.cancel() {
    Some((Cancel, g)) => {
      assert_eq(g.vx, 0.0)
      assert_eq(g.vy, 0.0)
    }
    _ => fail("Expected Cancel with zero velocity")
  }
  // 2.75x density status bar (110px -> 40dp) & navigation bar (66px -> 24dp)
  assert_eq(@UiAndroid.px_to_dp(110, 2.75), 40.0)
  assert_eq(@UiAndroid.px_to_dp(66, 2.75), 24.0)
}

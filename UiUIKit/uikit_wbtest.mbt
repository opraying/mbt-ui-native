///|
test "UI-R2-3 & UI-R2-4 host-safe: logical point image sizing and corner mask resolution" {
  // Logical size preferred when positive
  let (w1, h1) = uikit_image_logical_size_from_metrics(
    30.0, 20.0, 60.0, 40.0, 2.0,
  )
  assert_eq(w1, 30.0)
  assert_eq(h1, 20.0)

  // Fallback to pixel_size / scale when CGSize is zero (@2x and @3x)
  let (w2, h2) = uikit_image_logical_size_from_metrics(
    0.0, 0.0, 60.0, 40.0, 2.0,
  )
  assert_eq(w2, 30.0)
  assert_eq(h2, 20.0)
  let (w3, h3) = uikit_image_logical_size_from_metrics(
    0.0, 0.0, 90.0, 60.0, 3.0,
  )
  assert_eq(w3, 30.0)
  assert_eq(h3, 20.0)

  // Non-positive scale falls back safely to 1.0
  let (w4, h4) = uikit_image_logical_size_from_metrics(
    0.0, 0.0, 48.0, 24.0, 0.0,
  )
  assert_eq(w4, 48.0)
  assert_eq(h4, 24.0)

  // Independent 4-corner radii -> maskedCorners in UIKit top-down coordinates
  let (r_top, m_top) = resolve_uikit_corner_radii_and_mask(
    Some(
      @TailwindTokens.CornerRadiiSpec::from_corners(
        tl=12.0,
        tr=12.0,
        br=0.0,
        bl=0.0,
      ),
    ),
  )
  assert_eq(r_top, 12.0)
  assert_eq(
    m_top,
    @QuartzCore.CACornerMask::layer_min_x_min_y_corner() |
    @QuartzCore.CACornerMask::layer_max_x_min_y_corner(),
  )

  let (r_bot, m_bot) = resolve_uikit_corner_radii_and_mask(
    Some(
      @TailwindTokens.CornerRadiiSpec::from_corners(
        tl=0.0,
        tr=0.0,
        br=8.0,
        bl=8.0,
      ),
    ),
  )
  assert_eq(r_bot, 8.0)
  assert_eq(
    m_bot,
    @QuartzCore.CACornerMask::layer_max_x_max_y_corner() |
    @QuartzCore.CACornerMask::layer_min_x_max_y_corner(),
  )

  let (r_sq, m_sq) = resolve_uikit_corner_radii_and_mask(
    Some(@TailwindTokens.CornerRadiiSpec::all(10.0, curve=Square)),
  )
  assert_eq(r_sq, 0.0)
  assert_eq(m_sq, all_ca_corners())
}

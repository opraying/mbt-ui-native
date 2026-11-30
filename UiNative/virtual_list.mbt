/// - **Overlay**: c-procedural — O(log N) Fenwick-indexed virtual scroll window calculation and `virtual_scroll` builder over `opraying/layout/LayoutVirtual`.

///|
/// Visible window slice and top/bottom spacer extents computed from a Fenwick prefix-sum index.
#derive(Eq, Debug)
pub(all) struct VirtualWindow {
  start_index : Int32
  end_index : Int32
  top_spacer : Double
  bottom_spacer : Double
  total_height : Double
}

///|
pub impl Show for VirtualWindow with fn output(self, logger) {
  logger.write_string(
    "VirtualWindow(start=\{self.start_index}, end=\{self.end_index}, top=\{self.top_spacer}, bottom=\{self.bottom_spacer}, total=\{self.total_height})",
  )
}

///|
/// Compute the visible item range `[start_index, end_index)` and exact top/bottom spacer heights
/// for variable-height rows using `@LayoutVirtual.Fenwick::from_sizes` (`O(log N)` prefix/find).
pub fn compute_virtual_window(
  sizes : ArrayView[Double],
  scroll_y~ : Double,
  viewport_h~ : Double,
  overscan~ : Double = 200.0,
) -> VirtualWindow {
  let n = sizes.length()
  if n == 0 {
    return {
      start_index: 0,
      end_index: 0,
      top_spacer: 0.0,
      bottom_spacer: 0.0,
      total_height: 0.0,
    }
  }
  let fw = @LayoutVirtual.Fenwick::from_sizes(sizes)
  let total_height = fw.total()
  let sy = if scroll_y < 0.0 { 0.0 } else { scroll_y }
  let vh = if viewport_h < 0.0 { 0.0 } else { viewport_h }
  let os = if overscan < 0.0 { 0.0 } else { overscan }
  let win_start = (sy - os).max(0.0)
  let win_end = (sy + vh + os).min(total_height)
  let raw_start = fw.find(win_start)
  let start_index = if raw_start < 0 {
    0
  } else if raw_start > n {
    n
  } else {
    raw_start
  }
  let raw_end = fw.find(win_end)
  let end_clamped = if raw_end >= n {
    n
  } else if fw.prefix(raw_end) < win_end {
    raw_end + 1
  } else {
    raw_end
  }
  let end_index = if end_clamped < start_index {
    start_index
  } else if end_clamped > n {
    n
  } else {
    end_clamped
  }
  let top_spacer = fw.prefix(start_index)
  let bottom_spacer = (total_height - fw.prefix(end_index)).max(0.0)
  { start_index, end_index, top_spacer, bottom_spacer, total_height, }
}

///|
/// Render a virtualized `scroll` list mounting only the visible `[start_index, end_index)` items
/// sandwiched between exact top and bottom spacer widgets.
pub fn[T, Msg, R] virtual_scroll(
  items~ : ArrayView[T],
  item_height~ : (Int32, T) -> Double,
  scroll_y~ : Double,
  viewport_height~ : Double,
  on_scroll~ : (Double, Double) -> Msg,
  overscan~ : Double = 200.0,
  spacing? : Double,
  padding? : Insets,
  grow? : Bool,
  width? : Double,
  max_width? : Double,
  surface? : SurfaceToken,
  key? : String,
  testid? : String,
  render_item~ : (Int32, T) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let n = items.length()
  let sp = match spacing {
    Some(v) if v > 0.0 => v
    _ => 0.0
  }
  let sizes : Array[Double] = Array(capacity=n)
  for i in 0..<n {
    let base_h = item_height(i, items[i]).max(0.0)
    let gap = if i + 1 < n { sp } else { 0.0 }
    sizes.push(base_h + gap)
  }
  let win = compute_virtual_window(
    sizes,
    scroll_y~,
    viewport_h=viewport_height,
    overscan~,
  )
  let visible_count = win.end_index - win.start_index
  let children : Array[@Ui.ViewNode[Msg, R]] = Array(capacity=visible_count + 2)
  if visible_count == 0 {
    if win.total_height > 0.0 {
      children.push(
        spacer(
          grow=false,
          height=win.total_height,
          key="__virtual_empty_spacer",
        ),
      )
    }
  } else {
    if win.top_spacer > 0.0 {
      let top_h = (win.top_spacer - sp).max(0.0)
      children.push(
        spacer(grow=false, height=top_h, key="__virtual_top_spacer"),
      )
    }
    for i = win.start_index; i < win.end_index; i = i + 1 {
      children.push(render_item(i, items[i]))
    }
    if win.bottom_spacer > 0.0 {
      children.push(
        spacer(
          grow=false,
          height=win.bottom_spacer,
          key="__virtual_bottom_spacer",
        ),
      )
    }
  }
  scroll(
    spacing?,
    padding?,
    on_scroll~,
    grow?,
    width?,
    max_width?,
    surface?,
    key?,
    testid?,
    children,
  )
}

/// - **Overlay**: c-procedural — Shared `@Ui.Virtualizer`-backed native `VirtualList` (dynamic measurement, `ScrollTo`, `maintainVisibleContentPosition`, `follow_end`, horizontal & vertical axes, and pinned `sticky` section headers) plus legacy Fenwick `compute_virtual_window` / `virtual_scroll`.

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
/// for variable-height rows using `@TaffyVirtual.Fenwick::from_sizes` (`O(log N)` prefix/find).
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
  let fw = @TaffyVirtual.Fenwick::from_sizes(sizes)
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

///|
/// Mark a direct child of a `scroll` container as a pinned sticky section header (`Sticky(true)`).
pub fn[Msg, R] with_sticky(
  node : @Ui.ViewNode[Msg, R],
  sticky~ : Bool = true,
) -> @Ui.ViewNode[Msg, R] {
  with_props_and_events(node, [("sticky", Bool(sticky))], [])
}

///|
/// Attach a layout-frame observer `(x, y, width, height) -> Msg` fired whenever `@Taffy.LayoutTree`
/// computes a new rounded frame for `node`.
pub fn[Msg, R] on_layout(
  node : @Ui.ViewNode[Msg, R],
  handler : (Double, Double, Double, Double) -> Msg,
) -> @Ui.ViewNode[Msg, R] {
  with_props_and_events(node, [], [
    (
      "layout",
      fn(ev : @Ui.DomEventPayload) {
        let parts : Array[StringView] = []
        for p in ev.value().split(",") {
          parts.push(p)
        }
        if parts.length() != 4 {
          return Option::None
        }
        match
          (
            parse_double_wire(parts[0]),
            parse_double_wire(parts[1]),
            parse_double_wire(parts[2]),
            parse_double_wire(parts[3]),
          ) {
          (Some(x), Some(y), Some(w), Some(h)) => Some(handler(x, y, w, h))
          _ => Option::None
        }
      },
    ),
  ])
}

///|
/// Attach programmatic scroll offset (`scroll_offset_x`, `scroll_offset_y`) onto a `scroll` node.
pub fn[Msg, R] with_scroll_offset(
  node : @Ui.ViewNode[Msg, R],
  x~ : Double = 0.0,
  y~ : Double = 0.0,
) -> @Ui.ViewNode[Msg, R] {
  with_props_and_events(
    node,
    [("scroll_offset_x", Num(x)), ("scroll_offset_y", Num(y))],
    [],
  )
}

///|
/// Pixel-rounded landing comparison matching native display backing scale (`1x`/`2x`/`3x`).
pub fn native_scroll_landed(
  current : Double,
  target : Double,
  scale~ : Double = 1.0,
) -> Bool {
  let s = if scale > 0.0 { scale } else { 1.0 }
  ((current * s).round() - (target * s).round()).abs() <= 0.5
}

///|
fn is_sticky_index(sticky : Array[Int32], index : Int32) -> Bool {
  for s in sticky {
    if s == index {
      return true
    }
  }
  false
}

///|
fn find_anchor_index_by_key(
  props : @Ui.VirtualizerProps,
  anchor : @Ui.VirtualPosition,
) -> Int32? {
  match (props.keys, anchor.key) {
    (Some(ks), Some(want_key)) => {
      for i, k in ks {
        if k == want_key {
          return Some(i)
        }
      }
      Option::None
    }
    _ =>
      if anchor.index >= 0 && anchor.index < props.count {
        Some(anchor.index)
      } else {
        Option::None
      }
  }
}

///|
/// Stateful native virtual list controller powered by shared `@Ui.Virtualizer`.
/// Tracks scroll offset, viewport size, display pixel scale, dynamic item measurements,
/// `ScrollTo` landing, `maintainVisibleContentPosition` via `keys`, `follow_end`, and sticky headers.
pub struct VirtualListState {
  priv vmodel : @Ui.VirtualizerModel
  priv scroll_offset_val : Double
  priv viewport_val : Double
  priv scale_val : Double
  priv pending_offset : Double?
  priv last_anchor_key : String?
  priv last_anchor_idx : Int32?
  priv last_anchor_in_offset : Double
  priv last_total_length : Double
}

///|
/// Initialize a `VirtualListState` for `props` with optional initial `viewport_size` and display `scale`.
pub fn VirtualListState::init(
  props : @Ui.VirtualizerProps,
  viewport_size~ : Double = 0.0,
  scale~ : Double = 1.0,
) -> VirtualListState {
  let mut vm = @Ui.Virtualizer::init(props)
  let init_plan = @Ui.Virtualizer::plan(vm, props)
  let mut pending : Double? = init_plan.target_offset
  if viewport_size > 0.0 {
    let upd = @Ui.Virtualizer::update(
      vm,
      props,
      ScrolledViewport(
        offset=0.0,
        height=viewport_size,
        length=init_plan.total,
        scrolling=false,
      ),
    )
    vm = upd.model
    let p2 = @Ui.Virtualizer::plan(vm, props)
    pending = p2.target_offset
  }
  {
    vmodel: vm,
    scroll_offset_val: pending.unwrap_or(0.0),
    viewport_val: viewport_size,
    scale_val: if scale > 0.0 {
      scale
    } else {
      1.0
    },
    pending_offset: pending,
    last_anchor_key: Option::None,
    last_anchor_idx: Option::None,
    last_anchor_in_offset: 0.0,
    last_total_length: init_plan.total,
  }
}

///|
/// Access the underlying `@Ui.VirtualizerModel`.
pub fn VirtualListState::model(self : VirtualListState) -> @Ui.VirtualizerModel {
  self.vmodel
}

///|
/// Compute the current `@Ui.VirtualPlan` from `self` and `props`.
pub fn VirtualListState::plan(
  self : VirtualListState,
  props : @Ui.VirtualizerProps,
) -> @Ui.VirtualPlan {
  @Ui.Virtualizer::plan(self.vmodel, props)
}

///|
/// Current scroll offset along the primary scroll axis.
pub fn VirtualListState::scroll_offset(self : VirtualListState) -> Double {
  self.scroll_offset_val
}

///|
/// Current viewport extent along the primary scroll axis.
pub fn VirtualListState::viewport_size(self : VirtualListState) -> Double {
  self.viewport_val
}

///|
/// Pending programmatic scroll target (from `ScrollTo`, `follow_end`, or `maintainVisibleContentPosition`),
/// suppressed once pixel-rounded landing matches the current offset.
pub fn VirtualListState::pending_scroll_offset(
  self : VirtualListState,
  props : @Ui.VirtualizerProps,
) -> Double? {
  let plan = @Ui.Virtualizer::plan(self.vmodel, props)
  let candidate = match self.pending_offset {
    Some(v) => Some(v)
    Option::None => plan.target_offset
  }
  match candidate {
    Some(target) => {
      let max_off = (plan.total - self.viewport_val).max(0.0)
      let clamped = target.max(0.0).min(max_off)
      if native_scroll_landed(
          self.scroll_offset_val,
          clamped,
          scale=self.scale_val,
        ) {
        Option::None
      } else {
        Some(clamped)
      }
    }
    Option::None => Option::None
  }
}

///|
/// Sync `self` when `props` change (e.g. prepended items with `keys` for `maintainVisibleContentPosition`,
/// appended items with `follow_end`, or a new `scroll_to` request).
pub fn VirtualListState::sync_props(
  self : VirtualListState,
  props : @Ui.VirtualizerProps,
) -> VirtualListState {
  let plan = @Ui.Virtualizer::plan(self.vmodel, props)
  let mut next_offset = self.scroll_offset_val
  let mut next_pending : Double? = plan.target_offset
  let mut vm = self.vmodel

  // 1. maintainVisibleContentPosition when `keys` shift the anchored visible item!
  if next_pending is None && self.scroll_offset_val > 0.0 {
    match self.last_anchor_key {
      Some(anchor_key) =>
        match props.keys {
          Some(ks) => {
            let mut found_idx : Int32? = Option::None
            for i, k in ks {
              if k == anchor_key {
                found_idx = Some(i)
                break
              }
            }
            match found_idx {
              Some(new_idx) => {
                let desired = (plan.offset_of(new_idx) +
                self.last_anchor_in_offset).max(0.0)
                if !native_scroll_landed(
                    self.scroll_offset_val,
                    desired,
                    scale=self.scale_val,
                  ) {
                  next_offset = desired
                  next_pending = Some(desired)
                  let upd = @Ui.Virtualizer::update(
                    vm,
                    props,
                    ScrolledViewport(
                      offset=desired,
                      height=self.viewport_val,
                      length=plan.total,
                      scrolling=false,
                    ),
                  )
                  vm = upd.model
                }
              }
              Option::None => ()
            }
          }
          Option::None => ()
        }
      Option::None => ()
    }
  }

  // 2. follow_end: keep scrolled to bottom when content grows while user was at end!
  if next_pending is None && plan.total > self.last_total_length {
    match @Ui.Virtualizer::end_threshold(props) {
      Some(threshold) => {
        let prev_max = (self.last_total_length - self.viewport_val).max(0.0)
        let was_at_end = self.vmodel.at_end() ||
          self.scroll_offset_val >= prev_max - threshold
        if was_at_end {
          let new_end = (plan.total - self.viewport_val).max(0.0)
          if !native_scroll_landed(next_offset, new_end, scale=self.scale_val) {
            next_offset = new_end
            next_pending = Some(new_end)
            let upd = @Ui.Virtualizer::update(
              vm,
              props,
              ScrolledViewport(
                offset=new_end,
                height=self.viewport_val,
                length=plan.total,
                scrolling=false,
              ),
            )
            vm = upd.model
          }
        }
      }
      Option::None => ()
    }
  }

  {
    ..self,
    vmodel: vm,
    scroll_offset_val: next_offset,
    pending_offset: next_pending,
    last_total_length: plan.total,
  }
}

///|
/// Handle a scroll event `(x, y)` from the native `Scroll` container.
pub fn VirtualListState::on_scroll(
  self : VirtualListState,
  props : @Ui.VirtualizerProps,
  x : Double,
  y : Double,
  viewport_size? : Double,
  content_length? : Double,
  user_initiated~ : Bool = true,
) -> (VirtualListState, Array[@Ui.ScrolledEvent]) {
  let offset = (if props.horizontal { x } else { y }).max(0.0)
  let vp = viewport_size.unwrap_or(self.viewport_val)
  let cur_plan = @Ui.Virtualizer::plan(self.vmodel, props)
  let total_len = content_length.unwrap_or(cur_plan.total)
  let mut vm = self.vmodel
  if user_initiated {
    let cancel_upd = @Ui.Virtualizer::update(vm, props, ScrolledByUser)
    vm = cancel_upd.model
  }
  let upd = @Ui.Virtualizer::update(
    vm,
    props,
    ScrolledViewport(
      offset~,
      height=vp,
      length=total_len,
      scrolling=user_initiated,
    ),
  )
  let next_vm = upd.model
  let next_plan = @Ui.Virtualizer::plan(next_vm, props)
  let (anchor_key, anchor_idx, anchor_in) = match next_vm.position() {
    Some(pos) => (pos.key, Some(pos.index), pos.offset)
    Option::None =>
      if next_plan.window.start < props.count {
        let idx = next_plan.window.start
        let k = @Ui.Virtualizer::key_of(props, idx)
        let in_off = (offset - next_plan.offset_of(idx)).max(0.0)
        (k, Some(idx), in_off)
      } else {
        (Option::None, Option::None, 0.0)
      }
  }
  let cleared_pending : Double? = match self.pending_offset {
    Some(target) if native_scroll_landed(offset, target, scale=self.scale_val) ||
      user_initiated => Option::None
    other => other
  }
  (
    {
      vmodel: next_vm,
      scroll_offset_val: offset,
      viewport_val: vp,
      scale_val: self.scale_val,
      pending_offset: cleared_pending,
      last_anchor_key: anchor_key,
      last_anchor_idx: anchor_idx,
      last_anchor_in_offset: anchor_in,
      last_total_length: next_plan.total,
    },
    upd.events,
  )
}

///|
/// Feed a rendered item's measured size (from `@Taffy.LayoutTree` `on_layout`) back into `@Ui.Virtualizer`.
/// Automatically maintains visible content position when preceding items resize above the current anchor!
pub fn VirtualListState::on_measure(
  self : VirtualListState,
  props : @Ui.VirtualizerProps,
  index : Int32,
  size : Double,
) -> (VirtualListState, Double?) {
  if !props.measure || size <= 0.0 || index < 0 || index >= props.count {
    return (self, Option::None)
  }
  let before_plan = @Ui.Virtualizer::plan(self.vmodel, props)
  let anchor_idx : Int32? = match self.vmodel.position() {
    Some(pos) => find_anchor_index_by_key(props, pos)
    Option::None => self.last_anchor_idx
  }
  let old_anchor_offset : Double? = match anchor_idx {
    Some(ai) => Some(before_plan.offset_of(ai))
    Option::None => Option::None
  }
  let key = @Ui.Virtualizer::key_of(props, index)
  let upd = @Ui.Virtualizer::update(
    self.vmodel,
    props,
    MeasuredItemSize(index~, key~, size~),
  )
  let next_vm = upd.model
  let after_plan = @Ui.Virtualizer::plan(next_vm, props)

  let mut next_offset = self.scroll_offset_val
  let mut adjust_target : Double? = Option::None
  match (anchor_idx, old_anchor_offset) {
    (Some(ai), Some(old_off)) if index < ai && self.scroll_offset_val > 0.0 => {
      let delta = after_plan.offset_of(ai) - old_off
      if delta.abs() >= 0.5 {
        next_offset = (self.scroll_offset_val + delta).max(0.0)
        adjust_target = Some(next_offset)
      }
    }
    _ => ()
  }

  let final_vm = match adjust_target {
    Some(off) =>
      @Ui.Virtualizer::update(
        next_vm,
        props,
        ScrolledViewport(
          offset=off,
          height=self.viewport_val,
          length=after_plan.total,
          scrolling=false,
        ),
      ).model
    Option::None => next_vm
  }
  let final_pending = match adjust_target {
    Some(off) => Some(off)
    Option::None =>
      match after_plan.target_offset {
        Some(t) if !native_scroll_landed(next_offset, t, scale=self.scale_val) =>
          Some(t)
        _ => self.pending_offset
      }
  }
  (
    {
      ..self,
      vmodel: final_vm,
      scroll_offset_val: next_offset,
      pending_offset: final_pending,
      last_total_length: after_plan.total,
    },
    adjust_target,
  )
}

///|
/// Update the viewport extent (from `on_layout` on the `Scroll` container).
pub fn VirtualListState::on_viewport_resize(
  self : VirtualListState,
  props : @Ui.VirtualizerProps,
  viewport_size : Double,
) -> VirtualListState {
  if viewport_size <= 0.0 || (viewport_size - self.viewport_val).abs() < 0.5 {
    return self
  }
  let cur_plan = @Ui.Virtualizer::plan(self.vmodel, props)
  let upd = @Ui.Virtualizer::update(
    self.vmodel,
    props,
    ScrolledViewport(
      offset=self.scroll_offset_val,
      height=viewport_size,
      length=cur_plan.total,
      scrolling=false,
    ),
  )
  let next_plan = @Ui.Virtualizer::plan(upd.model, props)
  {
    ..self,
    vmodel: upd.model,
    viewport_val: viewport_size,
    pending_offset: next_plan.target_offset,
    last_total_length: next_plan.total,
  }
}

///|
/// Issue a programmatic `ScrollTo` request (`Index` / `Key` / `Offset` / `End` + `Align`)
/// and return `(next_state, resolved_offset?)`.
pub fn VirtualListState::request_scroll(
  self : VirtualListState,
  props : @Ui.VirtualizerProps,
  scroll_to : @Ui.ScrollTo,
) -> (VirtualListState, Double?) {
  let upd = @Ui.Virtualizer::update(
    self.vmodel,
    props,
    RequestedScroll(scroll_to),
  )
  let next_props : @Ui.VirtualizerProps = {
    ..props,
    scroll_to: Some(scroll_to),
  }
  let raw_target = @Ui.Virtualizer::target_of(upd.model, next_props, scroll_to)
  let plan = @Ui.Virtualizer::plan(upd.model, next_props)
  let resolved : Double? = match raw_target {
    Some(t) => {
      let max_off = (plan.total - self.viewport_val).max(0.0)
      Some(t.max(0.0).min(max_off))
    }
    Option::None => Option::None
  }
  let (final_vm, final_off) = match resolved {
    Some(off) => {
      let max_off = (plan.total - self.viewport_val).max(0.0)
      let anchor_idx : Int32? = match scroll_to.target {
        Index(i) => Some(i)
        Key(want) =>
          match next_props.keys {
            Some(ks) => {
              let mut hit : Int32? = Option::None
              for i, k in ks {
                if k == want {
                  hit = Some(i)
                  break
                }
              }
              hit
            }
            Option::None => Option::None
          }
        End =>
          if next_props.count > 0 {
            Some(next_props.count - 1)
          } else {
            Option::None
          }
        Offset(_) => Option::None
      }
      let anchor : @Ui.VirtualPosition? = match anchor_idx {
        Some(ai) =>
          Some({
            index: ai,
            key: @Ui.Virtualizer::key_of(next_props, ai),
            offset: (off - plan.offset_of(ai)).max(0.0),
          })
        Option::None => Option::None
      }
      let u2 = @Ui.Virtualizer::update(
        upd.model,
        next_props,
        MovedViewport(
          start=off,
          height=self.viewport_val,
          anchor~,
          at_start=off <= 1.0,
          at_end=off >= max_off - 1.0,
          overflowing=plan.total > self.viewport_val,
          length=plan.total,
          scrolled=Some(scroll_to),
        ),
      )
      (u2.model, off)
    }
    Option::None => (upd.model, self.scroll_offset_val)
  }
  let final_plan = @Ui.Virtualizer::plan(final_vm, next_props)
  let (anchor_key, anchor_idx, anchor_in) = match final_vm.position() {
    Some(pos) => (pos.key, Some(pos.index), pos.offset)
    Option::None =>
      if final_plan.window.start < next_props.count {
        let idx = final_plan.window.start
        let k = @Ui.Virtualizer::key_of(next_props, idx)
        let in_off = (final_off - final_plan.offset_of(idx)).max(0.0)
        (k, Some(idx), in_off)
      } else {
        (self.last_anchor_key, self.last_anchor_idx, self.last_anchor_in_offset)
      }
  }
  (
    {
      ..self,
      vmodel: final_vm,
      scroll_offset_val: final_off,
      pending_offset: resolved,
      last_anchor_key: anchor_key,
      last_anchor_idx: anchor_idx,
      last_anchor_in_offset: anchor_in,
      last_total_length: final_plan.total,
    },
    resolved,
  )
}

///|
/// Mark scroll momentum as settled (`VirtualizerMsg::ScrollEnded`).
pub fn VirtualListState::on_scroll_end(
  self : VirtualListState,
  props : @Ui.VirtualizerProps,
) -> (VirtualListState, Array[@Ui.ScrolledEvent]) {
  let upd = @Ui.Virtualizer::update(self.vmodel, props, ScrollEnded)
  ({ ..self, vmodel: upd.model, }, upd.events)
}

///|
/// Render a native virtualized `Scroll` view powered by `@Ui.Virtualizer` (`VirtualListState`),
/// supporting dynamic measurement (`measure: true`), `ScrollTo`, `maintainVisibleContentPosition`,
/// `follow_end`, horizontal & vertical axes, and pinned `sticky` section headers.
pub fn[Msg, R] virtual_list_view(
  state : VirtualListState,
  props : @Ui.VirtualizerProps,
  on_scroll~ : (Double, Double) -> Msg,
  on_item_measure? : (Int32, Double) -> Msg,
  on_viewport_measure? : (Double) -> Msg,
  spacing? : Double,
  padding? : Insets,
  grow? : Bool,
  width? : Double,
  height? : Double,
  max_width? : Double,
  max_height? : Double,
  surface? : SurfaceToken,
  key? : String,
  testid? : String,
  render_item~ : (Int32) -> @Ui.ViewNode[Msg, R],
) -> @Ui.ViewNode[Msg, R] {
  let plan = state.plan(props)
  let horiz = props.horizontal
  let children : Array[@Ui.ViewNode[Msg, R]] = Array(
    capacity=plan.items.length() + 4,
  )
  let lead = plan.leading_spacer()
  if lead > 0.0 {
    let lead_spacer = if horiz {
      spacer(grow=false, width=lead, key="__vl_lead_spacer")
    } else {
      spacer(grow=false, height=lead, key="__vl_lead_spacer")
    }
    children.push(lead_spacer)
  }
  for idx in plan.items {
    match plan.gap_before(idx) {
      Some(gap) if gap > 0.0 => {
        let gap_spacer = if horiz {
          spacer(grow=false, width=gap, key="__vl_gap_\{idx}")
        } else {
          spacer(grow=false, height=gap, key="__vl_gap_\{idx}")
        }
        children.push(gap_spacer)
      }
      _ => ()
    }
    let mut item_node = render_item(idx)
    if is_sticky_index(props.sticky, idx) {
      item_node = with_sticky(item_node, sticky=true)
    }
    if props.measure {
      match on_item_measure {
        Some(f) =>
          item_node = on_layout(item_node, fn(_x, _y, w, h) {
            f(idx, if horiz { w } else { h })
          })
        Option::None => ()
      }
    }
    children.push(item_node)
  }
  if plan.after > 0.0 {
    let tail_spacer = if horiz {
      spacer(grow=false, width=plan.after, key="__vl_tail_spacer")
    } else {
      spacer(grow=false, height=plan.after, key="__vl_tail_spacer")
    }
    children.push(tail_spacer)
  }
  let mut scroller = scroll(
    spacing?,
    padding?,
    horizontal=horiz,
    on_scroll~,
    grow?,
    width?,
    height?,
    max_width?,
    max_height?,
    surface?,
    key?,
    testid?,
    children,
  )
  match on_viewport_measure {
    Some(f) =>
      scroller = on_layout(scroller, fn(_x, _y, w, h) {
        f(if horiz { w } else { h })
      })
    Option::None => ()
  }
  match state.pending_offset {
    Some(target) =>
      if horiz {
        scroller = with_scroll_offset(scroller, x=target, y=0.0)
      } else {
        scroller = with_scroll_offset(scroller, x=0.0, y=target)
      }
    Option::None => ()
  }
  scroller
}

///|
/// Props accepted by the stateful headless `virtual_list` component.
pub struct VirtualListProps[R] {
  virtualizer : @Ui.VirtualizerProps
  render_item : (Int32) -> @Ui.ViewNode[VirtualListMsg, R]
  initial_viewport : Double
  scale : Double
  spacing : Double?
  padding : Insets?
  grow : Bool?
  width : Double?
  height : Double?
  max_width : Double?
  max_height : Double?
  surface : SurfaceToken?
  testid : String?
}

///|
/// Construct `VirtualListProps[R]` for mounting `virtual_list`.
pub fn[R] VirtualListProps::make(
  virtualizer : @Ui.VirtualizerProps,
  render_item~ : (Int32) -> @Ui.ViewNode[VirtualListMsg, R],
  initial_viewport~ : Double = 400.0,
  scale~ : Double = 1.0,
  spacing? : Double,
  padding? : Insets,
  grow? : Bool,
  width? : Double,
  height? : Double,
  max_width? : Double,
  max_height? : Double,
  surface? : SurfaceToken,
  testid? : String,
) -> VirtualListProps[R] {
  {
    virtualizer,
    render_item,
    initial_viewport,
    scale,
    spacing,
    padding,
    grow,
    width,
    height,
    max_width,
    max_height,
    surface,
    testid,
  }
}

///|
/// Internal message type for the stateful `virtual_list` component.
#derive(Eq, Debug)
pub(all) enum VirtualListMsg {
  Scrolled(Double, Double)
  ViewportMeasured(Double)
  ItemMeasured(Int32, Double)
  RequestScroll(@Ui.ScrollTo)
  ScrollEnded
}

///|
/// Stateful headless native `VirtualList` component powered by `@Ui.Virtualizer`,
/// emitting `@Ui.ScrolledEvent` on scroll/window changes and feeding `@Taffy.LayoutTree`
/// measurements back into the virtualizer automatically.
pub fn[R] virtual_list_component(
  name~ : String = "NativeVirtualList",
) -> @Ui.UiEmitComp[
  VirtualListProps[R],
  VirtualListState,
  VirtualListMsg,
  @Ui.ScrolledEvent,
  R,
] {
  emit_component(
    name,
    init=fn(ctx) {
      let p = ctx.props()
      ctx.set(
        VirtualListState::init(
          p.virtualizer,
          viewport_size=p.initial_viewport,
          scale=p.scale,
        ),
      )
    },
    update=fn(ctx, msg) {
      let p = ctx.props()
      let synced = ctx.model().sync_props(p.virtualizer)
      match msg {
        Scrolled(x, y) => {
          let (next, events) = synced.on_scroll(p.virtualizer, x, y)
          let mut step = ctx.set(next)
          for ev in events {
            step = step.emit(ev)
          }
          step
        }
        ViewportMeasured(vp) =>
          ctx.set(synced.on_viewport_resize(p.virtualizer, vp))
        ItemMeasured(idx, size) => {
          let (next, _) = synced.on_measure(p.virtualizer, idx, size)
          ctx.set(next)
        }
        RequestScroll(st) => {
          let (next, _) = synced.request_scroll(p.virtualizer, st)
          ctx.set(next)
        }
        ScrollEnded => {
          let (next, events) = synced.on_scroll_end(p.virtualizer)
          let mut step = ctx.set(next)
          for ev in events {
            step = step.emit(ev)
          }
          step
        }
      }
    },
    view=fn(ctx, state) {
      let p = ctx.props()
      let synced = state.sync_props(p.virtualizer)
      virtual_list_view(
        synced,
        p.virtualizer,
        on_scroll=fn(x, y) { Scrolled(x, y) },
        on_item_measure=fn(idx, sz) { ItemMeasured(idx, sz) },
        on_viewport_measure=fn(vp) { ViewportMeasured(vp) },
        spacing?=p.spacing,
        padding?=p.padding,
        grow?=p.grow,
        width?=p.width,
        height?=p.height,
        max_width?=p.max_width,
        max_height?=p.max_height,
        surface?=p.surface,
        testid?=p.testid,
        render_item=p.render_item,
      )
    },
  )
}

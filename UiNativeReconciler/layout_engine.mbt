/// - **Overlay**: c-procedural — Persistent `@Layout.LayoutTree` incremental layout engine, sub-layout passes for `Scroll`/`Popover`, cumulative device-pixel rounding, and frame diffing.

///|
priv struct LayoutEngine[Node] {
  tree : @Layout.LayoutTree
  root_id : @Layout.NodeId
  node_by_layout : Map[@Layout.NodeId, LiveNode[Node]]
  mut needs_layout : Bool
  mut last_vw : Double
  mut last_vh : Double
  mut last_scale : Double
  mut last_safe_insets : @UiNative.Insets
}

///|
fn[Node] LayoutEngine::new(host : HostOps[Node]) -> LayoutEngine[Node] {
  let tree = @Layout.LayoutTree::new()
  let (vw, vh, scale) = (host.viewport_size)()
  let safe = (host.titlebar_safe_insets)()
  let root_style : @Layout.LayoutStyle = {
    ..@Layout.LayoutStyle::default(),
    display: Flex,
    flex_direction: Column,
    align_items: Stretch,
    width: Length(vw),
    height: Length(vh),
  }
  let root_id = tree.new_leaf(root_style)
  {
    tree,
    root_id,
    node_by_layout: Map([]),
    needs_layout: true,
    last_vw: vw,
    last_vh: vh,
    last_scale: scale,
    last_safe_insets: safe,
  }
}

///|
fn is_layout_style_prop(key : String) -> Bool {
  match key {
    "padding"
    | "spacing"
    | "grow"
    | "flex_grow"
    | "flex_shrink"
    | "fill_cross"
    | "align"
    | "justify"
    | "wrap"
    | "width"
    | "height"
    | "min_width"
    | "max_width"
    | "min_height"
    | "max_height"
    | "vertical"
    | "horizontal"
    | "grid_columns"
    | "grid_rows"
    | "row_gap"
    | "column_gap"
    | "titlebar_safe_area"
    | "anchor_width"
    | "open" => true
    _ => false
  }
}

///|
fn is_layout_content_prop(key : String) -> Bool {
  match key {
    "text"
    | "title"
    | "value"
    | "placeholder"
    | "symbol"
    | "items"
    | "text_role"
    | "font_size"
    | "font_weight" => true
    _ => false
  }
}

///|
fn[Node] leaf_context_text(live : LiveNode[Node]) -> String {
  match live.props.get("text") {
    Some(Text(s)) => s
    _ =>
      match live.props.get("title") {
        Some(Title(s)) => s
        _ =>
          match live.props.get("value") {
            Some(Value(s)) => s
            _ =>
              match live.props.get("placeholder") {
                Some(Placeholder(s)) => s
                _ =>
                  match live.props.get("symbol") {
                    Some(Symbol(s)) => s
                    _ => ""
                  }
              }
          }
      }
  }
}

///|
fn[Node] attach_layout_node(
  engine : LayoutEngine[Node],
  live : LiveNode[Node],
) -> Unit {
  let lid = if live.kind.is_container() && live.kind != Popover {
    engine.tree.new_leaf(@Layout.LayoutStyle::default())
  } else {
    engine.tree.new_leaf_with_context(
      @Layout.LayoutStyle::default(),
      @Layout.LeafContext::new(text=leaf_context_text(live)),
    )
  }
  live.layout_id = Some(lid)
  engine.node_by_layout[lid] = live
  if live.kind == Scroll || live.kind == Popover {
    let sub_id = engine.tree.new_leaf(@Layout.LayoutStyle::default())
    live.sub_layout_id = Some(sub_id)
  }
  live.style_dirty = true
  live.content_dirty = true
  engine.needs_layout = true
}

///|
fn[Node] detach_layout_node(
  engine : LayoutEngine[Node],
  live : LiveNode[Node],
) -> Unit {
  match live.sub_layout_id {
    Some(sid) => {
      engine.tree.remove(sid)
      live.sub_layout_id = None
    }
    None => ()
  }
  match live.layout_id {
    Some(lid) => {
      engine.node_by_layout.remove(lid)
      engine.tree.remove(lid)
      live.layout_id = None
    }
    None => ()
  }
  live.last_frame = None
  live.last_scroll_size = None
  live.last_popover_size = None
  engine.needs_layout = true
}

///|
fn[Node] sync_layout_children(
  engine : LayoutEngine[Node],
  parent_lid : @Layout.NodeId,
  children : Array[LiveNode[Node]],
) -> Unit {
  let next_ids : Array[@Layout.NodeId] = Array(capacity=children.length())
  for c in children {
    match c.layout_id {
      Some(cid) => next_ids.push(cid)
      None => ()
    }
  }
  let prev_ids = engine.tree.children(parent_lid)
  let mut same = prev_ids.length() == next_ids.length()
  if same {
    for i in 0..<next_ids.length() {
      if prev_ids[i] != next_ids[i] {
        same = false
        break
      }
    }
  }
  if !same {
    engine.tree.set_children(parent_lid, next_ids)
    engine.needs_layout = true
  }
}

///|
fn map_align(a : @UiNative.Align) -> @Layout.AlignItems {
  match a {
    Start => FlexStart
    Center => Center
    End => FlexEnd
    Stretch => Stretch
  }
}

///|
fn map_justify(j : @UiNative.Justify) -> @Layout.AlignContent {
  match j {
    Start => FlexStart
    Center => Center
    End => FlexEnd
    SpaceBetween => SpaceBetween
    SpaceAround => SpaceAround
    SpaceEvenly => SpaceEvenly
  }
}

///|
fn map_wrap(w : @UiNative.WrapMode) -> @Layout.FlexWrap {
  match w {
    NoWrap => NoWrap
    Wrap => Wrap
  }
}

///|
fn map_grid_tracks(
  tracks : Array[@UiNative.GridTrack],
) -> Array[@Layout.GridTrackSize] {
  let out : Array[@Layout.GridTrackSize] = Array(capacity=tracks.length())
  for t in tracks {
    match t {
      Px(v) => out.push(@Layout.GridTrackSize::length(v))
      Fr(v) => out.push(@Layout.GridTrackSize::fr(v))
      Percent(v) => out.push(@Layout.GridTrackSize::percent(v))
      Auto => out.push(@Layout.GridTrackSize::auto())
      MinMaxPxFr(min_px, max_fr) =>
        out.push(@Layout.GridTrackSize::minmax(Length(min_px), Fr(max_fr)))
    }
  }
  out
}

///|
fn resolve_padding(
  props : Map[String, NativeProp],
  safe_insets : @UiNative.Insets,
) -> @Layout.Edges {
  let base = match props.get("padding") {
    Some(Padding(i)) => i
    _ => @UiNative.Insets::zero()
  }
  let use_safe = match props.get("titlebar_safe_area") {
    Some(TitlebarSafeArea(true)) => true
    _ => false
  }
  if use_safe {
    {
      top: base.top + safe_insets.top,
      right: base.right + safe_insets.right,
      bottom: base.bottom + safe_insets.bottom,
      left: base.left + safe_insets.left,
    }
  } else {
    { top: base.top, right: base.right, bottom: base.bottom, left: base.left, }
  }
}

///|
fn[Node] build_layout_style(
  live : LiveNode[Node],
  parent_kind : @UiNative.NativeKind,
  parent_is_row : Bool,
  parent_align : @UiNative.Align,
  parent_pad : @Layout.Edges,
  parent_main_definite : Bool,
  safe_insets : @UiNative.Insets,
) -> @Layout.LayoutStyle {
  let props = live.props
  let pad = resolve_padding(props, safe_insets)
  let spacing = match props.get("spacing") {
    Some(Spacing(v)) => v
    _ => 0.0
  }
  let row_gap = match props.get("row_gap") {
    Some(RowGap(v)) => v
    _ => spacing
  }
  let column_gap = match props.get("column_gap") {
    Some(ColumnGap(v)) => v
    _ => spacing
  }
  let flex_grow : Double = match props.get("flex_grow") {
    Some(FlexGrow(v)) => v
    _ =>
      match props.get("grow") {
        Some(Grow(true)) => 1.0
        Some(Grow(false)) => 0.0
        _ => if live.kind == Spacer { 1.0 } else { 0.0 }
      }
  }
  let explicit_shrink : Double? = match props.get("flex_shrink") {
    Some(FlexShrink(v)) => Some(v)
    _ => None
  }
  let explicit_w : Double? = if live.kind == Popover {
    match props.get("anchor_width") {
      Some(AnchorWidth(v)) => Some(v)
      _ => None
    }
  } else {
    match props.get("width") {
      Some(Width(v)) => Some(v)
      _ => None
    }
  }
  let explicit_h : Double? = if live.kind == Popover {
    None
  } else {
    match props.get("height") {
      Some(Height(v)) => Some(v)
      _ => None
    }
  }
  let mut width : @Layout.Dimension = match explicit_w {
    Some(v) => Length(v)
    None => Auto
  }
  let mut height : @Layout.Dimension = match explicit_h {
    Some(v) => Length(v)
    None => Auto
  }
  let min_width : @Layout.Dimension = match props.get("min_width") {
    Some(MinWidth(v)) => Length(v)
    _ => Length(0.0)
  }
  let max_width : @Layout.Dimension = match props.get("max_width") {
    Some(MaxWidth(v)) => Length(v)
    _ => Auto
  }
  let min_height : @Layout.Dimension = match props.get("min_height") {
    Some(MinHeight(v)) => Length(v)
    _ => Length(0.0)
  }
  let max_height : @Layout.Dimension = match props.get("max_height") {
    Some(MaxHeight(v)) => Length(v)
    _ => Auto
  }
  let justify_content : @Layout.AlignContent = match props.get("justify") {
    Some(Justify(j)) => map_justify(j)
    _ => FlexStart
  }
  let flex_wrap : @Layout.FlexWrap = match props.get("wrap") {
    Some(Wrap(w)) => map_wrap(w)
    _ => NoWrap
  }
  let mut display : @Layout.LayoutDisplay = Flex
  let mut flex_direction : @Layout.FlexDirection = Column
  let mut align_items : @Layout.AlignItems = Stretch
  let mut align_content : @Layout.AlignContent = Stretch
  let mut align_self : @Layout.AlignItems? = None
  let mut grid_template_columns : Array[@Layout.GridTrackSize] = []
  let mut grid_template_rows : Array[@Layout.GridTrackSize] = []
  match live.kind {
    VStack | Root => {
      display = Flex
      flex_direction = Column
      align_items = match props.get("align") {
        Some(Align(a)) => map_align(a)
        _ =>
          match props.get("fill_cross") {
            Some(FillCross(false)) => FlexStart
            _ => Stretch
          }
      }
    }
    HStack => {
      display = Flex
      flex_direction = Row
      align_items = match props.get("align") {
        Some(Align(a)) => map_align(a)
        _ =>
          match props.get("fill_cross") {
            Some(FillCross(false)) => FlexStart
            _ => Stretch
          }
      }
    }
    RowButton => {
      display = Flex
      flex_direction = Row
      align_items = match props.get("align") {
        Some(Align(a)) => map_align(a)
        _ =>
          match props.get("fill_cross") {
            Some(FillCross(true)) => Stretch
            _ => Center
          }
      }
    }
    Grid => {
      display = Grid
      grid_template_columns = match props.get("grid_columns") {
        Some(GridColumns(cols)) => map_grid_tracks(cols)
        _ => []
      }
      grid_template_rows = match props.get("grid_rows") {
        Some(GridRows(rows)) => map_grid_tracks(rows)
        _ => []
      }
      align_items = match props.get("align") {
        Some(Align(a)) => map_align(a)
        _ => Stretch
      }
      align_content = match props.get("justify") {
        Some(Justify(j)) => map_justify(j)
        _ => FlexStart
      }
    }
    ZStack => {
      display = Flex
      flex_direction = Column
      align_items = Stretch
    }
    Divider => {
      let is_vert = match props.get("vertical") {
        Some(Vertical(true)) => true
        _ => false
      }
      if is_vert {
        if explicit_w is None {
          width = Length(1.0)
        }
      } else if explicit_h is None {
        height = Length(1.0)
      }
      align_self = Some(Stretch)
    }
    _ => ()
  }
  let has_explicit_main = if parent_is_row {
    explicit_w is Some(_)
  } else {
    explicit_h is Some(_)
  }
  let flex_basis : @Layout.Dimension = if flex_grow > 0.0 &&
    !has_explicit_main &&
    parent_main_definite &&
    parent_kind != Scroll &&
    parent_kind != Grid &&
    parent_kind != ZStack &&
    live.kind != Spacer {
    Length(0.0)
  } else {
    Auto
  }
  let flex_shrink : Double = match explicit_shrink {
    Some(v) => v
    None =>
      if live.kind == Spacer || live.kind == Divider {
        0.0
      } else if flex_grow > 0.0 && parent_main_definite {
        1.0
      } else {
        0.0
      }
  }
  // Out-of-flow positioning for children of ZStack.
  let mut position : @Layout.Position = Relative
  let mut inset : @Layout.InsetEdges = @Layout.InsetEdges::auto()
  if parent_kind == ZStack {
    position = Absolute
    match parent_align {
      Stretch =>
        inset = {
          top: Length(parent_pad.top),
          right: Length(parent_pad.right),
          bottom: Length(parent_pad.bottom),
          left: Length(parent_pad.left),
        }
      Start | Center =>
        inset = {
          top: Length(parent_pad.top),
          right: Auto,
          bottom: Auto,
          left: Length(parent_pad.left),
        }
      End =>
        inset = {
          top: Auto,
          right: Length(parent_pad.right),
          bottom: Length(parent_pad.bottom),
          left: Auto,
        }
    }
  }
  {
    ..@Layout.LayoutStyle::default(),
    display,
    flex_direction,
    flex_wrap,
    flex_grow,
    flex_shrink,
    flex_basis,
    width,
    height,
    min_width,
    min_height,
    max_width,
    max_height,
    padding: if live.kind == Scroll || live.kind == Popover {
      @Layout.Edges::zero()
    } else {
      pad
    },
    gap: spacing,
    row_gap,
    column_gap,
    justify_content,
    align_items,
    align_content,
    align_self,
    grid_template_columns,
    grid_template_rows,
    position,
    inset,
  }
}

///|
fn[Node] sync_styles_tree(
  engine : LayoutEngine[Node],
  nodes : Array[LiveNode[Node]],
  parent_kind : @UiNative.NativeKind,
  parent_is_row : Bool,
  parent_align : @UiNative.Align,
  parent_pad : @Layout.Edges,
  parent_w_def : Bool,
  parent_h_def : Bool,
  safe_insets : @UiNative.Insets,
  safe_changed : Bool,
  ancestor_changed : Bool,
) -> Unit {
  let parent_main_def = if parent_is_row { parent_w_def } else { parent_h_def }
  for live in nodes {
    match live.layout_id {
      Some(lid) => {
        let needs_style_update = live.style_dirty ||
          ancestor_changed ||
          (safe_changed && live.props.contains("titlebar_safe_area"))
        if needs_style_update {
          let style = build_layout_style(
            live, parent_kind, parent_is_row, parent_align, parent_pad, parent_main_def,
            safe_insets,
          )
          engine.tree.set_style(lid, style)
          live.style_dirty = false
        }
        if live.content_dirty {
          if !live.kind.is_container() || live.kind == Popover {
            engine.tree.set_node_context(
              lid,
              Some(@Layout.LeafContext::new(text=leaf_context_text(live))),
            )
          }
          live.content_dirty = false
        }
        if live.kind.is_container() {
          let cur_style = engine.tree.style(lid)
          let has_w = live.props.contains("width") ||
            live.props.contains("max_width")
          let has_h = live.props.contains("height")
          let has_grow = cur_style.flex_grow > 0.0
          let stretches_cross = parent_align == Stretch
          let my_w_def = if live.kind == Scroll {
            let horiz = match live.props.get("horizontal") {
              Some(Horizontal(true)) => true
              _ => false
            }
            !horiz && (has_w || parent_w_def)
          } else if live.kind == Popover {
            live.props.contains("width")
          } else if parent_is_row {
            has_w || (has_grow && parent_w_def)
          } else {
            has_w || (stretches_cross && parent_w_def)
          }
          let my_h_def = if live.kind == Scroll {
            let horiz = match live.props.get("horizontal") {
              Some(Horizontal(true)) => true
              _ => false
            }
            horiz && (has_h || parent_h_def)
          } else if live.kind == Popover {
            false
          } else if parent_is_row {
            has_h || (stretches_cross && parent_h_def)
          } else {
            has_h || (has_grow && parent_h_def)
          }
          let my_is_row = match live.kind {
            HStack | RowButton => true
            Scroll =>
              match live.props.get("horizontal") {
                Some(Horizontal(true)) => true
                _ => false
              }
            _ => false
          }
          let my_align : @UiNative.Align = match live.props.get("align") {
            Some(Align(a)) => a
            _ =>
              match live.kind {
                RowButton =>
                  match live.props.get("fill_cross") {
                    Some(FillCross(true)) => Stretch
                    _ => Center
                  }
                VStack | HStack =>
                  match live.props.get("fill_cross") {
                    Some(FillCross(false)) => Start
                    _ => Stretch
                  }
                _ => Stretch
              }
          }
          let my_pad = resolve_padding(live.props, safe_insets)
          sync_styles_tree(
            engine,
            live.children,
            live.kind,
            my_is_row,
            my_align,
            my_pad,
            my_w_def,
            my_h_def,
            safe_insets,
            safe_changed,
            needs_style_update,
          )
        }
      }
      None => ()
    }
  }
}

///|
fn clamp_axis(val : Double, min_v : Double?, max_v : Double?) -> Double {
  let mut out = val
  match max_v {
    Some(hi) => if out > hi { out = hi }
    None => ()
  }
  match min_v {
    Some(lo) => if out < lo { out = lo }
    None => ()
  }
  if out < 0.0 {
    0.0
  } else {
    out
  }
}

///|
fn[Node] make_measure_fn(
  host : HostOps[Node],
  engine : LayoutEngine[Node],
) -> (
  @Layout.LayoutInput,
  @Layout.NodeId,
  @Layout.LeafContext?,
  @Layout.LayoutStyle,
) -> @Layout.LayoutOutput {
  fn(
    input : @Layout.LayoutInput,
    lid : @Layout.NodeId,
    _ctx : @Layout.LeafContext?,
    style : @Layout.LayoutStyle,
  ) -> @Layout.LayoutOutput {
    let parent_w = @Layout.flex_available_definite(input.available.width)
    let parent_h = @Layout.flex_available_definite(input.available.height)
    let styled_w = @Layout.flex_resolve_dimension(style.width, parent_w)
    let styled_h = @Layout.flex_resolve_dimension(style.height, parent_h)
    let min_w = @Layout.flex_resolve_dimension(style.min_width, parent_w)
    let max_w = @Layout.flex_resolve_dimension(style.max_width, parent_w)
    let min_h = @Layout.flex_resolve_dimension(style.min_height, parent_h)
    let max_h = @Layout.flex_resolve_dimension(style.max_height, parent_h)
    let pad_w = style.padding.horizontal()
    let pad_h = style.padding.vertical()
    let known_or_styled_w : Double? = match input.known_width {
      Some(v) => Some(v)
      None => styled_w
    }
    let known_or_styled_h : Double? = match input.known_height {
      Some(v) => Some(v)
      None => styled_h
    }
    match engine.node_by_layout.get(lid) {
      None => {
        let w = match known_or_styled_w {
          Some(v) => v
          None => pad_w
        }
        let h = match known_or_styled_h {
          Some(v) => v
          None => pad_h
        }
        @Layout.LayoutOutput::new(
          width=clamp_axis(w, min_w, max_w),
          height=clamp_axis(h, min_h, max_h),
        )
      }
      Some(live) =>
        match live.kind {
          Spacer => {
            let w = match known_or_styled_w {
              Some(v) => v
              None => 0.0
            }
            let h = match known_or_styled_h {
              Some(v) => v
              None => 0.0
            }
            @Layout.LayoutOutput::new(
              width=clamp_axis(w, min_w, max_w),
              height=clamp_axis(h, min_h, max_h),
            )
          }
          Divider => {
            let w = match known_or_styled_w {
              Some(v) => v
              None => 1.0
            }
            let h = match known_or_styled_h {
              Some(v) => v
              None => 1.0
            }
            @Layout.LayoutOutput::new(
              width=clamp_axis(w, min_w, max_w),
              height=clamp_axis(h, min_h, max_h),
            )
          }
          Scroll => {
            let w = match known_or_styled_w {
              Some(v) => v
              None =>
                match parent_w {
                  Some(v) => v
                  None => pad_w
                }
            }
            let h = match known_or_styled_h {
              Some(v) => v
              None =>
                match parent_h {
                  Some(v) => v
                  None => pad_h
                }
            }
            @Layout.LayoutOutput::new(
              width=clamp_axis(w, min_w, max_w),
              height=clamp_axis(h, min_h, max_h),
            )
          }
          VStack | HStack | ZStack | Grid | RowButton | Root => {
            let w = match known_or_styled_w {
              Some(v) => v
              None => pad_w
            }
            let h = match known_or_styled_h {
              Some(v) => v
              None => pad_h
            }
            @Layout.LayoutOutput::new(
              width=clamp_axis(w, min_w, max_w),
              height=clamp_axis(h, min_h, max_h),
            )
          }
          _ => {
            let raw_avail_w : Double? = match known_or_styled_w {
              Some(v) => Some(v)
              None => parent_w
            }
            let eff_avail_w : Double? = match (raw_avail_w, max_w) {
              (Some(a), Some(m)) => Some(if a < m { a } else { m })
              (Some(a), None) => Some(a)
              (None, Some(m)) => Some(m)
              (None, None) => None
            }
            let raw_avail_h : Double? = match known_or_styled_h {
              Some(v) => Some(v)
              None => parent_h
            }
            let eff_avail_h : Double? = match (raw_avail_h, max_h) {
              (Some(a), Some(m)) => Some(if a < m { a } else { m })
              (Some(a), None) => Some(a)
              (None, Some(m)) => Some(m)
              (None, None) => None
            }
            let (mw, mh) = (host.measure_leaf)(
              live.node,
              eff_avail_w,
              eff_avail_h,
            )
            let w = match known_or_styled_w {
              Some(v) => v
              None => mw
            }
            let h = match known_or_styled_h {
              Some(v) => v
              None => mh
            }
            @Layout.LayoutOutput::new(
              width=clamp_axis(w, min_w, max_w),
              height=clamp_axis(h, min_h, max_h),
            )
          }
        }
    }
  }
}

///|
fn[Node] post_adjust_tree(
  engine : LayoutEngine[Node],
  nodes : Array[LiveNode[Node]],
  measure_fn : (
    @Layout.LayoutInput,
    @Layout.NodeId,
    @Layout.LeafContext?,
    @Layout.LayoutStyle,
  ) -> @Layout.LayoutOutput,
) -> Unit {
  for live in nodes {
    match live.layout_id {
      Some(lid) => {
        if live.kind == Grid {
          // Re-layout container children inside Grid cells using the real host measurer.
          for child in live.children {
            match child.layout_id {
              Some(cid) =>
                if child.kind.is_container() &&
                  child.kind != Scroll &&
                  child.kind != Popover &&
                  !child.children.is_empty() {
                  let cell = engine.tree.unrounded_layout(cid)
                  engine.tree.cache_clear(cid)
                  ignore(
                    engine.tree.compute_child_layout(
                      cid,
                      @Layout.LayoutInput::perform_layout_known(
                        @Layout.SizeSpace::definite(
                          width=cell.width,
                          height=cell.height,
                        ),
                        Some(cell.width),
                        Some(cell.height),
                      ),
                      measure_fn,
                    ),
                  )
                  let laid = engine.tree.unrounded_layout(cid)
                  engine.tree.set_unrounded_layout(cid, {
                    ..laid,
                    x: cell.x,
                    y: cell.y,
                  })
                }
              None => ()
            }
          }
        } else if live.kind == ZStack {
          match live.props.get("align") {
            Some(Align(Center)) => {
              let zbox = engine.tree.unrounded_layout(lid)
              let pad = engine.tree.style(lid).padding
              let inner_w = (zbox.width - pad.horizontal()).max(0.0)
              let inner_h = (zbox.height - pad.vertical()).max(0.0)
              for child in live.children {
                match child.layout_id {
                  Some(cid) => {
                    let cb = engine.tree.unrounded_layout(cid)
                    engine.tree.set_unrounded_layout(cid, {
                      ..cb,
                      x: pad.left + (inner_w - cb.width) / 2.0,
                      y: pad.top + (inner_h - cb.height) / 2.0,
                    })
                  }
                  None => ()
                }
              }
            }
            _ => ()
          }
        }
        if live.kind != Scroll && live.kind != Popover {
          post_adjust_tree(engine, live.children, measure_fn)
        }
      }
      None => ()
    }
  }
}

///|
fn[Node] apply_rounded_frames(
  host : HostOps[Node],
  engine : LayoutEngine[Node],
  nodes : Array[LiveNode[Node]],
  rounded : Map[@Layout.NodeId, @Layout.LayoutBox],
  parent_abs_x : Double,
  parent_abs_y : Double,
  vw : Double,
  vh : Double,
  scale : Double,
  safe_insets : @UiNative.Insets,
  measure_fn : (
    @Layout.LayoutInput,
    @Layout.NodeId,
    @Layout.LeafContext?,
    @Layout.LayoutStyle,
  ) -> @Layout.LayoutOutput,
) -> Unit {
  for live in nodes {
    match live.layout_id {
      Some(lid) =>
        match rounded.get(lid) {
          Some(box_) => {
            let next_frame = @Layout.Rect::new(
              x=box_.x,
              y=box_.y,
              w=box_.width,
              h=box_.height,
            )
            if live.last_frame != Some(next_frame) {
              live.last_frame = Some(next_frame)
              (host.set_frame)(
                live.node,
                next_frame.x,
                next_frame.y,
                next_frame.w,
                next_frame.h,
              )
            }
            let abs_x = parent_abs_x + box_.x
            let abs_y = parent_abs_y + box_.y
            if live.kind == Scroll {
              layout_scroll_subpass(
                host,
                engine,
                live,
                box_.width,
                box_.height,
                abs_x,
                abs_y,
                vw,
                vh,
                scale,
                safe_insets,
                measure_fn,
              )
            } else if live.kind == Popover {
              layout_popover_subpass(
                host,
                engine,
                live,
                @Layout.Rect::new(x=abs_x, y=abs_y, w=box_.width, h=box_.height),
                vw,
                vh,
                scale,
                safe_insets,
                measure_fn,
              )
            } else if live.kind.is_container() {
              apply_rounded_frames(
                host,
                engine,
                live.children,
                rounded,
                abs_x,
                abs_y,
                vw,
                vh,
                scale,
                safe_insets,
                measure_fn,
              )
            }
          }
          None => ()
        }
      None => ()
    }
  }
}

///|
fn[Node] layout_scroll_subpass(
  host : HostOps[Node],
  engine : LayoutEngine[Node],
  live : LiveNode[Node],
  inner_w : Double,
  inner_h : Double,
  abs_x : Double,
  abs_y : Double,
  vw : Double,
  vh : Double,
  scale : Double,
  safe_insets : @UiNative.Insets,
  measure_fn : (
    @Layout.LayoutInput,
    @Layout.NodeId,
    @Layout.LeafContext?,
    @Layout.LayoutStyle,
  ) -> @Layout.LayoutOutput,
) -> Unit {
  match live.sub_layout_id {
    None => ()
    Some(sub_lid) => {
      let horizontal = match live.props.get("horizontal") {
        Some(Horizontal(true)) => true
        _ => false
      }
      let pad = resolve_padding(live.props, safe_insets)
      let spacing = match live.props.get("spacing") {
        Some(Spacing(v)) => v
        _ => 0.0
      }
      let align_items : @Layout.AlignItems = match live.props.get("align") {
        Some(Align(a)) => map_align(a)
        _ => Stretch
      }
      let justify_content : @Layout.AlignContent = match
        live.props.get("justify") {
        Some(Justify(j)) => map_justify(j)
        _ => FlexStart
      }
      let flex_wrap : @Layout.FlexWrap = match live.props.get("wrap") {
        Some(Wrap(w)) => map_wrap(w)
        _ => NoWrap
      }
      let doc_style : @Layout.LayoutStyle = {
        ..@Layout.LayoutStyle::default(),
        display: Flex,
        flex_direction: if horizontal {
          Row
        } else {
          Column
        },
        flex_wrap,
        width: if horizontal {
          Auto
        } else {
          Length(inner_w)
        },
        height: if horizontal {
          Length(inner_h)
        } else {
          Auto
        },
        padding: pad,
        gap: spacing,
        align_items,
        justify_content,
      }
      engine.tree.set_style(sub_lid, doc_style)
      let avail : @Layout.SizeSpace = if horizontal {
        { width: MaxContent, height: Definite(inner_h), }
      } else {
        { width: Definite(inner_w), height: MaxContent, }
      }
      ignore(
        engine.tree.compute_layout_with_measure(sub_lid, avail, measure_fn),
      )
      post_adjust_tree(engine, live.children, measure_fn)
      let sub_rounded = engine.tree.round_tree_cumulative(sub_lid, scale)
      apply_rounded_frames(
        host,
        engine,
        live.children,
        sub_rounded,
        abs_x,
        abs_y,
        vw,
        vh,
        scale,
        safe_insets,
        measure_fn,
      )
      let sub_box = match sub_rounded.get(sub_lid) {
        Some(b) => b
        None => engine.tree.unrounded_layout(sub_lid)
      }
      let doc_w = if horizontal {
        inner_w.max(sub_box.width)
      } else {
        sub_box.width
      }
      let doc_h = inner_h.max(sub_box.height)
      if live.last_scroll_size != Some((doc_w, doc_h)) {
        live.last_scroll_size = Some((doc_w, doc_h))
        (host.set_scroll_content_size)(live.node, doc_w, doc_h)
      }
    }
  }
}

///|
fn[Node] layout_popover_subpass(
  host : HostOps[Node],
  engine : LayoutEngine[Node],
  live : LiveNode[Node],
  anchor_rect : @Layout.Rect,
  vw : Double,
  vh : Double,
  scale : Double,
  safe_insets : @UiNative.Insets,
  measure_fn : (
    @Layout.LayoutInput,
    @Layout.NodeId,
    @Layout.LeafContext?,
    @Layout.LayoutStyle,
  ) -> @Layout.LayoutOutput,
) -> Unit {
  let is_open = match live.props.get("open") {
    Some(Open(true)) => true
    _ => false
  }
  if !is_open {
    live.last_popover_size = None
    return
  }
  match live.sub_layout_id {
    None => ()
    Some(sub_lid) => {
      let explicit_w : Double? = match live.props.get("width") {
        Some(Width(w)) => Some(w)
        _ => None
      }
      let explicit_h : Double? = match live.props.get("height") {
        Some(Height(h)) => Some(h)
        _ => None
      }
      let pad = resolve_padding(live.props, safe_insets)
      let spacing = match live.props.get("spacing") {
        Some(Spacing(v)) => v
        _ => 0.0
      }
      let pop_style : @Layout.LayoutStyle = {
        ..@Layout.LayoutStyle::default(),
        display: Flex,
        flex_direction: Column,
        align_items: Stretch,
        width: match explicit_w {
          Some(w) => Length(w)
          None => Auto
        },
        height: match explicit_h {
          Some(h) => Length(h)
          None => Auto
        },
        padding: pad,
        gap: spacing,
      }
      engine.tree.set_style(sub_lid, pop_style)
      let avail : @Layout.SizeSpace = {
        width: match explicit_w {
          Some(w) => Definite(w)
          None => MaxContent
        },
        height: MaxContent,
      }
      ignore(
        engine.tree.compute_layout_with_measure(sub_lid, avail, measure_fn),
      )
      post_adjust_tree(engine, live.children, measure_fn)
      let nat_box = engine.tree.unrounded_layout(sub_lid)
      let natural_w = match explicit_w {
        Some(w) => w
        None => nat_box.width
      }
      let natural_h = match explicit_h {
        Some(h) => h
        None => nat_box.height
      }
      let viewport_rect = @Layout.Rect::new(x=0.0, y=0.0, w=vw, h=vh)
      let cfg : @LayoutVirtual.OverlayConfig = {
        ..@LayoutVirtual.OverlayConfig::default(),
        placement: OverlayBottom,
        align: OverlayAlignStart,
        offset: 4.0,
        margin: 8.0,
      }
      let placed = @LayoutVirtual.overlay_place_fitted(
        anchor_rect,
        natural_w~,
        natural_h~,
        viewport_rect,
        cfg,
        rtl=false,
      )
      let placed_w = @Layout.round_points_to_device(
        natural_w.min(placed.available_w).max(0.0),
        scale,
      )
      let placed_h = @Layout.round_points_to_device(
        natural_h.min(placed.available_h).max(0.0),
        scale,
      )
      if placed_w < natural_w || placed_h < natural_h {
        engine.tree.set_style(sub_lid, {
          ..pop_style,
          width: Length(placed_w),
          height: Length(placed_h),
        })
        ignore(
          engine.tree.compute_layout_with_measure(
            sub_lid,
            @Layout.SizeSpace::definite(width=placed_w, height=placed_h),
            measure_fn,
          ),
        )
        post_adjust_tree(engine, live.children, measure_fn)
      }
      let sub_rounded = engine.tree.round_tree_cumulative(sub_lid, scale)
      apply_rounded_frames(
        host,
        engine,
        live.children,
        sub_rounded,
        placed.origin_x,
        placed.origin_y,
        vw,
        vh,
        scale,
        safe_insets,
        measure_fn,
      )
      if live.last_popover_size != Some((placed_w, placed_h)) {
        live.last_popover_size = Some((placed_w, placed_h))
        (host.set_popover_frame)(live.node, placed_w, placed_h)
      }
    }
  }
}

///|
fn[Node] run_layout_pass(
  host : HostOps[Node],
  engine : LayoutEngine[Node],
  live_children : Array[LiveNode[Node]],
  force~ : Bool = false,
) -> Unit {
  let (vw, vh, scale) = (host.viewport_size)()
  let safe_insets = (host.titlebar_safe_insets)()
  let viewport_changed = vw != engine.last_vw ||
    vh != engine.last_vh ||
    scale != engine.last_scale
  let safe_changed = safe_insets != engine.last_safe_insets
  if !force && !engine.needs_layout && !viewport_changed && !safe_changed {
    return
  }
  engine.last_vw = vw
  engine.last_vh = vh
  engine.last_scale = scale
  engine.last_safe_insets = safe_insets
  engine.needs_layout = false
  let root_style : @Layout.LayoutStyle = {
    ..@Layout.LayoutStyle::default(),
    display: Flex,
    flex_direction: Column,
    align_items: Stretch,
    width: Length(vw),
    height: Length(vh),
  }
  engine.tree.set_style(engine.root_id, root_style)
  engine.tree.cache_clear(engine.root_id)
  for lid, live in engine.node_by_layout {
    if live.kind.is_container() {
      engine.tree.cache_clear(lid)
      match live.sub_layout_id {
        Some(sid) => engine.tree.cache_clear(sid)
        None => ()
      }
    }
  }
  sync_styles_tree(
    engine,
    live_children,
    Root,
    false,
    Stretch,
    @Layout.Edges::zero(),
    true,
    true,
    safe_insets,
    safe_changed,
    false,
  )
  let measure_fn = make_measure_fn(host, engine)
  ignore(
    engine.tree.compute_layout_with_measure(
      engine.root_id,
      @Layout.SizeSpace::definite(width=vw, height=vh),
      measure_fn,
    ),
  )
  post_adjust_tree(engine, live_children, measure_fn)
  let rounded = engine.tree.round_tree_cumulative(engine.root_id, scale)
  apply_rounded_frames(
    host, engine, live_children, rounded, 0.0, 0.0, vw, vh, scale, safe_insets, measure_fn,
  )
}

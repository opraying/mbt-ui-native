/// - **Overlay**: c-procedural — Fabric dual-mode style cascade, Tailwind v4 layout/visual resolution, transition tracking, and visual patch emission for `UiNativeReconciler`.

///|
priv struct StyleState {
  engine : @FabricStyle.StyleEngine
  transitions : @FabricStyle.TransitionTracker
  mut dark : Bool
  mut window_active : Bool
  mut reduce_motion : Bool
  mut rtl : Bool
  mut dirty : Bool
}

///|
fn StyleState::new(
  design? : @TailwindTokens.DesignSystemSpec,
  dark~ : Bool = false,
  window_active~ : Bool = true,
  reduce_motion~ : Bool = false,
  rtl~ : Bool = false,
) -> StyleState {
  {
    engine: @FabricStyle.StyleEngine::new(design?),
    transitions: @FabricStyle.TransitionTracker::new(),
    dark,
    window_active,
    reduce_motion,
    rtl,
    dirty: false,
  }
}

///|
fn default_chrome_for_kind(
  _kind : @UiNative.NativeKind,
  _props : Map[String, NativeProp],
) -> @FabricStyle.ChromeMode {
  Styled
}

///|
fn default_row_for_kind(
  kind : @UiNative.NativeKind,
  props : Map[String, NativeProp],
) -> Bool {
  match kind {
    HStack | RowButton => true
    Scroll =>
      match props.get("horizontal") {
        Some(Horizontal(true)) => true
        _ => false
      }
    _ => false
  }
}

///|
fn map_font_weight_num(w : @UiNative.FontWeight) -> Int32 {
  match w {
    Regular => 400
    Medium => 500
    Semibold => 600
    Bold => 700
  }
}

///|
fn map_align_to_tw(a : @UiNative.Align) -> @TailwindTokens.AlignItems {
  match a {
    Start => FlexStart
    Center => Center
    End => FlexEnd
    Stretch => Stretch
  }
}

///|
fn map_justify_to_tw(j : @UiNative.Justify) -> @TailwindTokens.JustifyContent {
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
fn map_wrap_to_tw(w : @UiNative.WrapMode) -> @TailwindTokens.FlexWrap {
  match w {
    NoWrap => NoWrap
    Wrap => Wrap
  }
}

///|
fn base_patch_from_legacy_props(
  props : Map[String, NativeProp],
) -> @FabricStyle.StylePatch {
  let mut p = @FabricStyle.StylePatch::empty()
  match props.get("width") {
    Some(Width(v)) if v > 0.0 => p = { ..p, width: Override(Points(v)), }
    _ => ()
  }
  match props.get("height") {
    Some(Height(v)) if v > 0.0 => p = { ..p, height: Override(Points(v)), }
    _ => ()
  }
  match props.get("min_width") {
    Some(MinWidth(v)) if v > 0.0 => p = { ..p, min_width: Override(Points(v)), }
    _ => ()
  }
  match props.get("max_width") {
    Some(MaxWidth(v)) if v > 0.0 => p = { ..p, max_width: Override(Points(v)), }
    _ => ()
  }
  match props.get("min_height") {
    Some(MinHeight(v)) if v > 0.0 =>
      p = { ..p, min_height: Override(Points(v)), }
    _ => ()
  }
  match props.get("max_height") {
    Some(MaxHeight(v)) if v > 0.0 =>
      p = { ..p, max_height: Override(Points(v)), }
    _ => ()
  }
  match props.get("padding") {
    Some(Padding(ins)) =>
      p = {
        ..p,
        padding: Override({
          top: ins.top,
          right: ins.right,
          bottom: ins.bottom,
          left: ins.left,
        }),
      }
    _ => ()
  }
  match props.get("spacing") {
    Some(Spacing(v)) => p = { ..p, gap_row: Override(v), gap_col: Override(v), }
    _ => ()
  }
  match props.get("row_gap") {
    Some(RowGap(v)) => p = { ..p, gap_row: Override(v), }
    _ => ()
  }
  match props.get("column_gap") {
    Some(ColumnGap(v)) => p = { ..p, gap_col: Override(v), }
    _ => ()
  }
  match props.get("flex_grow") {
    Some(FlexGrow(v)) => p = { ..p, flex_grow: Override(v), }
    _ =>
      match props.get("grow") {
        Some(Grow(true)) => p = { ..p, flex_grow: Override(1.0), }
        _ => ()
      }
  }
  match props.get("flex_shrink") {
    Some(FlexShrink(v)) => p = { ..p, flex_shrink: Override(v), }
    _ => ()
  }
  match props.get("align") {
    Some(Align(a)) => p = { ..p, align_items: Override(map_align_to_tw(a)), }
    _ => ()
  }
  match props.get("justify") {
    Some(Justify(j)) =>
      p = { ..p, justify_content: Override(map_justify_to_tw(j)), }
    _ => ()
  }
  match props.get("wrap") {
    Some(Wrap(w)) => p = { ..p, flex_wrap: Override(map_wrap_to_tw(w)), }
    _ => ()
  }
  match props.get("corner_radius") {
    Some(CornerRadius(r)) if r > 0.0 => p = { ..p, corner_radius: Override(r), }
    _ => ()
  }
  match props.get("opacity") {
    Some(Opacity(op)) => p = { ..p, opacity: Override(op), }
    _ => ()
  }
  match props.get("font_size") {
    Some(FontSize(sz)) if sz > 0.0 => p = { ..p, font_size: Override(sz), }
    _ => ()
  }
  match props.get("font_weight") {
    Some(FontWeight(w)) =>
      p = { ..p, font_weight: Override(map_font_weight_num(w)), }
    _ => ()
  }
  let mut has_tr = false
  let mut tx = 0.0
  let mut ty = 0.0
  let mut sx = 1.0
  let mut sy = 1.0
  match props.get("translate_x") {
    Some(TranslateX(v)) => {
      tx = v
      has_tr = true
    }
    _ => ()
  }
  match props.get("translate_y") {
    Some(TranslateY(v)) => {
      ty = v
      has_tr = true
    }
    _ => ()
  }
  match props.get("scale_x") {
    Some(ScaleX(v)) => {
      sx = v
      has_tr = true
    }
    _ => ()
  }
  match props.get("scale_y") {
    Some(ScaleY(v)) => {
      sy = v
      has_tr = true
    }
    _ => ()
  }
  if has_tr {
    p = { ..p, transform: Override({ tx, ty, sx, sy, rotate_deg: 0.0, }), }
  }
  p
}

///|
fn[Node] collect_focus_within(
  nodes : Array[LiveNode[Node]],
  out : Map[Int32, Bool],
) -> Bool {
  let mut any = false
  for live in nodes {
    if live.disposed {
      continue
    }
    let child_has = if !live.children.is_empty() {
      collect_focus_within(live.children, out)
    } else {
      false
    }
    if live.focused || child_has {
      out[live.id] = true
      any = true
    }
  }
  any
}

///|
fn[Node] node_state_mask(
  live : LiveNode[Node],
  window_active : Bool,
  focus_within : Bool,
) -> UInt32 {
  let mut mask : UInt32 = 0U
  if live.hovered {
    mask = mask | @Tailwind.TW_STATE_HOVERED
  }
  if live.pressed {
    mask = mask | @Tailwind.TW_STATE_PRESSED
  }
  if live.focused {
    mask = mask | @Tailwind.TW_STATE_FOCUSED
  }
  if live.focus_visible {
    mask = mask | @Tailwind.TW_STATE_FOCUS_VISIBLE
  }
  if live.focused || focus_within {
    mask = mask | @Tailwind.TW_STATE_FOCUS_WITHIN
  }
  match live.props.get("disabled") {
    Some(Disabled(true)) => mask = mask | @Tailwind.TW_STATE_DISABLED
    _ => ()
  }
  match live.props.get("checked") {
    Some(Checked(true)) => mask = mask | @Tailwind.TW_STATE_CHECKED
    _ => ()
  }
  match live.props.get("selected") {
    Some(Selected(s)) if !s.is_empty() =>
      mask = mask | @Tailwind.TW_STATE_SELECTED
    _ =>
      match live.props.get("surface") {
        Some(Surface(SelectedRow)) => mask = mask | @Tailwind.TW_STATE_SELECTED
        _ => ()
      }
  }
  if !window_active {
    mask = mask | @FabricStyle.STATE_WINDOW_INACTIVE
  }
  mask
}

///|
fn is_style_trigger_prop(key : String) -> Bool {
  match key {
    "class"
    | "chrome"
    | "disabled"
    | "checked"
    | "selected"
    | "surface"
    | "variant"
    | "padding"
    | "spacing"
    | "row_gap"
    | "column_gap"
    | "width"
    | "height"
    | "min_width"
    | "max_width"
    | "min_height"
    | "max_height"
    | "grow"
    | "flex_grow"
    | "flex_shrink"
    | "align"
    | "justify"
    | "wrap"
    | "corner_radius"
    | "opacity"
    | "font_size"
    | "font_weight"
    | "translate_x"
    | "translate_y"
    | "scale_x"
    | "scale_y" => true
    _ => false
  }
}

///|
fn inherited_has_text_overrides(inherited : @FabricStyle.InheritedContext) -> Bool {
  inherited.text_color.a() > 0 ||
  inherited.font_size > 0.0 ||
  inherited.font_weight > 0 ||
  inherited.italic ||
  inherited.font_family is Some(_)
}

///|
fn[Node] resolve_style_subtree(
  host : HostOps[Node],
  style_state : StyleState,
  layout_engine : LayoutEngine[Node]?,
  ensure_listener : (LiveNode[Node]) -> Unit,
  nodes : Array[LiveNode[Node]],
  inherited : @FabricStyle.InheritedContext,
  ancestor_styled : Bool,
  focus_within_ids : Map[Int32, Bool],
) -> Bool {
  let mut layout_changed = false
  let count = nodes.length()
  let has_inherited_text = ancestor_styled && inherited_has_text_overrides(inherited)
  for idx in 0..<count {
    let live = nodes[idx]
    if live.disposed {
      continue
    }
    let self_styled = !live.class_name.is_empty() ||
      live.chrome_override is Some(_)
    let apply_inherited_label = !self_styled &&
      has_inherited_text &&
      (live.kind == Label || live.kind == Paragraph)
    if !self_styled && !apply_inherited_label {
      if live.committed_visuals is Some(prev_vis) {
        style_state.transitions.remove_node(live.id)
        let reset_vis : @FabricStyle.NodeVisuals = {
          ..@FabricStyle.NodeVisuals::default(),
          chrome_mode: default_chrome_for_kind(live.kind, live.props),
        }
        let (vpatch, vchanged) = @FabricStyle.diff_visuals(
          Some(prev_vis),
          reset_vis,
        )
        if vchanged {
          (host.apply_visuals)(live.node, reset_vis, vpatch)
        }
        live.committed_visuals = None
      }
      if live.resolved_layout is Some(_) {
        live.resolved_layout = None
        (host.apply_layout)(live.node, None)
        if !host.engine_layout {
          for k, prop in live.props {
            if k != "class" && k != "chrome" && is_layout_style_prop(k) {
              (host.set_prop)(live.node, prop)
            }
          }
        }
        live.style_dirty = true
        layout_changed = true
        match layout_engine {
          Some(eng) => eng.needs_layout = true
          None => ()
        }
      }
      if live.tracked_states != 0U {
        live.tracked_states = 0U
        (host.set_tracked_states)(live.node, 0U)
        ensure_listener(live)
      }
      if !live.children.is_empty() {
        if resolve_style_subtree(
            host,
            style_state,
            layout_engine,
            ensure_listener,
            live.children,
            inherited,
            ancestor_styled,
            focus_within_ids,
          ) {
          layout_changed = true
        }
      }
      continue
    }
    let mut pos_mask : UInt32 = 0U
    if idx == 0 {
      pos_mask = pos_mask | @Tailwind.TW_POS_FIRST
    }
    if idx + 1 == count {
      pos_mask = pos_mask | @Tailwind.TW_POS_LAST
    }
    if count == 1 {
      pos_mask = pos_mask | @Tailwind.TW_POS_ONLY
    }
    if idx % 2 == 0 {
      pos_mask = pos_mask | @Tailwind.TW_POS_ODD
    } else {
      pos_mask = pos_mask | @Tailwind.TW_POS_EVEN
    }
    let resolved = style_state.engine.resolve(
      class_str=live.class_name,
      base_patch=base_patch_from_legacy_props(live.props),
      inherited~,
      states=node_state_mask(
        live,
        style_state.window_active,
        focus_within_ids.get(live.id).unwrap_or(false),
      ),
      position=pos_mask,
      default_chrome=default_chrome_for_kind(live.kind, live.props),
      chrome_override?=live.chrome_override,
      default_row=default_row_for_kind(live.kind, live.props),
    )
    if live.tracked_states != resolved.tracked_states {
      live.tracked_states = resolved.tracked_states
      (host.set_tracked_states)(live.node, resolved.tracked_states)
      ensure_listener(live)
    }
    let effective_visuals = style_state.transitions.sync_target(
      live.id,
      live.committed_visuals,
      resolved.visuals,
      reduce_motion=style_state.reduce_motion,
    )
    let (vpatch, vchanged) = @FabricStyle.diff_visuals(
      live.committed_visuals,
      effective_visuals,
    )
    if vchanged {
      live.committed_visuals = Some(effective_visuals)
      (host.apply_visuals)(live.node, effective_visuals, vpatch)
    }
    let next_layout : @Taffy.LayoutStyle? = if self_styled {
      Some(resolved.layout)
    } else {
      None
    }
    if live.resolved_layout != next_layout {
      live.resolved_layout = next_layout
      (host.apply_layout)(live.node, next_layout)
      live.style_dirty = true
      layout_changed = true
      match layout_engine {
        Some(eng) => eng.needs_layout = true
        None => ()
      }
    }
    if !live.children.is_empty() {
      if resolve_style_subtree(
          host,
          style_state,
          layout_engine,
          ensure_listener,
          live.children,
          resolved.child_inherited,
          true,
          focus_within_ids,
        ) {
        layout_changed = true
      }
    }
  }
  layout_changed
}

///|
fn[Node] run_style_pass(
  host : HostOps[Node],
  style_state : StyleState,
  layout_engine : LayoutEngine[Node]?,
  ensure_listener : (LiveNode[Node]) -> Unit,
  root_children : Array[LiveNode[Node]],
) -> Bool {
  if !style_state.dirty {
    return false
  }
  style_state.dirty = false
  let (vw, vh, _scale) = (host.viewport_size)()
  let base_inherited : @FabricStyle.InheritedContext = {
    ..@FabricStyle.InheritedContext::default(),
    dark: style_state.dark,
    window_active: style_state.window_active,
    reduce_motion: style_state.reduce_motion,
    rtl: style_state.rtl,
    viewport_w: vw,
    viewport_h: vh,
    container_w: vw,
  }
  let focus_within_ids : Map[Int32, Bool] = Map([])
  ignore(collect_focus_within(root_children, focus_within_ids))
  resolve_style_subtree(
    host, style_state, layout_engine, ensure_listener, root_children, base_inherited,
    false, focus_within_ids,
  )
}

///|
fn[Node] step_style_transitions(
  host : HostOps[Node],
  style_state : StyleState,
  nodes_by_id : Map[Int32, LiveNode[Node]],
  dt_ms : Double,
) -> Bool {
  if !style_state.transitions.has_active() {
    return false
  }
  let updates = style_state.transitions.step(dt_ms)
  for pair in updates {
    let (id, next_vis) = pair
    match nodes_by_id.get(id) {
      Some(live) if !live.disposed => {
        let (patch, changed) = @FabricStyle.diff_visuals(
          live.committed_visuals,
          next_vis,
        )
        if changed {
          live.committed_visuals = Some(next_vis)
          (host.apply_visuals)(live.node, next_vis, patch)
        }
      }
      _ => ()
    }
  }
  style_state.transitions.has_active()
}

///|
fn DomNativeSurface::run_host_effect(
  self : DomNativeSurface,
  kind : String,
  target : Int32?,
  arg : String,
) -> String {
  match kind {
    "copy_clipboard" => {
      let nav = @JsRuntime.global_this().get_prop("navigator")
      if !@JsRuntime.is_nullish(nav) {
        let clip = nav.get_prop("clipboard")
        if !@JsRuntime.is_nullish(clip) {
          let wt = clip.get_prop("writeText")
          if !@JsRuntime.is_nullish(wt) {
            ignore(clip.call("writeText", [@JsRuntime.any(arg)]))
          }
        }
      }
      "ok"
    }
    "native_focus" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) => {
              let el_any = node.focus_el().as_any()
              if !@JsRuntime.is_nullish(el_any.get_prop("focus")) {
                ignore(el_any.call("focus", []))
                "true"
              } else {
                "false"
              }
            }
            None => "false"
          }
        None => "false"
      }
    "native_blur" =>
      match target {
        Some(id) =>
          match self.nodes.get(id) {
            Some(node) => {
              let el_any = node.focus_el().as_any()
              if !@JsRuntime.is_nullish(el_any.get_prop("blur")) {
                ignore(el_any.call("blur", []))
                "true"
              } else {
                "false"
              }
            }
            None => "false"
          }
        None => "false"
      }
    _ => ""
  }
}

///|
fn dom_taffy_dim_css(d : @Taffy.Dimension) -> String {
  match d {
    Length(v) => "\{v}px"
    Percent(p) => "\{p * 100.0}%"
    Auto => ""
    _ => ""
  }
}

///|
fn dom_taffy_align_items_css(a : @Taffy.AlignItems) -> String {
  match a {
    FlexStart | Start => "flex-start"
    Center => "center"
    FlexEnd | End => "flex-end"
    Stretch => "stretch"
    Baseline => "baseline"
    _ => ""
  }
}

///|
fn dom_taffy_justify_css(j : @Taffy.AlignContent) -> String {
  match j {
    FlexStart | Start => "flex-start"
    Center => "center"
    FlexEnd | End => "flex-end"
    SpaceBetween => "space-between"
    SpaceAround => "space-around"
    SpaceEvenly => "space-evenly"
    Stretch => "stretch"
    _ => ""
  }
}

///|
fn DomNativeSurface::apply_layout(
  self : DomNativeSurface,
  id : Int32,
  layout_opt : @Taffy.LayoutStyle?,
) -> Unit {
  guard self.nodes.get(id) is Some(node) else { return }
  let outer = node.outer_el()
  match layout_opt {
    None => {
      node.layout_display = ""
      if !node.hidden {
        set_style(outer, "display", "")
      }
      set_style(outer, "flexDirection", "")
      set_style(outer, "flexWrap", "")
      set_style(outer, "flexGrow", "")
      set_style(outer, "flexShrink", "")
      set_style(outer, "flexBasis", "")
      set_style(outer, "alignItems", "")
      set_style(outer, "alignSelf", "")
      set_style(outer, "justifyContent", "")
      set_style(outer, "rowGap", "")
      set_style(outer, "columnGap", "")
      set_style(outer, "paddingTop", "")
      set_style(outer, "paddingRight", "")
      set_style(outer, "paddingBottom", "")
      set_style(outer, "paddingLeft", "")
      set_style(outer, "marginTop", "")
      set_style(outer, "marginRight", "")
      set_style(outer, "marginBottom", "")
      set_style(outer, "marginLeft", "")
      set_style(outer, "width", "")
      set_style(outer, "height", "")
      set_style(outer, "minWidth", "")
      set_style(outer, "maxWidth", "")
      set_style(outer, "minHeight", "")
      set_style(outer, "maxHeight", "")
      set_style(outer, "position", "")
      set_style(outer, "top", "")
      set_style(outer, "right", "")
      set_style(outer, "bottom", "")
      set_style(outer, "left", "")
    }
    Some(st) => {
      let disp = match st.display {
        DisplayNone => "none"
        Flex => "flex"
        Grid => "grid"
        Block | FlowRoot => "block"
        _ => ""
      }
      node.layout_display = disp
      if !node.hidden {
        set_style(outer, "display", disp)
      }
      set_style(
        outer,
        "flexDirection",
        match st.flex_direction {
          Row => "row"
          RowReverse => "row-reverse"
          Column => "column"
          ColumnReverse => "column-reverse"
        },
      )
      set_style(
        outer,
        "flexWrap",
        match st.flex_wrap {
          NoWrap => "nowrap"
          Wrap => "wrap"
          WrapReverse => "wrap-reverse"
          _ => "wrap"
        },
      )
      set_style(
        outer,
        "flexGrow",
        if st.flex_grow > 0.0 {
          st.flex_grow.to_string()
        } else {
          ""
        },
      )
      set_style(
        outer,
        "flexShrink",
        if st.flex_shrink != 1.0 {
          st.flex_shrink.to_string()
        } else {
          ""
        },
      )
      set_style(outer, "flexBasis", dom_taffy_dim_css(st.flex_basis))
      set_style(outer, "alignItems", dom_taffy_align_items_css(st.align_items))
      set_style(
        outer,
        "alignSelf",
        match st.align_self {
          Some(a) => dom_taffy_align_items_css(a)
          None => ""
        },
      )
      set_style(
        outer,
        "justifyContent",
        dom_taffy_justify_css(st.justify_content),
      )
      let rg = if st.row_gap > 0.0 { st.row_gap } else { st.gap }
      let cg = if st.column_gap > 0.0 { st.column_gap } else { st.gap }
      set_style(outer, "rowGap", if rg > 0.0 { "\{rg}px" } else { "" })
      set_style(outer, "columnGap", if cg > 0.0 { "\{cg}px" } else { "" })
      set_style(
        outer,
        "paddingTop",
        if st.padding.top > 0.0 {
          "\{st.padding.top}px"
        } else {
          ""
        },
      )
      set_style(
        outer,
        "paddingRight",
        if st.padding.right > 0.0 {
          "\{st.padding.right}px"
        } else {
          ""
        },
      )
      set_style(
        outer,
        "paddingBottom",
        if st.padding.bottom > 0.0 {
          "\{st.padding.bottom}px"
        } else {
          ""
        },
      )
      set_style(
        outer,
        "paddingLeft",
        if st.padding.left > 0.0 {
          "\{st.padding.left}px"
        } else {
          ""
        },
      )
      set_style(
        outer,
        "marginTop",
        if st.margin.top != 0.0 {
          "\{st.margin.top}px"
        } else {
          ""
        },
      )
      set_style(
        outer,
        "marginRight",
        if st.margin.right != 0.0 {
          "\{st.margin.right}px"
        } else {
          ""
        },
      )
      set_style(
        outer,
        "marginBottom",
        if st.margin.bottom != 0.0 {
          "\{st.margin.bottom}px"
        } else {
          ""
        },
      )
      set_style(
        outer,
        "marginLeft",
        if st.margin.left != 0.0 {
          "\{st.margin.left}px"
        } else {
          ""
        },
      )
      set_style(outer, "width", dom_taffy_dim_css(st.width))
      set_style(outer, "height", dom_taffy_dim_css(st.height))
      set_style(outer, "minWidth", dom_taffy_dim_css(st.min_width))
      set_style(outer, "maxWidth", dom_taffy_dim_css(st.max_width))
      set_style(outer, "minHeight", dom_taffy_dim_css(st.min_height))
      set_style(outer, "maxHeight", dom_taffy_dim_css(st.max_height))
      set_style(
        outer,
        "position",
        match st.position {
          Absolute => "absolute"
          Fixed => "fixed"
          Sticky => "sticky"
          Relative | Static => ""
        },
      )
      set_style(outer, "top", dom_taffy_dim_css(st.inset.top))
      set_style(outer, "right", dom_taffy_dim_css(st.inset.right))
      set_style(outer, "bottom", dom_taffy_dim_css(st.inset.bottom))
      set_style(outer, "left", dom_taffy_dim_css(st.inset.left))
    }
  }
}

///|
fn DomNativeSurface::sync_tracked_listeners(
  self : DomNativeSurface,
  node : DomNode,
) -> Unit {
  ignore(self)
  for sub in node.tracked_subs {
    sub.cancel()
  }
  node.tracked_subs.clear()
  if node.disposed {
    return
  }
  let el = node.outer_el()
  let want_hover = node.hover_enabled ||
    (node.tracked_states & @UiNativeReconciler.TRACKED_STATE_HOVERED) != 0U
  let want_press = (
      node.tracked_states & @UiNativeReconciler.TRACKED_STATE_PRESSED
    ) !=
    0U
  let want_focus = (
      node.tracked_states & @UiNativeReconciler.TRACKED_STATE_FOCUSED
    ) !=
    0U
  if want_hover {
    node.tracked_subs.push(
      el.on("pointerenter", fn(_ev) { node.emit(Hover(true)) }),
    )
    node.tracked_subs.push(
      el.on("pointerleave", fn(_ev) { node.emit(Hover(false)) }),
    )
  }
  if want_press {
    node.tracked_subs.push(el.on("pointerdown", fn(_ev) { node.emit(PressIn) }))
    node.tracked_subs.push(el.on("pointerup", fn(_ev) { node.emit(PressOut) }))
    node.tracked_subs.push(
      el.on("pointercancel", fn(_ev) { node.emit(PressOut) }),
    )
  }
  if want_focus {
    match node.widget {
      DInput(_) => () // DInput already binds focus/blur in create_node
      _ => {
        node.tracked_subs.push(
          el.on("focusin", fn(_ev) { node.emit(Focus(true)) }),
        )
        node.tracked_subs.push(
          el.on("focusout", fn(_ev) { node.emit(Focus(false)) }),
        )
      }
    }
  }
}

///|
fn DomNativeSurface::set_tracked_states(
  self : DomNativeSurface,
  id : Int32,
  mask : UInt32,
) -> Unit {
  guard self.nodes.get(id) is Some(node) else { return }
  if node.tracked_states == mask {
    return
  }
  node.tracked_states = mask
  self.sync_tracked_listeners(node)
}

///|
fn DomNativeSurface::viewport_size(
  self : DomNativeSurface,
) -> (Double, Double, Double) {
  let c_any = self.container.as_any()
  let cw_any = c_any.get_prop("clientWidth")
  let ch_any = c_any.get_prop("clientHeight")
  let w : Double = if @JsRuntime.is_nullish(cw_any) {
    1280.0
  } else {
    let v : Double = @JsRuntime.from_any(cw_any)
    if v > 0.0 {
      v
    } else {
      1280.0
    }
  }
  let h : Double = if @JsRuntime.is_nullish(ch_any) {
    820.0
  } else {
    let v : Double = @JsRuntime.from_any(ch_any)
    if v > 0.0 {
      v
    } else {
      820.0
    }
  }
  (w, h, 1.0)
}

///|
fn DomNativeSurface::schedule_frame(
  self : DomNativeSurface,
  frame_cb : () -> Unit,
) -> Unit {
  if self.closed {
    return
  }
  ignore(
    @JsRuntime.request_animation_frame(fn(_ts) {
      if !self.closed {
        frame_cb()
      }
    }),
  ) catch {
    _ =>
      @JsRuntime.queue_microtask(
        @JsRuntime.from_fn0(fn() { if !self.closed { frame_cb() } }),
      )
  }
}

///|
/// Build a `@UiNativeReconciler.HostOps[Int32]` table backed by this browser DOM surface.
pub fn DomNativeSurface::host_ops(
  self : DomNativeSurface,
) -> @UiNativeReconciler.HostOps[Int32] {
  @UiNativeReconciler.HostOps::make(
    root_node=fn() { 0 },
    create_node=fn(kind) { self.create_node(kind) },
    insert_before=fn(parent, child, anchor) {
      self.insert_before(parent, child, anchor)
    },
    detach_node=fn(child) { self.detach_node(child) },
    destroy_node=fn(id) { self.destroy_node(id) },
    set_prop=fn(id, prop) { self.set_prop(id, prop) },
    set_listener=fn(id, cb) { self.set_listener(id, cb) },
    run_host_effect=fn(kind, target, arg) {
      self.run_host_effect(kind, target, arg)
    },
    set_window_title=fn(title) { self.doc.set_title(title) },
    schedule_flush=fn(flush_cb) {
      @JsRuntime.queue_microtask(
        @JsRuntime.from_fn0(fn() { if !self.closed { flush_cb() } }),
      )
    },
    schedule_frame=fn(frame_cb) { self.schedule_frame(frame_cb) },
    viewport_size=fn() { self.viewport_size() },
    apply_visuals=fn(id, vis, patch) { self.apply_visuals(id, vis, patch) },
    apply_layout=fn(id, layout) { self.apply_layout(id, layout) },
    set_tracked_states=fn(id, mask) { self.set_tracked_states(id, mask) },
    engine_layout=false,
  )
}

///|
/// Mount a requirement-free `@Ui.UiComp` into a browser DOM container.
pub fn[Props, Model, Msg] mount(
  doc : @Dom.Document,
  container : @Dom.Element,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  initial_url~ : String = "/",
  hydrated_state? : Json,
) -> (
  DomNativeSurface,
  @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
) {
  let surface = DomNativeSurface::new(doc, container)
  let mounted = @UiNativeReconciler.mount_root(
    surface.host_ops(),
    comp,
    props,
    initial_url~,
    hydrated_state?,
  )
  (surface, mounted)
}

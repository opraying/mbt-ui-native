///|
#derive(Eq)
priv enum UiNodeKind {
  Root
  Widget(@UiNative.NativeKind)
}

///|
priv struct LiveNode[Node] {
  id : Int32
  node : Node
  kind : @UiNative.NativeKind
  props : Map[String, NativeProp]
  mut parent : LiveNode[Node]?
  children : Array[LiveNode[Node]]
  mut has_events : Bool
  mut has_controlled_prop : Bool
  mut listening : Bool
  mut disposed : Bool
  mut last_edit_val : String?
  mut layout_id : @Taffy.NodeId?
  mut sub_layout_id : @Taffy.NodeId?
  mut style_dirty : Bool
  mut content_dirty : Bool
  mut last_frame : @Taffy.Rect?
  mut natural_frame : @Taffy.Rect?
  mut last_reported_layout : @Taffy.Rect?
  mut scroll_offset_x : Double
  mut scroll_offset_y : Double
  mut last_scroll_size : (Double, Double)?
  mut last_popover_size : (Double, Double)?
  mut pan_recognizer : @UiNative.PanRecognizer?
  mut class_name : String
  mut chrome_override : @FabricStyle.ChromeMode?
  mut theme_scope : String?
  mut data_state : String
  mut hovered : Bool
  mut pressed : Bool
  mut focused : Bool
  mut focus_visible : Bool
  mut tracked_states : UInt32
  mut resolved_layout : @Taffy.LayoutStyle?
  mut committed_visuals : @FabricStyle.NodeVisuals?
  mut last_node_inherited : @FabricStyle.InheritedContext?
  mut last_child_inherited : @FabricStyle.InheritedContext?
  mut last_pos_mask : UInt32
  mut last_scope : String?
  mut last_rich_resolved : String
}

///|
impl[Node] Eq for LiveNode[Node] with fn equal(self, other) {
  self.id == other.id
}

///|
fn is_controlled_prop_key(kind : @UiNative.NativeKind, key : String) -> Bool {
  match (kind, key) {
    (TextField | SearchField, "value") => true
    (Checkbox | Switch, "checked") => true
    (Segmented, "selected") => true
    (Slider, "num_value") => true
    _ => false
  }
}

///|
fn merge_dom_events(
  events : Array[(String, @Ui.PreventDefault, (@Ui.DomEventPayload) -> Unit)],
) -> Array[(String, (@Ui.DomEventPayload) -> Unit)] {
  if events.is_empty() {
    return []
  }
  let out : Array[(String, (@Ui.DomEventPayload) -> Unit)] = Array(
    capacity=events.length(),
  )
  for ev in events {
    let name = ev.0
    let handler = ev.2
    let mut merged = false
    for i = 0; i < out.length(); i = i + 1 {
      if out[i].0 == name {
        let prev = out[i].1
        out[i] = (
          name,
          fn(payload) {
            prev(payload)
            handler(payload)
          },
        )
        merged = true
        break
      }
    }
    if !merged {
      out.push((name, handler))
    }
  }
  out
}

///|
fn[Node] flatten_rendered(
  node : @Ui.RenderedNode,
  out : Array[
    @Reconciler.SpecNode[
      LiveNode[Node],
      UiNodeKind,
      NativeProp,
      @Ui.DomEventPayload,
    ],
  ],
) -> Unit {
  match node {
    REmpty => ()
    RText(s) => {
      if s.is_empty() {
        return
      }
      out.push(
        @Reconciler.SpecNode::make(Widget(@UiNative.NativeKind::Label), props=[
          ("text", Text(s)),
        ]),
      )
    }
    RDynText(compute) =>
      out.push(
        @Reconciler.SpecNode::make(Widget(@UiNative.NativeKind::Label), dyn_props=[
          ("text", fn() { Some(Text(compute())) }),
        ]),
      )
    RFragment(items) =>
      for child in items {
        flatten_rendered(child, out)
      }
    RElement(
      tag~,
      key~,
      ref_name~,
      attrs~,
      dyn_attrs~,
      props~,
      events~,
      children~,
    ) => {
      let kind = @UiNative.NativeKind::from_tag(tag).unwrap_or(
        @UiNative.NativeKind::VStack,
      )
      let decoded_props : Array[(String, NativeProp)] = Array(
        capacity=props.length() + 1,
      )
      let mut has_testid = false
      let mut has_data_state = false
      let mut keep_alive = false
      let mut has_pad_nums = false
      let mut pad_top = 0.0
      let mut pad_right = 0.0
      let mut pad_bottom = 0.0
      let mut pad_left = 0.0
      for pair in props {
        match pair {
          ("keep_alive", Bool(ka)) => keep_alive = ka
          ("pad_top", Num(v)) => {
            has_pad_nums = true
            pad_top = v
          }
          ("pad_right", Num(v)) => {
            has_pad_nums = true
            pad_right = v
          }
          ("pad_bottom", Num(v)) => {
            has_pad_nums = true
            pad_bottom = v
          }
          ("pad_left", Num(v)) => {
            has_pad_nums = true
            pad_left = v
          }
          _ =>
            match decode_native_prop(pair.0, pair.1) {
              Some(np) => {
                let k = np.key()
                if k == "testid" {
                  has_testid = true
                }
                if k == "custom:data_state" {
                  has_data_state = true
                }
                decoded_props.push((k, np))
              }
              None =>
                match kind {
                  Custom(_) =>
                    decoded_props.push(
                      ("custom:" + pair.0, CustomProp(pair.0, pair.1)),
                    )
                  _ => ()
                }
            }
        }
      }
      if has_pad_nums {
        decoded_props.push(
          (
            "padding",
            Padding({
              top: pad_top,
              right: pad_right,
              bottom: pad_bottom,
              left: pad_left,
            }),
          ),
        )
      }
      if !has_testid || !has_data_state {
        for pair in attrs {
          if !has_testid && pair.0 == "data-testid" && !pair.1.is_empty() {
            has_testid = true
            decoded_props.push(("testid", TestId(pair.1)))
          } else if !has_data_state &&
            pair.0 == "data-state" &&
            !pair.1.is_empty() {
            has_data_state = true
            decoded_props.push(
              ("custom:data_state", CustomProp("data_state", Str(pair.1))),
            )
          }
        }
      }
      let decoded_dyn_props : Array[(String, () -> NativeProp?)] = Array(
        capacity=dyn_attrs.length(),
      )
      for pair in dyn_attrs {
        let attr_key = pair.0
        let compute = pair.1
        match dyn_prop_key(attr_key) {
          Some(canon_k) => {
            let thunk = fn() { decode_native_dyn_prop(attr_key, compute()) }
            let mut replaced = false
            for i, existing in decoded_dyn_props {
              if existing.0 == canon_k {
                decoded_dyn_props[i] = (canon_k, thunk)
                replaced = true
                break
              }
            }
            if !replaced {
              decoded_dyn_props.push((canon_k, thunk))
            }
          }
          None => ()
        }
      }
      let flat_children : Array[
        @Reconciler.SpecNode[
          LiveNode[Node],
          UiNodeKind,
          NativeProp,
          @Ui.DomEventPayload,
        ],
      ] = []
      if kind.is_container() {
        for child in children {
          flatten_rendered(child, flat_children)
        }
      }
      let clean_ref = match ref_name {
        Some(s) if !s.is_empty() => Some(s)
        _ => None
      }
      out.push(
        @Reconciler.SpecNode::make(
          Widget(kind),
          key?,
          ref_name?=clean_ref,
          props=decoded_props,
          dyn_props=decoded_dyn_props,
          events=merge_dom_events(events),
          children=flat_children,
          keep_alive~,
        ),
      )
    }
  }
}

///|
fn[Node] flatten_root_spec(
  node : @Ui.RenderedNode,
) -> @Reconciler.SpecNode[
  LiveNode[Node],
  UiNodeKind,
  NativeProp,
  @Ui.DomEventPayload,
] {
  let children : Array[
    @Reconciler.SpecNode[
      LiveNode[Node],
      UiNodeKind,
      NativeProp,
      @Ui.DomEventPayload,
    ],
  ] = []
  flatten_rendered(node, children)
  @Reconciler.SpecNode::make(Root, children~)
}

///|
fn build_pan_config(props : Map[String, NativeProp]) -> @UiNative.PanConfig {
  let threshold = match props.get("pan_threshold") {
    Some(PanThreshold(v)) => v
    _ => 10.0
  }
  let axis = match props.get("pan_axis") {
    Some(PanAxis(a)) => a
    _ => @UiNative.PanAxis::Any
  }
  let capture = match props.get("pan_capture") {
    Some(PanCapture(b)) => b
    _ => false
  }
  let cancelable = match props.get("pan_cancelable") {
    Some(PanCancelable(b)) => b
    _ => true
  }
  @UiNative.PanConfig::make(threshold~, axis~, capture~, cancelable~)
}

///|
fn[Node] sync_pan_recognizer(live : LiveNode[Node]) -> Unit {
  let enabled = match live.props.get("pan_enabled") {
    Some(PanEnabled(true)) => true
    _ => false
  }
  if !enabled {
    live.pan_recognizer = None
    return
  }
  let cfg = build_pan_config(live.props)
  match live.pan_recognizer {
    Some(r) if r.config() == cfg => ()
    _ => live.pan_recognizer = Some(@UiNative.PanRecognizer::new(config=cfg))
  }
}

///|
fn[Node] ensure_node_listener(
  host : HostOps[Node],
  live_tree_ref : Ref[
    @Reconciler.LiveTree[
      LiveNode[Node],
      UiNodeKind,
      NativeProp,
      @Ui.DomEventPayload,
    ]?,
  ],
  in_send : Ref[Bool],
  active_pan_owner : Ref[LiveNode[Node]?],
  active_pressed : Ref[LiveNode[Node]?],
  active_focused : Ref[LiveNode[Node]?],
  has_focus_within_tracked : () -> Bool,
  live : LiveNode[Node],
  flush_if_dirty : () -> Unit,
  on_state_change : (LiveNode[Node]) -> Unit,
  on_scroll_sticky : (LiveNode[Node]) -> Unit,
  ev_input_start_us : Ref[Int64?],
  now_us : () -> Int64,
) -> Unit {
  let has_pan = live.pan_recognizer is Some(_)
  let has_custom_on_event = match live.kind {
    Custom(name) =>
      match host.custom_views.get(name) {
        Some(spec) => spec.on_event is Some(_)
        None => false
      }
    _ => false
  }
  let need_listener = live.has_events ||
    has_pan ||
    has_custom_on_event ||
    live.tracked_states != 0U ||
    (live.kind.is_controlled() && live.has_controlled_prop) ||
    live.kind == Scroll
  if live.listening == need_listener {
    return
  }
  live.listening = need_listener
  if !need_listener {
    (host.set_listener)(live.node, None)
    return
  }
  (host.set_listener)(
    live.node,
    Some(fn(ev : NativeEvent) {
      if live.disposed {
        return
      }
      guard live_tree_ref.val is Some(lt) else { return }
      let prev_in_send = in_send.val
      in_send.val = true
      if !prev_in_send {
        ev_input_start_us.val = Some(now_us())
      }
      fn finish_dispatch() -> Unit {
        in_send.val = prev_in_send
        if !prev_in_send {
          flush_if_dirty()
          ev_input_start_us.val = None
        }
      }
      fn dispatch_on(
        target : LiveNode[Node],
        names : ArrayView[String],
        payload : @Ui.DomEventPayload,
      ) -> Unit {
        for name in names {
          ignore(lt.dispatch_event(target, name, payload))
        }
      }
      fn dispatch_any(
        names : ArrayView[String],
        payload : @Ui.DomEventPayload,
      ) -> Unit {
        dispatch_on(live, names, payload)
      }
      fn cancel_active_pan() -> Unit {
        match active_pan_owner.val {
          Some(owner) if !owner.disposed =>
            match owner.pan_recognizer {
              Some(rec) if rec.config().cancelable => {
                active_pan_owner.val = None
                match rec.cancel() {
                  Some((_, g)) =>
                    dispatch_on(
                      owner,
                      ["pan_cancel"],
                      @Ui.DomEventPayload::make(value=g.encode()),
                    )
                  None => ()
                }
              }
              _ => ()
            }
          _ => active_pan_owner.val = None
        }
      }
      fn cancel_active_press() -> Unit {
        match active_pressed.val {
          Some(pressed_node) if !pressed_node.disposed => {
            active_pressed.val = None
            let was_pressed = pressed_node.pressed
            pressed_node.pressed = false
            if was_pressed &&
              (pressed_node.tracked_states & @Tailwind.TW_STATE_PRESSED) != 0U {
              on_state_change(pressed_node)
            }
            dispatch_on(
              pressed_node,
              ["press_out"],
              @Ui.DomEventPayload::make(),
            )
          }
          _ => active_pressed.val = None
        }
      }
      fn emit_pan_phase(
        phase : @UiNative.PanPhase,
        g : @UiNative.PanGesture,
      ) -> Unit {
        match phase {
          Start => {
            cancel_active_press()
            match active_pan_owner.val {
              Some(prev) if prev.id != live.id => cancel_active_pan()
              _ => ()
            }
            active_pan_owner.val = Some(live)
            dispatch_any(
              ["pan_start"],
              @Ui.DomEventPayload::make(value=g.encode()),
            )
          }
          Move =>
            dispatch_any(
              ["pan_move"],
              @Ui.DomEventPayload::make(value=g.encode()),
            )
          End => {
            match active_pan_owner.val {
              Some(cur) if cur.id == live.id => active_pan_owner.val = None
              _ => ()
            }
            dispatch_any(
              ["pan_end"],
              @Ui.DomEventPayload::make(value=g.encode()),
            )
          }
          Cancel => {
            match active_pan_owner.val {
              Some(cur) if cur.id == live.id => active_pan_owner.val = None
              _ => ()
            }
            dispatch_any(
              ["pan_cancel"],
              @Ui.DomEventPayload::make(value=g.encode()),
            )
          }
        }
      }
      match live.kind {
        Custom(name) =>
          match host.custom_views.get(name) {
            Some(spec) =>
              match spec.on_event {
                Some(f) => f(live.node, ev)
                None => ()
              }
            None => ()
          }
        _ => ()
      }
      match ev {
        Press => {
          let was_pressed = live.pressed
          live.pressed = false
          match active_pressed.val {
            Some(cur) if cur.id == live.id => active_pressed.val = None
            _ => ()
          }
          if was_pressed &&
            (live.tracked_states & @Tailwind.TW_STATE_PRESSED) != 0U {
            on_state_change(live)
          }
          dispatch_any(["click", "press"], @Ui.DomEventPayload::make())
          finish_dispatch()
        }
        PressIn => {
          let changed = !live.pressed
          live.pressed = true
          active_pressed.val = Some(live)
          if changed && (live.tracked_states & @Tailwind.TW_STATE_PRESSED) != 0U {
            on_state_change(live)
          }
          dispatch_any(["press_in"], @Ui.DomEventPayload::make())
          finish_dispatch()
        }
        PressOut => {
          let changed = live.pressed
          live.pressed = false
          match active_pressed.val {
            Some(cur) if cur.id == live.id => active_pressed.val = None
            _ => ()
          }
          if changed && (live.tracked_states & @Tailwind.TW_STATE_PRESSED) != 0U {
            on_state_change(live)
          }
          dispatch_any(["press_out"], @Ui.DomEventPayload::make())
          finish_dispatch()
        }
        Hover(entered) => {
          let changed = live.hovered != entered
          live.hovered = entered
          if changed && (live.tracked_states & @Tailwind.TW_STATE_HOVERED) != 0U {
            on_state_change(live)
          }
          dispatch_any(["hover"], @Ui.DomEventPayload::make(checked=entered))
          finish_dispatch()
        }
        Focus(is_focused) => {
          let focus_mask = @Tailwind.TW_STATE_FOCUSED |
            @Tailwind.TW_STATE_FOCUS_VISIBLE |
            @Tailwind.TW_STATE_FOCUS_WITHIN
          let mut changed = false
          let mut prev_to_restyle : LiveNode[Node]? = None
          if is_focused {
            match active_focused.val {
              Some(prev) if prev.id != live.id =>
                if prev.focused || prev.focus_visible {
                  prev.focused = false
                  prev.focus_visible = false
                  changed = true
                  if (prev.tracked_states & focus_mask) != 0U {
                    prev_to_restyle = Some(prev)
                  }
                }
              _ => ()
            }
            if !live.focused || !live.focus_visible {
              live.focused = true
              live.focus_visible = true
              changed = true
            }
            active_focused.val = Some(live)
          } else {
            if live.focused || live.focus_visible {
              live.focused = false
              live.focus_visible = false
              changed = true
            }
            match active_focused.val {
              Some(cur) if cur.id == live.id => active_focused.val = None
              _ => ()
            }
          }
          match prev_to_restyle {
            Some(prev) => on_state_change(prev)
            None => ()
          }
          if changed &&
            (
              (live.tracked_states & focus_mask) != 0U ||
              has_focus_within_tracked()
            ) {
            on_state_change(live)
          }
          dispatch_any(
            if is_focused {
              ["focus"]
            } else {
              ["blur"]
            },
            @Ui.DomEventPayload::make(checked=is_focused),
          )
          finish_dispatch()
        }
        Refresh => {
          dispatch_any(["refresh"], @Ui.DomEventPayload::make())
          finish_dispatch()
        }
        PointerDown(x, y, t) => {
          match live.pan_recognizer {
            Some(rec) =>
              match rec.on_down(x, y, t) {
                Some((phase, g)) => emit_pan_phase(phase, g)
                None => ()
              }
            None => ()
          }
          finish_dispatch()
        }
        PointerMove(x, y, t) => {
          match live.pan_recognizer {
            Some(rec) =>
              match rec.on_move(x, y, t) {
                Some((phase, g)) => emit_pan_phase(phase, g)
                None => ()
              }
            None => ()
          }
          finish_dispatch()
        }
        PointerUp(x, y, t) => {
          match live.pan_recognizer {
            Some(rec) =>
              match rec.on_up(x, y, t) {
                Some((phase, g)) => emit_pan_phase(phase, g)
                None => ()
              }
            None => ()
          }
          finish_dispatch()
        }
        PointerCancel => {
          let was_pressed = live.pressed
          live.pressed = false
          let mut was_active_pressed = false
          match active_pressed.val {
            Some(cur) if cur.id == live.id => {
              active_pressed.val = None
              was_active_pressed = true
            }
            _ => ()
          }
          if was_pressed &&
            (live.tracked_states & @Tailwind.TW_STATE_PRESSED) != 0U {
            on_state_change(live)
          }
          if was_pressed || was_active_pressed {
            dispatch_any(["press_out"], @Ui.DomEventPayload::make())
          }
          match live.pan_recognizer {
            Some(rec) =>
              match rec.cancel() {
                Some((phase, g)) => emit_pan_phase(phase, g)
                None => ()
              }
            None => ()
          }
          finish_dispatch()
        }
        Pan(phase, g) => {
          emit_pan_phase(phase, g)
          finish_dispatch()
        }
        Dismiss => {
          dispatch_any(["dismiss"], @Ui.DomEventPayload::make())
          finish_dispatch()
        }
        KeyDown(k) => {
          let payload = @Ui.DomEventPayload::make(key=k)
          dispatch_any(["keydown"], payload)
          if k == "Enter" &&
            !payload.is_default_prevented() &&
            (live.kind == TextField || live.kind == SearchField) {
            let cur_val = match live.last_edit_val {
              Some(s) => s
              None =>
                match live.props.get("value") {
                  Some(Value(s)) => s
                  _ => ""
                }
            }
            dispatch_any(["submit"], @Ui.DomEventPayload::make(value=cur_val))
          }
          finish_dispatch()
        }
        Edit(s) =>
          if live.kind == TextField || live.kind == SearchField {
            live.last_edit_val = Some(s)
            lt.notify_controlled_change(live, "value", Value(s), fn() {
              dispatch_any(
                ["input", "edit"],
                @Ui.DomEventPayload::make(value=s),
              )
              finish_dispatch()
            })
          } else {
            dispatch_any(["input", "edit"], @Ui.DomEventPayload::make(value=s))
            finish_dispatch()
          }
        ChangeBool(b) =>
          if live.kind == Checkbox || live.kind == Switch {
            lt.notify_controlled_change(live, "checked", Checked(b), fn() {
              dispatch_any(["change"], @Ui.DomEventPayload::make(checked=b))
              finish_dispatch()
            })
          } else {
            dispatch_any(["change"], @Ui.DomEventPayload::make(checked=b))
            finish_dispatch()
          }
        ChangeStr(s) =>
          if live.kind == Segmented {
            lt.notify_controlled_change(live, "selected", Selected(s), fn() {
              dispatch_any(
                ["change", "select"],
                @Ui.DomEventPayload::make(value=s),
              )
              finish_dispatch()
            })
          } else {
            dispatch_any(
              ["change", "select"],
              @Ui.DomEventPayload::make(value=s),
            )
            finish_dispatch()
          }
        ChangeNum(v) =>
          if live.kind == Slider {
            lt.notify_controlled_change(live, "num_value", NumValue(v), fn() {
              dispatch_any(
                ["change"],
                @Ui.DomEventPayload::make(value=v.to_string()),
              )
              finish_dispatch()
            })
          } else {
            dispatch_any(
              ["change"],
              @Ui.DomEventPayload::make(value=v.to_string()),
            )
            finish_dispatch()
          }
        Scroll(x, y) => {
          live.scroll_offset_x = x
          live.scroll_offset_y = y
          on_scroll_sticky(live)
          cancel_active_press()
          cancel_active_pan()
          if y <= -40.0 {
            for child in live.children {
              if child.kind == RefreshControl {
                let already = match child.props.get("checked") {
                  Some(Checked(true)) => true
                  _ => false
                }
                if !already {
                  dispatch_on(child, ["refresh"], @Ui.DomEventPayload::make())
                }
              }
            }
          }
          dispatch_any(["scroll"], @Ui.DomEventPayload::make(value="\{x},\{y}"))
          finish_dispatch()
        }
      }
      in_send.val = prev_in_send
      if !prev_in_send {
        ev_input_start_us.val = None
      }
    }),
  )
}

///|
/// Handle to a mounted Effect UI Native application reconciled against `HostOps[Node]`.
pub struct MountedNativeRoot[Node, Model, Msg] {
  priv tree : Ref[@Ui.MountedTree[Model, Msg]]
  priv live_tree : Ref[
    @Reconciler.LiveTree[
      LiveNode[Node],
      UiNodeKind,
      NativeProp,
      @Ui.DomEventPayload,
    ]?,
  ]
  priv root_live : LiveNode[Node]
  priv send_fn : (Msg) -> Unit
  priv flush_fn : () -> Unit
  priv relayout_fn : () -> Unit
  priv measure_content_size_fn : (Double, Double?) -> (Double, Double)
  priv advance_frame_fn : (Double) -> Bool
  priv configure_layout_anim_fn : (@UiNative.LayoutAnimationConfig) -> Unit
  priv configure_tx_anim_fn : (@UiNative.AnimTransition) -> Unit
  priv has_active_anims_fn : () -> Bool
  priv set_design_system_fn : (@TailwindTokens.DesignSystemSpec) -> Unit
  priv set_scoped_design_system_fn : (
    String,
    @TailwindTokens.DesignSystemSpec,
    Bool?,
  ) -> Unit
  priv set_dark_mode_fn : (Bool) -> Unit
  priv set_window_active_fn : (Bool) -> Unit
  priv set_reduce_motion_fn : (Bool) -> Unit
  priv set_rtl_fn : (Bool) -> Unit
  priv set_safe_area_fn : (@UiNative.Insets) -> Unit
  priv layout_pass_count_fn : () -> Int32
  priv frame_profiler : @Fabric.FrameProfiler
  priv reload_fn : (Json) -> Unit
  priv dispose_fn : () -> Unit
}

///|
/// Read the current root `Model`.
pub fn[Node, Model, Msg] MountedNativeRoot::model(
  self : MountedNativeRoot[Node, Model, Msg],
) -> Model {
  self.tree.val.model()
}

///|
/// Dispatch a typed `Msg` into the mounted application (flushing immediately or via `schedule_flush`).
pub fn[Node, Model, Msg] MountedNativeRoot::send(
  self : MountedNativeRoot[Node, Model, Msg],
  msg : Msg,
) -> Unit {
  (self.send_fn)(msg)
}

///|
/// Reconcile any pending rendered tree changes into the native host immediately.
pub fn[Node, Model, Msg] MountedNativeRoot::flush(
  self : MountedNativeRoot[Node, Model, Msg],
) -> Unit {
  (self.flush_fn)()
}

///|
/// Re-run the persistent `@Taffy.LayoutTree` pass at the current `host.viewport_size()`
/// and diff `set_frame` updates without re-rendering any VNodes.
pub fn[Node, Model, Msg] MountedNativeRoot::relayout(
  self : MountedNativeRoot[Node, Model, Msg],
) -> Unit {
  (self.relayout_fn)()
}

///|
/// Measure the intrinsic `(width, height)` of the mounted tree at `max_width`
/// (and optional `max_height`) using `@Taffy.LayoutTree`, without mutating any
/// native view frames. Useful for content-driven floating panels and popovers
/// that resize their window to fit their content.
pub fn[Node, Model, Msg] MountedNativeRoot::measure_content_size(
  self : MountedNativeRoot[Node, Model, Msg],
  max_width~ : Double,
  max_height? : Double,
) -> (Double, Double) {
  (self.measure_content_size_fn)(max_width, max_height)
}

///|
/// Advance active `AnimValue` and `LayoutAnimation` frame interpolations deterministically by `dt_ms` milliseconds.
/// Returns `true` while any animation remains in flight.
pub fn[Node, Model, Msg] MountedNativeRoot::advance_frame_ms(
  self : MountedNativeRoot[Node, Model, Msg],
  dt_ms : Double,
) -> Bool {
  (self.advance_frame_fn)(dt_ms)
}

///|
/// Arm a `LayoutAnimation` config so the next layout pass smoothly interpolates moved/resized frames.
pub fn[Node, Model, Msg] MountedNativeRoot::configure_next_layout_animation(
  self : MountedNativeRoot[Node, Model, Msg],
  config : @UiNative.LayoutAnimationConfig,
) -> Unit {
  (self.configure_layout_anim_fn)(config)
}

///|
/// Arm a transaction-level `AnimTransition` so the next commit pass animates
/// both layout frames and visual updates (unless overridden by a node's own transition).
pub fn[Node, Model, Msg] MountedNativeRoot::configure_next_animation(
  self : MountedNativeRoot[Node, Model, Msg],
  transition : @UiNative.AnimTransition,
) -> Unit {
  (self.configure_tx_anim_fn)(transition)
}

///|
/// Return `true` if any `AnimValue`, `LayoutAnimation`, or Tailwind CSS transition is currently active.
pub fn[Node, Model, Msg] MountedNativeRoot::has_active_animations(
  self : MountedNativeRoot[Node, Model, Msg],
) -> Bool {
  (self.has_active_anims_fn)()
}

///|
/// Switch the active Fabric `DesignSystemSpec` (`default`, `shadcn`, `8bit`, or custom) and restyle immediately.
pub fn[Node, Model, Msg] MountedNativeRoot::set_design_system(
  self : MountedNativeRoot[Node, Model, Msg],
  design : @TailwindTokens.DesignSystemSpec,
) -> Unit {
  (self.set_design_system_fn)(design)
}

///|
/// Register or update a scoped Fabric `DesignSystemSpec` (and optional forced dark mode) for `@UiNative.theme_scope(scope, ...)` subtrees and restyle immediately.
pub fn[Node, Model, Msg] MountedNativeRoot::set_scoped_design_system(
  self : MountedNativeRoot[Node, Model, Msg],
  scope : String,
  design : @TailwindTokens.DesignSystemSpec,
  dark? : Bool,
) -> Unit {
  (self.set_scoped_design_system_fn)(scope, design, dark)
}

///|
/// Toggle dark mode for Fabric Tailwind `dark:*` utilities and restyle immediately.
pub fn[Node, Model, Msg] MountedNativeRoot::set_dark_mode(
  self : MountedNativeRoot[Node, Model, Msg],
  dark : Bool,
) -> Unit {
  (self.set_dark_mode_fn)(dark)
}

///|
/// Update host window key/active status for `window-inactive:*` utilities and inactive dimming.
pub fn[Node, Model, Msg] MountedNativeRoot::set_window_active(
  self : MountedNativeRoot[Node, Model, Msg],
  active : Bool,
) -> Unit {
  (self.set_window_active_fn)(active)
}

///|
/// Toggle reduced motion preference (suppresses Fabric transition interpolation when `true`).
pub fn[Node, Model, Msg] MountedNativeRoot::set_reduce_motion(
  self : MountedNativeRoot[Node, Model, Msg],
  reduce : Bool,
) -> Unit {
  (self.set_reduce_motion_fn)(reduce)
}

///|
/// Toggle RTL layout direction for logical Fabric Tailwind utilities (`ps-*`, `pe-*`, `ms-*`, `me-*`).
pub fn[Node, Model, Msg] MountedNativeRoot::set_rtl(
  self : MountedNativeRoot[Node, Model, Msg],
  rtl : Bool,
) -> Unit {
  (self.set_rtl_fn)(rtl)
}

///|
/// Update safe-area insets for Fabric Tailwind `*-safe` utilities (`p-safe`, `pt-safe`, `pb-safe`, etc.) and restyle immediately.
pub fn[Node, Model, Msg] MountedNativeRoot::set_safe_area(
  self : MountedNativeRoot[Node, Model, Msg],
  insets : @UiNative.Insets,
) -> Unit {
  (self.set_safe_area_fn)(insets)
}

///|
/// Distinct non-empty utility class lists of the currently mounted nodes, in
/// first-seen document order (the native counterpart of collecting every DOM
/// `class` attribute, e.g. to feed a `TailwindSheet`).
pub fn[Node, Model, Msg] MountedNativeRoot::class_lists(
  self : MountedNativeRoot[Node, Model, Msg],
) -> Array[String] {
  let seen : Map[String, Unit] = Map([])
  let out : Array[String] = []
  let stack : Array[LiveNode[Node]] = [self.root_live]
  while stack.pop() is Some(live) {
    if !live.class_name.is_empty() && !seen.contains(live.class_name) {
      seen[live.class_name] = ()
      out.push(live.class_name)
    }
    for i = live.children.length() - 1; i >= 0; i = i - 1 {
      stack.push(live.children[i])
    }
  }
  out
}

///|
/// Return the number of full Taffy layout passes executed since mount (`0` when `engine_layout == false`).
pub fn[Node, Model, Msg] MountedNativeRoot::layout_pass_count(
  self : MountedNativeRoot[Node, Model, Msg],
) -> Int32 {
  (self.layout_pass_count_fn)()
}

///|
/// Access the rolling-window `@Fabric.FrameProfiler` recording per-frame stage timings and `layout_skipped` telemetry.
pub fn[Node, Model, Msg] MountedNativeRoot::frame_profiler(
  self : MountedNativeRoot[Node, Model, Msg],
) -> @Fabric.FrameProfiler {
  self.frame_profiler
}

///|
fn[Node : Eq] find_live_frame(
  nodes : Array[LiveNode[Node]],
  target : Node,
) -> @Taffy.Rect? {
  for live in nodes {
    if live.node == target {
      return live.last_frame
    }
    match find_live_frame(live.children, target) {
      Some(f) => return Some(f)
      None => ()
    }
  }
  None
}

///|
/// Look up the last rounded layout frame computed for `node` (when `engine_layout == true`).
pub fn[Node : Eq, Model, Msg] MountedNativeRoot::frame_of(
  self : MountedNativeRoot[Node, Model, Msg],
  node : Node,
) -> @Taffy.Rect? {
  find_live_frame(self.root_live.children, node)
}

///|
/// Drain pending async commands and queries, flushing reconciled patches after settling.
pub async fn[Node, Model, Msg] MountedNativeRoot::settle(
  self : MountedNativeRoot[Node, Model, Msg],
  budget~ : Int32 = 256,
) -> Unit {
  self.tree.val.settle(budget~)
  (self.flush_fn)()
  self.tree.val.settle(budget~)
  (self.flush_fn)()
}

///|
/// Export serializable component & query state as JSON for state-preserving hot reload.
pub fn[Node, Model, Msg] MountedNativeRoot::export_state_json(
  self : MountedNativeRoot[Node, Model, Msg],
) -> Json {
  self.tree.val.export_state_json()
}

///|
/// Hot-reload the mounted component tree in-place from a previously exported state JSON snapshot.
pub fn[Node, Model, Msg] MountedNativeRoot::reload_state_json(
  self : MountedNativeRoot[Node, Model, Msg],
  state : Json,
) -> Unit {
  (self.reload_fn)(state)
}

///|
/// Look up the live host widget currently bound to `elem_ref`.
pub fn[Node, Model, Msg, N] MountedNativeRoot::node_by_ref(
  self : MountedNativeRoot[Node, Model, Msg],
  elem_ref : @Ui.ElemRef[N],
) -> Node? {
  match self.live_tree.val {
    Some(lt) => lt.node_by_ref(elem_ref.name()).map(fn(live) { live.node })
    None => None
  }
}

///|
/// Access the underlying `@Ui.RuntimeContext` (including its reactive `Graph`).
pub fn[Node, Model, Msg] MountedNativeRoot::runtime(
  self : MountedNativeRoot[Node, Model, Msg],
) -> @Ui.RuntimeContext {
  self.tree.val.runtime()
}

///|
/// Unmount the application, detach & destroy all live native widgets, and dispose subscriptions.
pub fn[Node, Model, Msg] MountedNativeRoot::dispose(
  self : MountedNativeRoot[Node, Model, Msg],
) -> Unit {
  (self.dispose_fn)()
}

///|
/// Mount a requirement-free `@Ui.UiComp` onto a native host via `HostOps[Node]`.
pub fn[Node, Props, Model, Msg] mount_root(
  host : HostOps[Node],
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  initial_url~ : String = "/",
  hydrated_state? : Json,
  graph? : @Reactive.Graph,
  auto_flush? : Bool,
  device? : @UiNative.DeviceHub,
  design? : @TailwindTokens.DesignSystemSpec,
  profiler? : @Fabric.FrameProfiler,
  clock_us? : () -> Int64,
) -> MountedNativeRoot[Node, Model, Msg] {
  let layout_driver : LayoutDriver[Node]? = if host.engine_layout {
    Some(make_taffy_layout_driver(host))
  } else {
    None
  }
  mount_root_with_driver(
    host,
    comp,
    props,
    layout_driver,
    initial_url~,
    hydrated_state?,
    graph?,
    auto_flush?,
    device?,
    design?,
    profiler?,
    clock_us?,
  )
}

///|
/// Mount a requirement-free `@Ui.UiComp` onto a host that owns layout natively
/// (for example browser DOM / CSS via `UiNativeDom`). Unlike `mount_root`, this
/// entrypoint never instantiates the embedded `@Taffy` layout solver, letting
/// dead-code elimination exclude the solver from host-layout bundles.
pub fn[Node, Props, Model, Msg] mount_root_host_layout(
  host : HostOps[Node],
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  initial_url~ : String = "/",
  hydrated_state? : Json,
  graph? : @Reactive.Graph,
  auto_flush? : Bool,
  device? : @UiNative.DeviceHub,
  design? : @TailwindTokens.DesignSystemSpec,
  profiler? : @Fabric.FrameProfiler,
  clock_us? : () -> Int64,
) -> MountedNativeRoot[Node, Model, Msg] {
  mount_root_with_driver(
    host,
    comp,
    props,
    None,
    initial_url~,
    hydrated_state?,
    graph?,
    auto_flush?,
    device?,
    design?,
    profiler?,
    clock_us?,
  )
}

///|
fn[Node, Props, Model, Msg] mount_root_with_driver(
  host : HostOps[Node],
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  layout_driver : LayoutDriver[Node]?,
  initial_url~ : String = "/",
  hydrated_state? : Json,
  graph? : @Reactive.Graph,
  auto_flush? : Bool,
  device? : @UiNative.DeviceHub,
  design? : @TailwindTokens.DesignSystemSpec,
  profiler? : @Fabric.FrameProfiler,
  clock_us? : () -> Int64,
) -> MountedNativeRoot[Node, Model, Msg] {
  let dyn_graph = graph.unwrap_or(@Reactive.Graph::default_graph())
  let effective_auto_flush = auto_flush.unwrap_or(true)
  let frame_profiler = profiler.unwrap_or(@Fabric.FrameProfiler::new())
  let now_us : () -> Int64 = clock_us.unwrap_or(fn() {
    @env.now().reinterpret_as_int64() * 1000L
  })
  let initial_design = match (design, device) {
    (Some(d), _) => Some(d)
    (None, Some(hub)) => Some(hub.design_system())
    (None, None) => None
  }
  let initial_dark = match device {
    Some(hub) => hub.state().color_scheme == Dark
    None => false
  }
  let initial_window_active = match device {
    Some(hub) => hub.window_active()
    None => true
  }
  let initial_reduce_motion = match device {
    Some(hub) => hub.state().accessibility.reduce_motion
    None => false
  }
  let initial_rtl = match device {
    Some(hub) => hub.is_rtl()
    None => false
  }
  let initial_safe_area = match device {
    Some(hub) => clamp_safe_area_insets(hub.state().safe_area)
    None => (0.0, 0.0, 0.0, 0.0)
  }
  let style_state = StyleState::new(
    design?=initial_design,
    dark=initial_dark,
    window_active=initial_window_active,
    reduce_motion=initial_reduce_motion,
    rtl=initial_rtl,
    safe_area=initial_safe_area,
  )
  let nodes_by_id : Map[Int32, LiveNode[Node]] = Map([])
  let next_live_id : Ref[Int32] = Ref(1)
  let root_live : LiveNode[Node] = {
    id: 0,
    node: (host.root_node)(),
    kind: @UiNative.NativeKind::VStack,
    props: Map([]),
    parent: None,
    children: [],
    has_events: false,
    has_controlled_prop: false,
    listening: false,
    disposed: false,
    last_edit_val: None,
    layout_id: None,
    sub_layout_id: None,
    style_dirty: false,
    content_dirty: false,
    last_frame: None,
    natural_frame: None,
    last_reported_layout: None,
    scroll_offset_x: 0.0,
    scroll_offset_y: 0.0,
    last_scroll_size: None,
    last_popover_size: None,
    pan_recognizer: None,
    class_name: "",
    chrome_override: None,
    theme_scope: None,
    data_state: "",
    hovered: false,
    pressed: false,
    focused: false,
    focus_visible: false,
    tracked_states: 0U,
    resolved_layout: None,
    committed_visuals: None,
    last_node_inherited: None,
    last_child_inherited: None,
    last_pos_mask: 0U,
    last_scope: None,
    last_rich_resolved: "",
  }
  let mark_needs_layout : (() -> Unit)? = match layout_driver {
    Some(d) => Some(d.mark_needs_layout)
    None => None
  }
  let dirty : Ref[Bool] = Ref(false)
  let in_send : Ref[Bool] = Ref(false)
  let flushing : Ref[Bool] = Ref(false)
  let needs_reflush : Ref[Bool] = Ref(false)
  let scheduled : Ref[Bool] = Ref(false)
  let frame_scheduled : Ref[Bool] = Ref(false)
  let prev_frame_ts : Ref[Double?] = Ref(None)
  let disposed : Ref[Bool] = Ref(false)
  let active_pan_owner : Ref[LiveNode[Node]?] = Ref(None)
  let active_pressed : Ref[LiveNode[Node]?] = Ref(None)
  let active_focused : Ref[LiveNode[Node]?] = Ref(None)
  let pending_tx_anim : Ref[@UiNative.AnimTransition?] = Ref(None)
  let host_flip : HostFlipState? = if layout_driver is None &&
    host.motion is Some(_) {
    Some(HostFlipState::new())
  } else {
    None
  }
  let tree_ref : Ref[@Ui.MountedTree[Model, Msg]?] = Ref(None)
  let live_tree_ref : Ref[
    @Reconciler.LiveTree[
      LiveNode[Node],
      UiNodeKind,
      NativeProp,
      @Ui.DomEventPayload,
    ]?,
  ] = Ref(None)
  let flush_ref : Ref[() -> Unit] = Ref(fn() { () })
  let schedule_anim_tick_ref : Ref[() -> Unit] = Ref(fn() { () })
  let ev_input_start_us : Ref[Int64?] = Ref(None)
  let flush_start_us : Ref[Int64?] = Ref(None)
  let batch_start_us : Ref[Int64] = Ref(0L)
  let batch_nodes_created : Ref[Int32] = Ref(0)
  let batch_nodes_patched : Ref[Int32] = Ref(0)
  let in_advance_frame : Ref[Bool] = Ref(false)
  let adv_reconcile_us : Ref[Int64] = Ref(0L)
  let adv_style_us : Ref[Int64] = Ref(0L)
  let adv_layout_us : Ref[Int64] = Ref(0L)
  let adv_layout_ran : Ref[Bool] = Ref(false)
  let adv_patched : Ref[Int32] = Ref(0)
  let adv_created : Ref[Int32] = Ref(0)
  fn current_layout_passes() -> Int32 {
    match layout_driver {
      Some(d) => (d.layout_pass_count)()
      None => 0
    }
  }
  fn elapsed_us(start : Int64, end : Int64) -> Int64 {
    if end > start {
      end - start
    } else {
      0L
    }
  }
  fn take_input_us() -> Int64 {
    match ev_input_start_us.val {
      Some(t0) => {
        ev_input_start_us.val = None
        elapsed_us(t0, now_us())
      }
      None => 0L
    }
  }
  fn has_active_anims() -> Bool {
    if @UiNative.has_active_animations() || style_state.transitions.has_active() {
      return true
    }
    match layout_driver {
      Some(d) => (d.has_active_anims)()
      None => false
    }
  }
  fn do_advance_frame(dt_ms : Double) -> Bool {
    if disposed.val {
      return false
    }
    in_advance_frame.val = true
    adv_reconcile_us.val = 0L
    adv_style_us.val = 0L
    adv_layout_us.val = 0L
    adv_layout_ran.val = false
    adv_patched.val = 0
    adv_created.val = 0
    let t0 = now_us()
    let mut still_running = @UiNative.advance_animations_ms(dt_ms)
    style_state.patches_applied = 0
    let t_sty0 = now_us()
    if step_style_transitions(host, style_state, nodes_by_id, dt_ms) {
      still_running = true
    }
    let t_sty1 = now_us()
    adv_style_us.val += elapsed_us(t_sty0, t_sty1)
    adv_patched.val += style_state.patches_applied
    style_state.patches_applied = 0
    let prev_passes = current_layout_passes()
    match layout_driver {
      Some(d) => if (d.step_frame_anims)(dt_ms) { still_running = true }
      None => ()
    }
    let layout_ran = current_layout_passes() != prev_passes
    let t_lay1 = if layout_ran {
      adv_layout_ran.val = true
      let t = now_us()
      adv_layout_us.val += elapsed_us(t_sty1, t)
      t
    } else {
      t_sty1
    }
    (host.commit)()
    let t_com1 = now_us()
    in_advance_frame.val = false
    frame_profiler.record(
      reconcile_us=adv_reconcile_us.val,
      style_us=adv_style_us.val,
      layout_us=adv_layout_us.val,
      commit_us=elapsed_us(t_lay1, t_com1),
      total_us=elapsed_us(t0, t_com1),
      layout_skipped=!adv_layout_ran.val,
      nodes_patched=adv_patched.val,
      nodes_created=adv_created.val,
    )
    still_running
  }
  fn schedule_anim_tick() -> Unit {
    if disposed.val || frame_scheduled.val {
      return
    }
    if !has_active_anims() {
      prev_frame_ts.val = None
      return
    }
    match host.schedule_frame {
      Some(sched) => {
        frame_scheduled.val = true
        sched(fn(now_ms : Double) {
          frame_scheduled.val = false
          if disposed.val {
            prev_frame_ts.val = None
            return
          }
          let dt_ms = if now_ms > 0.0 {
            let dt = match prev_frame_ts.val {
              Some(prev) => {
                let raw = now_ms - prev
                if raw < 1.0 {
                  1.0
                } else if raw > 50.0 {
                  50.0
                } else {
                  raw
                }
              }
              None => 16.6666667
            }
            prev_frame_ts.val = Some(now_ms)
            dt
          } else {
            prev_frame_ts.val = None
            16.6666667
          }
          if do_advance_frame(dt_ms) {
            (schedule_anim_tick_ref.val)()
          } else {
            prev_frame_ts.val = None
          }
        })
      }
      None => ()
    }
  }
  schedule_anim_tick_ref.val = schedule_anim_tick
  let anim_wakeup_unsub = @UiNative.on_animation_wakeup(schedule_anim_tick)
  fn do_relayout() -> Unit {
    if disposed.val {
      return
    }
    match layout_driver {
      Some(d) => {
        let prev_passes = (d.layout_pass_count)()
        let t_lay0 = now_us()
        if (d.run_relayout)(root_live) {
          schedule_anim_tick()
        }
        let layout_ran = (d.layout_pass_count)() != prev_passes
        let t_lay1 = if layout_ran { now_us() } else { t_lay0 }
        (host.commit)()
        let t_com1 = now_us()
        frame_profiler.record(
          layout_us=elapsed_us(t_lay0, t_lay1),
          commit_us=elapsed_us(t_lay1, t_com1),
          total_us=elapsed_us(t_lay0, t_com1),
          layout_skipped=!layout_ran,
        )
      }
      None => ()
    }
  }
  fn flush_if_dirty() -> Unit {
    if dirty.val && !disposed.val {
      (flush_ref.val)()
    }
  }
  let ensure_listener_ref : Ref[(LiveNode[Node]) -> Unit] = Ref(fn(_n) { () })
  fn restyle_and_commit() -> Unit {
    if disposed.val {
      return
    }
    let inp_us = take_input_us()
    style_state.patches_applied = 0
    style_state.dirty = true
    match (host.motion, host_flip) {
      (Some(m), Some(hf)) if !style_state.reduce_motion &&
        !root_live.children.is_empty() =>
        capture_host_flip_first(
          m,
          root_live.children,
          has_active_host_tx_anim(pending_tx_anim.val, hf.pending_layout_anim),
        )
      _ => ()
    }
    let t_sty0 = now_us()
    let layout_changed = run_style_pass(
      host,
      style_state,
      mark_needs_layout,
      fn(n) { (ensure_listener_ref.val)(n) },
      root_live.children,
    )
    let t_sty1 = now_us()
    let prev_passes = current_layout_passes()
    if layout_changed {
      match layout_driver {
        Some(d) => if (d.sync_and_layout)(root_live) { schedule_anim_tick() }
        None =>
          match (host.motion, host_flip) {
            (Some(m), Some(hf)) => {
              let pan_id = active_pan_owner.val.map(fn(p) { p.id })
              run_host_layout_flip_pass(
                m,
                hf,
                root_live.children,
                style_state.reduce_motion,
                pan_id,
                None,
              )
            }
            _ => ()
          }
      }
    }
    let layout_ran = current_layout_passes() != prev_passes
    let t_lay1 = if layout_ran { now_us() } else { t_sty1 }
    if style_state.transitions.has_active() {
      schedule_anim_tick()
    }
    (host.commit)()
    let t_com1 = now_us()
    let patched = style_state.patches_applied
    style_state.patches_applied = 0
    frame_profiler.record(
      input_us=inp_us,
      style_us=elapsed_us(t_sty0, t_sty1),
      layout_us=elapsed_us(t_sty1, t_lay1),
      commit_us=elapsed_us(t_lay1, t_com1),
      total_us=inp_us + elapsed_us(t_sty0, t_com1),
      layout_skipped=!layout_ran,
      nodes_patched=patched,
    )
  }
  fn has_focus_within_tracked() -> Bool {
    for _id, n in nodes_by_id {
      if !n.disposed &&
        (n.tracked_states & @Tailwind.TW_STATE_FOCUS_WITHIN) != 0U {
        return true
      }
    }
    false
  }
  fn restyle_node_and_commit(changed : LiveNode[Node]) -> Unit {
    if disposed.val {
      return
    }
    if style_state.dirty ||
      changed.last_node_inherited is None ||
      has_focus_within_tracked() {
      restyle_and_commit()
      return
    }
    let inp_us = take_input_us()
    style_state.patches_applied = 0
    let t_sty0 = now_us()
    let layout_changed = run_targeted_style_pass(
      host,
      style_state,
      mark_needs_layout,
      fn(n) { (ensure_listener_ref.val)(n) },
      changed,
    )
    let t_sty1 = now_us()
    let prev_passes = current_layout_passes()
    if layout_changed {
      match layout_driver {
        Some(d) => if (d.sync_and_layout)(root_live) { schedule_anim_tick() }
        None => ()
      }
    }
    let layout_ran = current_layout_passes() != prev_passes
    let t_lay1 = if layout_ran { now_us() } else { t_sty1 }
    if style_state.transitions.has_active() {
      schedule_anim_tick()
    }
    (host.commit)()
    let t_com1 = now_us()
    let patched = style_state.patches_applied
    style_state.patches_applied = 0
    frame_profiler.record(
      input_us=inp_us,
      style_us=elapsed_us(t_sty0, t_sty1),
      layout_us=elapsed_us(t_sty1, t_lay1),
      commit_us=elapsed_us(t_lay1, t_com1),
      total_us=inp_us + elapsed_us(t_sty0, t_com1),
      layout_skipped=!layout_ran,
      nodes_patched=patched,
    )
  }
  fn apply_sticky(live : LiveNode[Node]) -> Unit {
    match layout_driver {
      Some(d) => (d.apply_sticky_headers)(live)
      None => ()
    }
  }
  fn ensure_live_listener(live : LiveNode[Node]) -> Unit {
    ensure_node_listener(
      host,
      live_tree_ref,
      in_send,
      active_pan_owner,
      active_pressed,
      active_focused,
      has_focus_within_tracked,
      live,
      flush_if_dirty,
      fn(changed) { restyle_node_and_commit(changed) },
      apply_sticky,
      ev_input_start_us,
      now_us,
    )
  }
  ensure_listener_ref.val = ensure_live_listener
  let reconciler_host : @Reconciler.ReconcilerHost[
    LiveNode[Node],
    UiNodeKind,
    NativeProp,
    @Ui.DomEventPayload,
  ] = @Reconciler.ReconcilerHost::make(
    begin_commit=fn() {
      if flush_start_us.val is None {
        batch_start_us.val = now_us()
      }
      if !disposed.val {
        match (host.motion, host_flip) {
          (Some(m), Some(hf)) if !style_state.reduce_motion &&
            !root_live.children.is_empty() => {
            match @UiNative.take_pending_animation() {
              Some(tr) => pending_tx_anim.val = Some(tr)
              None => ()
            }
            capture_host_flip_first(
              m,
              root_live.children,
              has_active_host_tx_anim(
                pending_tx_anim.val,
                hf.pending_layout_anim,
              ),
            )
          }
          _ => ()
        }
      }
    },
    create=fn(kind) {
      batch_nodes_created.val += 1
      let nkind = match kind {
        Root => @UiNative.NativeKind::VStack
        Widget(k) => k
      }
      let id = next_live_id.val
      next_live_id.val += 1
      let host_node = match nkind {
        Custom(name) =>
          match host.custom_views.get(name) {
            Some(spec) => (spec.create)()
            None => (host.create_node)(nkind)
          }
        _ => (host.create_node)(nkind)
      }
      let live : LiveNode[Node] = {
        id,
        node: host_node,
        kind: nkind,
        props: Map([]),
        parent: None,
        children: [],
        has_events: false,
        has_controlled_prop: false,
        listening: false,
        disposed: false,
        last_edit_val: None,
        layout_id: None,
        sub_layout_id: None,
        style_dirty: true,
        content_dirty: true,
        last_frame: None,
        natural_frame: None,
        last_reported_layout: None,
        scroll_offset_x: 0.0,
        scroll_offset_y: 0.0,
        last_scroll_size: None,
        last_popover_size: None,
        pan_recognizer: None,
        class_name: "",
        chrome_override: None,
        theme_scope: None,
        data_state: "",
        hovered: false,
        pressed: false,
        focused: false,
        focus_visible: false,
        tracked_states: 0U,
        resolved_layout: None,
        committed_visuals: None,
        last_node_inherited: None,
        last_child_inherited: None,
        last_pos_mask: 0U,
        last_scope: None,
        last_rich_resolved: "",
      }
      nodes_by_id[id] = live
      match layout_driver {
        Some(d) => (d.attach_node)(live)
        None => ()
      }
      match nkind {
        Scroll => ensure_live_listener(live)
        Custom(name) =>
          if host.custom_views.get(name) is Some(_) {
            ensure_live_listener(live)
          }
        _ => ()
      }
      live
    },
    insert_before=fn(parent, child, anchor) {
      for i = 0; i < parent.children.length(); i = i + 1 {
        if parent.children[i].id == child.id {
          ignore(parent.children.remove(i))
          break
        }
      }
      match anchor {
        Some(a) => {
          let mut inserted = false
          for i = 0; i < parent.children.length(); i = i + 1 {
            if parent.children[i].id == a.id {
              parent.children.insert(i, child)
              inserted = true
              break
            }
          }
          if !inserted {
            parent.children.push(child)
          }
        }
        None => parent.children.push(child)
      }
      child.parent = Some(parent)
      (host.insert_before)(
        parent.node,
        child.node,
        anchor.map(fn(a) { a.node }),
      )
      match layout_driver {
        Some(d) => (d.mark_children_dirty)()
        None => ()
      }
    },
    remove=fn(parent, child) {
      for i = 0; i < parent.children.length(); i = i + 1 {
        if parent.children[i].id == child.id {
          ignore(parent.children.remove(i))
          break
        }
      }
      child.parent = None
      if !style_state.reduce_motion {
        match (host.motion, layout_driver, host_flip) {
          (Some(m), Some(d), _) =>
            match node_matched_geometry_spec(child.props) {
              Some((gid, _)) =>
                match (m.presentation_frame)(child.node) {
                  Some(rect) => (d.record_matched_exit)(gid, rect)
                  None => ()
                }
              None => ()
            }
          (Some(m), None, Some(hf)) => record_host_matched_exits(m, hf, child)
          _ => ()
        }
      }
      (host.detach_node)(child.node)
      match layout_driver {
        Some(d) => (d.mark_children_dirty)()
        None => ()
      }
    },
    destroy=fn(live) {
      live.disposed = true
      nodes_by_id.remove(live.id)
      style_state.transitions.remove_node(live.id)
      match active_pan_owner.val {
        Some(owner) if owner.id == live.id => active_pan_owner.val = None
        _ => ()
      }
      match active_pressed.val {
        Some(pressed_node) if pressed_node.id == live.id =>
          active_pressed.val = None
        _ => ()
      }
      if live.focused || live.focus_visible {
        live.focused = false
        live.focus_visible = false
      }
      match active_focused.val {
        Some(focused_node) if focused_node.id == live.id =>
          active_focused.val = None
        _ => ()
      }
      // Blur focused text fields on unmount so native first-responder state never dangles.
      if live.kind == TextField || live.kind == SearchField {
        ignore((host.run_host_effect)("native_blur", Some(live.node), ""))
      }
      if live.listening {
        live.listening = false
        (host.set_listener)(live.node, None)
      }
      match layout_driver {
        Some(d) => (d.detach_node)(live)
        None => ()
      }
      match host_flip {
        Some(hf) => hf.entered_nodes.remove(live.id)
        None => ()
      }
      match host.motion {
        Some(m) => (m.cancel_node)(live.node)
        None => ()
      }
      match live.kind {
        Custom(name) =>
          match host.custom_views.get(name) {
            Some(spec) => {
              (spec.destroy)(live.node)
              (host.destroy_node)(live.node)
            }
            None => (host.destroy_node)(live.node)
          }
        _ => (host.destroy_node)(live.node)
      }
    },
    set_prop=fn(live, key, prop) {
      batch_nodes_patched.val += 1
      live.props[key] = prop
      match prop {
        ClassName(s) => {
          live.class_name = s
          style_state.dirty = true
        }
        Chrome(m) => {
          live.chrome_override = Some(m)
          style_state.dirty = true
        }
        CustomProp(ck, cv) =>
          if ck == "theme_scope" {
            match cv {
              Str(s) => {
                live.theme_scope = if s.is_empty() { None } else { Some(s) }
                style_state.dirty = true
              }
              _ => ()
            }
          } else if ck == "data_state" {
            match cv {
              Str(s) => {
                live.data_state = s
                style_state.dirty = true
              }
              _ => ()
            }
          } else if ck.has_prefix("__motion") || ck == "__rich_runs" {
            style_state.dirty = true
          }
        _ => if is_style_trigger_prop(key) { style_state.dirty = true }
      }
      if is_controlled_prop_key(live.kind, key) {
        live.has_controlled_prop = true
        match prop {
          Value(s) => live.last_edit_val = Some(s)
          _ => ()
        }
        ensure_live_listener(live)
      }
      if key == "pan_enabled" ||
        key == "pan_threshold" ||
        key == "pan_axis" ||
        key == "pan_capture" ||
        key == "pan_cancelable" {
        sync_pan_recognizer(live)
        ensure_live_listener(live)
      }
      if key == "scroll_offset_x" || key == "scroll_offset_y" {
        match prop {
          ScrollOffsetX(x) => live.scroll_offset_x = x
          ScrollOffsetY(y) => live.scroll_offset_y = y
          _ => ()
        }
        if live.kind == Scroll {
          (host.set_scroll_offset)(
            live.node,
            live.scroll_offset_x,
            live.scroll_offset_y,
          )
          apply_sticky(live)
        }
      }
      (host.set_prop)(live.node, prop)
      match live.kind {
        Custom(name) =>
          match host.custom_views.get(name) {
            Some(spec) => (spec.set_prop)(live.node, prop)
            None => ()
          }
        _ => ()
      }
      match layout_driver {
        Some(d) => (d.mark_prop_dirty)(live, key)
        None => ()
      }
    },
    remove_prop=fn(live, key) {
      batch_nodes_patched.val += 1
      live.props.remove(key)
      if key == "class" {
        live.class_name = ""
        style_state.dirty = true
      } else if key == "chrome" {
        live.chrome_override = None
        style_state.dirty = true
      } else if key == "custom:theme_scope" {
        live.theme_scope = None
        style_state.dirty = true
      } else if key == "custom:data_state" {
        live.data_state = ""
        style_state.dirty = true
      } else if is_style_trigger_prop(key) {
        style_state.dirty = true
      }
      if is_controlled_prop_key(live.kind, key) {
        live.has_controlled_prop = false
        ensure_live_listener(live)
      }
      if key == "pan_enabled" ||
        key == "pan_threshold" ||
        key == "pan_axis" ||
        key == "pan_capture" ||
        key == "pan_cancelable" {
        sync_pan_recognizer(live)
        ensure_live_listener(live)
      }
      match default_reset_prop(key) {
        Some(reset_prop) => {
          (host.set_prop)(live.node, reset_prop)
          match live.kind {
            Custom(name) =>
              match host.custom_views.get(name) {
                Some(spec) => (spec.set_prop)(live.node, reset_prop)
                None => ()
              }
            _ => ()
          }
          match layout_driver {
            Some(d) => (d.mark_prop_dirty)(live, key)
            None => ()
          }
        }
        None =>
          match layout_driver {
            Some(d) => (d.mark_prop_dirty)(live, key)
            None => ()
          }
      }
    },
    set_events=fn(live, events) {
      live.has_events = !events.is_empty()
      ensure_live_listener(live)
    },
    blur=fn(live) {
      let was_focused = live.focused || live.focus_visible
      live.focused = false
      live.focus_visible = false
      match active_focused.val {
        Some(focused_node) if focused_node.id == live.id =>
          active_focused.val = None
        _ => ()
      }
      ignore((host.run_host_effect)("native_blur", Some(live.node), ""))
      if was_focused && !live.disposed {
        style_state.dirty = true
      }
    },
    end_commit=fn() {
      if !disposed.val {
        let inp_us = if in_advance_frame.val { 0L } else { take_input_us() }
        let start_us = match flush_start_us.val {
          Some(t) => {
            flush_start_us.val = None
            t
          }
          None => batch_start_us.val
        }
        let t_rec1 = now_us()
        let rec_us = elapsed_us(start_us, t_rec1)
        match @UiNative.take_pending_animation() {
          Some(tr) => pending_tx_anim.val = Some(tr)
          None => ()
        }
        let tx_for_commit = pending_tx_anim.val
        pending_tx_anim.val = None
        let pan_id = active_pan_owner.val.map(fn(p) { p.id })
        style_state.pending_tx_anim = tx_for_commit
        style_state.active_pan_id = pan_id
        if tx_for_commit is Some(_) {
          style_state.dirty = true
        }
        style_state.patches_applied = 0
        ignore(
          run_style_pass(
            host,
            style_state,
            mark_needs_layout,
            ensure_live_listener,
            root_live.children,
          ),
        )
        style_state.pending_tx_anim = None
        let t_sty1 = now_us()
        if style_state.transitions.has_active() {
          schedule_anim_tick()
        }
        let prev_passes = current_layout_passes()
        match layout_driver {
          Some(d) => {
            (d.set_motion_context)(style_state.reduce_motion, pan_id)
            if tx_for_commit is Some(_) {
              (d.set_pending_tx_anim)(tx_for_commit)
            }
            if (d.sync_and_layout)(root_live) {
              schedule_anim_tick()
            }
          }
          None =>
            match (host.motion, host_flip) {
              (Some(m), Some(hf)) =>
                run_host_layout_flip_pass(
                  m,
                  hf,
                  root_live.children,
                  style_state.reduce_motion,
                  pan_id,
                  tx_for_commit,
                )
              _ => ()
            }
        }
        let layout_ran = current_layout_passes() != prev_passes
        let t_lay1 = if layout_ran { now_us() } else { t_sty1 }
        let patched = batch_nodes_patched.val + style_state.patches_applied
        let created = batch_nodes_created.val
        batch_nodes_patched.val = 0
        batch_nodes_created.val = 0
        style_state.patches_applied = 0
        (host.commit)()
        let t_com1 = now_us()
        if in_advance_frame.val {
          adv_reconcile_us.val += rec_us
          adv_style_us.val += elapsed_us(t_rec1, t_sty1)
          adv_layout_us.val += elapsed_us(t_sty1, t_lay1)
          if layout_ran {
            adv_layout_ran.val = true
          }
          adv_patched.val += patched
          adv_created.val += created
        } else {
          frame_profiler.record(
            input_us=inp_us,
            reconcile_us=rec_us,
            style_us=elapsed_us(t_rec1, t_sty1),
            layout_us=elapsed_us(t_sty1, t_lay1),
            commit_us=elapsed_us(t_lay1, t_com1),
            total_us=inp_us + elapsed_us(start_us, t_com1),
            layout_skipped=!layout_ran,
            nodes_patched=patched,
            nodes_created=created,
          )
        }
      } else {
        flush_start_us.val = None
        batch_nodes_patched.val = 0
        batch_nodes_created.val = 0
        style_state.patches_applied = 0
        (host.commit)()
      }
    },
    is_controlled_prop=fn(kind, key) {
      match kind {
        Root => false
        Widget(k) => is_controlled_prop_key(k, key)
      }
    },
    is_virtual=fn(kind, _props, _dyn_props, _events) { kind == Root },
    node_id=fn(live) { live.id },
    will_unmount=fn(live) {
      guard host.motion is Some(m) && !style_state.reduce_motion else {
        return false
      }
      guard node_presence_exit_spec(live.props) is Some((fx, ptr_opt)) else {
        return false
      }
      let (vtr, _) = node_view_motion_transition(live.props)
      let exit_tr = ptr_opt.unwrap_or(
        vtr.unwrap_or(
          pending_tx_anim.val.unwrap_or(
            @UiNative.anim_timing(duration_ms=200.0, easing=EaseOut),
          ),
        ),
      )
      // Remove retiring root from logical parent immediately so siblings reflow & FLIP.
      match live.parent {
        Some(parent) => {
          for i = 0; i < parent.children.length(); i = i + 1 {
            if parent.children[i].id == live.id {
              ignore(parent.children.remove(i))
              break
            }
          }
          live.parent = None
          match layout_driver {
            Some(d) => (d.mark_children_dirty)()
            None => ()
          }
        }
        None => ()
      }
      // Collect subtree nodes bottom-up for logical cleanup and deferred physical destroy.
      let cleanup_fns : Array[() -> Unit] = []
      fn detach_subtree(cur : LiveNode[Node]) -> Unit {
        for child in cur.children {
          detach_subtree(child)
        }
        cur.children.clear()
        cur.parent = None
        match (layout_driver, host_flip) {
          (Some(d), _) =>
            match node_matched_geometry_spec(cur.props) {
              Some((gid, _)) =>
                match (m.presentation_frame)(cur.node) {
                  Some(rect) => (d.record_matched_exit)(gid, rect)
                  None => ()
                }
              None => ()
            }
          (None, Some(hf)) => record_host_matched_exits(m, hf, cur)
          _ => ()
        }
        cur.disposed = true
        nodes_by_id.remove(cur.id)
        style_state.transitions.remove_node(cur.id)
        match active_pan_owner.val {
          Some(owner) if owner.id == cur.id => active_pan_owner.val = None
          _ => ()
        }
        match active_pressed.val {
          Some(pressed_node) if pressed_node.id == cur.id =>
            active_pressed.val = None
          _ => ()
        }
        if cur.focused || cur.focus_visible {
          cur.focused = false
          cur.focus_visible = false
        }
        match active_focused.val {
          Some(focused_node) if focused_node.id == cur.id =>
            active_focused.val = None
          _ => ()
        }
        if cur.kind == TextField || cur.kind == SearchField {
          ignore((host.run_host_effect)("native_blur", Some(cur.node), ""))
        }
        if cur.listening {
          cur.listening = false
          (host.set_listener)(cur.node, None)
        }
        match layout_driver {
          Some(d) => (d.detach_node)(cur)
          None => ()
        }
        match host_flip {
          Some(hf) => hf.entered_nodes.remove(cur.id)
          None => ()
        }
        let hnode = cur.node
        let hkind = cur.kind
        cleanup_fns.push(fn() {
          (m.cancel_node)(hnode)
          match hkind {
            Custom(name) =>
              match host.custom_views.get(name) {
                Some(spec) => {
                  (spec.destroy)(hnode)
                  (host.destroy_node)(hnode)
                }
                None => (host.destroy_node)(hnode)
              }
            _ => (host.destroy_node)(hnode)
          }
        })
      }
      detach_subtree(live)
      let root_node = live.node
      let finalize = fn() {
        (host.detach_node)(root_node)
        for f in cleanup_fns {
          f()
        }
      }
      if !(m.retire_node)(root_node, fx, exit_tr, finalize) {
        finalize()
      }
      true
    },
  )
  fn do_flush() -> Unit {
    if disposed.val {
      return
    }
    scheduled.val = false
    if flushing.val {
      needs_reflush.val = true
      return
    }
    flushing.val = true
    while true {
      needs_reflush.val = false
      dirty.val = false
      match tree_ref.val {
        Some(tree) => {
          flush_start_us.val = Some(now_us())
          let rendered = tree.render()
          let spec = flatten_root_spec(rendered)
          match live_tree_ref.val {
            Some(lt) => {
              lt.reconcile(spec)
              if !effective_auto_flush {
                ignore(lt.flush_patches())
              }
            }
            None =>
              live_tree_ref.val = Some(
                @Reconciler.LiveTree::mount(
                  root_live,
                  reconciler_host,
                  spec,
                  graph=dyn_graph,
                  auto_flush=effective_auto_flush,
                ),
              )
          }
          match (layout_driver, live_tree_ref.val) {
            (Some(d), Some(lt)) => {
              let reports = (d.drain_layout_reports)()
              for item in reports {
                let (target_live, rect) = item
                if !target_live.disposed {
                  ignore(
                    lt.dispatch_event(
                      target_live,
                      "layout",
                      @Ui.DomEventPayload::make(
                        value="\{rect.x},\{rect.y},\{rect.w},\{rect.h}",
                      ),
                    ),
                  )
                }
              }
            }
            _ => ()
          }
        }
        None => ()
      }
      if !needs_reflush.val && !dirty.val {
        break
      }
    }
    flushing.val = false
  }
  flush_ref.val = do_flush
  fn lookup_ref_live(name : String) -> LiveNode[Node]? {
    match live_tree_ref.val {
      Some(lt) => lt.node_by_ref(name)
      None => None
    }
  }
  fn lookup_ref_node(name : String) -> Node? {
    lookup_ref_live(name).map(fn(live) { live.node })
  }
  fn wire_runtime(rt : @Ui.RuntimeContext) -> Unit {
    rt.set_host_effect_handler(fn(kind, target, arg) {
      match kind {
        "window_title" => {
          (host.set_window_title)(arg)
          "ok"
        }
        "layout_animation" =>
          match @UiNative.LayoutAnimationConfig::decode(arg) {
            Some(cfg) =>
              match (layout_driver, host_flip) {
                (Some(d), _) => {
                  (d.set_pending_anim)(cfg)
                  "ok"
                }
                (None, Some(hf)) => {
                  hf.pending_layout_anim = Some(cfg)
                  "ok"
                }
                _ => "false"
              }
            None => "false"
          }
        "motion_transaction" =>
          match @UiNative.AnimTransition::decode(arg) {
            Some(tr) => {
              pending_tx_anim.val = Some(tr)
              "ok"
            }
            None => "false"
          }
        "native_focus" =>
          match lookup_ref_live(target) {
            Some(live) => {
              let res = (host.run_host_effect)(kind, Some(live.node), arg)
              if res != "false" {
                let focus_mask = @Tailwind.TW_STATE_FOCUSED |
                  @Tailwind.TW_STATE_FOCUS_VISIBLE |
                  @Tailwind.TW_STATE_FOCUS_WITHIN
                let mut changed = false
                let mut needs_restyle = false
                match active_focused.val {
                  Some(prev) if prev.id != live.id =>
                    if prev.focused || prev.focus_visible {
                      prev.focused = false
                      prev.focus_visible = false
                      changed = true
                      if (prev.tracked_states & focus_mask) != 0U {
                        needs_restyle = true
                      }
                    }
                  _ => ()
                }
                if !live.focused || !live.focus_visible {
                  live.focused = true
                  live.focus_visible = true
                  changed = true
                }
                active_focused.val = Some(live)
                if changed &&
                  (
                    needs_restyle ||
                    (live.tracked_states & focus_mask) != 0U ||
                    has_focus_within_tracked()
                  ) {
                  restyle_and_commit()
                }
              }
              res
            }
            None => "false"
          }
        "native_blur" =>
          match lookup_ref_live(target) {
            Some(live) => {
              let res = (host.run_host_effect)(kind, Some(live.node), arg)
              let focus_mask = @Tailwind.TW_STATE_FOCUSED |
                @Tailwind.TW_STATE_FOCUS_VISIBLE |
                @Tailwind.TW_STATE_FOCUS_WITHIN
              let was_focused = live.focused || live.focus_visible
              if was_focused {
                live.focused = false
                live.focus_visible = false
              }
              match active_focused.val {
                Some(cur) if cur.id == live.id => active_focused.val = None
                _ => ()
              }
              if was_focused &&
                (
                  (live.tracked_states & focus_mask) != 0U ||
                  has_focus_within_tracked()
                ) {
                restyle_and_commit()
              }
              res
            }
            None => "false"
          }
        "set_selection" | "clear_text" =>
          match lookup_ref_node(target) {
            Some(node) => (host.run_host_effect)(kind, Some(node), arg)
            None => "false"
          }
        "copy_clipboard" => (host.run_host_effect)(kind, None, arg)
        _ => (host.run_host_effect)(kind, lookup_ref_node(target), arg)
      }
    })
    rt.set_on_dirty(fn() {
      if disposed.val {
        return
      }
      dirty.val = true
      if flushing.val || in_send.val {
        needs_reflush.val = true
        return
      }
      match host.schedule_flush {
        Some(sched) =>
          if !scheduled.val {
            scheduled.val = true
            sched(do_flush)
          }
        None => do_flush()
      }
    })
  }
  let initial_rt = @Ui.RuntimeContext::new(initial_url~, hydrated_state?)
  wire_runtime(initial_rt)
  if !effective_auto_flush {
    dyn_graph.set_schedule_hook(
      Some(fn() {
        if disposed.val {
          return
        }
        dirty.val = true
        if flushing.val || in_send.val {
          needs_reflush.val = true
          return
        }
        match host.schedule_flush {
          Some(sched) =>
            if !scheduled.val {
              scheduled.val = true
              sched(do_flush)
            }
          None => ()
        }
      }),
    )
  }
  let device_unsubs : Array[() -> Unit] = []
  match device {
    Some(hub) => {
      device_unsubs.push(
        hub.on_color_scheme(fn(scheme) {
          let next_dark = scheme == Dark
          if style_state.dark != next_dark {
            style_state.dark = next_dark
            if in_send.val {
              style_state.dirty = true
              dirty.val = true
            } else {
              restyle_and_commit()
            }
          }
        }),
      )
      device_unsubs.push(
        hub.on_window_active(fn(active) {
          if style_state.window_active != active {
            style_state.window_active = active
            if in_send.val {
              style_state.dirty = true
              dirty.val = true
            } else {
              restyle_and_commit()
            }
          }
        }),
      )
      device_unsubs.push(
        hub.on_design_system(fn(d) {
          style_state.engine.set_design(d)
          if in_send.val {
            style_state.dirty = true
            dirty.val = true
          } else {
            restyle_and_commit()
          }
        }),
      )
      for entry in hub.scoped_designs_snapshot() {
        let (scope, d, dark_opt) = entry
        style_state.scoped_engines[scope] = (
          @FabricStyle.StyleEngine::new(design=d),
          dark_opt,
        )
      }
      device_unsubs.push(
        hub.on_scoped_design(fn(scope, d, dark_opt) {
          match style_state.scoped_engines.get(scope) {
            Some((eng, _)) => {
              eng.set_design(d)
              style_state.scoped_engines[scope] = (eng, dark_opt)
            }
            None =>
              style_state.scoped_engines[scope] = (
                @FabricStyle.StyleEngine::new(design=d),
                dark_opt,
              )
          }
          if in_send.val {
            style_state.dirty = true
            dirty.val = true
          } else {
            restyle_and_commit()
          }
        }),
      )
      device_unsubs.push(
        hub.on_accessibility(fn(acc) {
          if style_state.reduce_motion != acc.reduce_motion {
            style_state.reduce_motion = acc.reduce_motion
            if in_send.val {
              style_state.dirty = true
              dirty.val = true
            } else {
              restyle_and_commit()
            }
          }
        }),
      )
      device_unsubs.push(
        hub.on_direction(fn(dir) {
          let next_rtl = dir == Rtl
          if style_state.rtl != next_rtl {
            style_state.rtl = next_rtl
            if in_send.val {
              style_state.dirty = true
              dirty.val = true
            } else {
              restyle_and_commit()
            }
          }
        }),
      )
      device_unsubs.push(
        hub.on_safe_area(fn(ins) {
          let next = clamp_safe_area_insets(ins)
          if style_state.safe_area != next {
            style_state.safe_area = next
            if in_send.val {
              style_state.dirty = true
              dirty.val = true
            } else {
              restyle_and_commit()
            }
          }
        }),
      )
    }
    None => ()
  }
  let initial_tree = @Ui.MountedTree::mount(comp, props, initial_rt)
  let tree_box : Ref[@Ui.MountedTree[Model, Msg]] = Ref(initial_tree)
  tree_ref.val = Some(initial_tree)
  do_flush()
  {
    tree: tree_box,
    live_tree: live_tree_ref,
    root_live,
    send_fn: fn(msg : Msg) {
      if disposed.val {
        return
      }
      let prev_in_send = in_send.val
      in_send.val = true
      tree_box.val.send(msg)
      in_send.val = prev_in_send
      if !prev_in_send && dirty.val && !disposed.val {
        match host.schedule_flush {
          Some(sched) =>
            if !scheduled.val {
              scheduled.val = true
              sched(do_flush)
            }
          None => do_flush()
        }
      }
    },
    flush_fn: do_flush,
    relayout_fn: do_relayout,
    measure_content_size_fn: fn(max_width, max_height) {
      if disposed.val {
        return (0.0, 0.0)
      }
      do_flush()
      match layout_driver {
        Some(d) =>
          (d.measure_content)(root_live.children, max_width, max_height)
        None => (max_width, max_height.unwrap_or(0.0))
      }
    },
    advance_frame_fn: do_advance_frame,
    configure_layout_anim_fn: fn(cfg) {
      match (layout_driver, host_flip) {
        (Some(d), _) => (d.set_pending_anim)(cfg)
        (None, Some(hf)) => hf.pending_layout_anim = Some(cfg)
        _ => ()
      }
    },
    configure_tx_anim_fn: fn(tr) { pending_tx_anim.val = Some(tr) },
    has_active_anims_fn: has_active_anims,
    set_design_system_fn: fn(d) {
      style_state.engine.set_design(d)
      restyle_and_commit()
    },
    set_scoped_design_system_fn: fn(scope, d, dark_opt) {
      match style_state.scoped_engines.get(scope) {
        Some((eng, _)) => {
          eng.set_design(d)
          style_state.scoped_engines[scope] = (eng, dark_opt)
        }
        None =>
          style_state.scoped_engines[scope] = (
            @FabricStyle.StyleEngine::new(design=d),
            dark_opt,
          )
      }
      restyle_and_commit()
    },
    set_dark_mode_fn: fn(dark) {
      if style_state.dark != dark {
        style_state.dark = dark
        restyle_and_commit()
      }
    },
    set_window_active_fn: fn(active) {
      if style_state.window_active != active {
        style_state.window_active = active
        restyle_and_commit()
      }
    },
    set_reduce_motion_fn: fn(reduce) {
      if style_state.reduce_motion != reduce {
        style_state.reduce_motion = reduce
        restyle_and_commit()
      }
    },
    set_rtl_fn: fn(rtl) {
      if style_state.rtl != rtl {
        style_state.rtl = rtl
        restyle_and_commit()
      }
    },
    set_safe_area_fn: fn(ins) {
      let next = clamp_safe_area_insets(ins)
      if style_state.safe_area != next {
        style_state.safe_area = next
        restyle_and_commit()
      }
    },
    layout_pass_count_fn: current_layout_passes,
    frame_profiler,
    reload_fn: fn(state : Json) {
      if disposed.val {
        return
      }
      let prev_url = tree_box.val.runtime().current_url()
      tree_box.val.dispose()
      let next_rt = @Ui.RuntimeContext::new(
        initial_url=prev_url,
        hydrated_state=state,
      )
      wire_runtime(next_rt)
      let next_tree = @Ui.MountedTree::mount(comp, props, next_rt)
      tree_box.val = next_tree
      tree_ref.val = Some(next_tree)
      do_flush()
    },
    dispose_fn: fn() {
      if disposed.val {
        return
      }
      disposed.val = true
      anim_wakeup_unsub()
      for unsub in device_unsubs {
        unsub()
      }
      device_unsubs.clear()
      if !effective_auto_flush {
        dyn_graph.set_schedule_hook(None)
      }
      style_state.transitions.clear()
      nodes_by_id.clear()
      match live_tree_ref.val {
        Some(lt) => {
          lt.dispose()
          live_tree_ref.val = None
        }
        None => ()
      }
      root_live.children.clear()
      match layout_driver {
        Some(d) => (d.dispose)()
        None => ()
      }
      match host_flip {
        Some(hf) => hf.clear()
        None => ()
      }
      tree_box.val.dispose()
    },
  }
}

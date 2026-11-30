///|
#derive(Eq)
priv enum ControlledVal {
  CVStr(String)
  CVBool(Bool)
  CVNum(Double)
}

///|
priv struct FlatNode {
  kind : @UiNative.NativeKind
  key : String?
  ref_name : String?
  props : Array[(String, NativeProp)]
  dyn_props : Array[(String, () -> NativeProp?)]
  events : Array[(String, @Ui.PreventDefault, (@Ui.DomEventPayload) -> Unit)]
  children : Array[FlatNode]
}

///|
priv struct LiveNode[Node] {
  node : Node
  kind : @UiNative.NativeKind
  key : String?
  mut ref_name : String?
  props : Map[String, NativeProp]
  mut events : Array[
    (String, @Ui.PreventDefault, (@Ui.DomEventPayload) -> Unit),
  ]
  mut children : Array[LiveNode[Node]]
  mut listening : Bool
  mut wanted : ControlledVal?
  mut actual : ControlledVal?
  mut syncing : Bool
  mut disposed : Bool
  mut dyn_owner : @Reactive.Owner?
  mut layout_id : @Layout.NodeId?
  mut sub_layout_id : @Layout.NodeId?
  mut style_dirty : Bool
  mut content_dirty : Bool
  mut last_frame : @Layout.Rect?
  mut last_scroll_size : (Double, Double)?
  mut last_popover_size : (Double, Double)?
}

///|
fn controlled_value_of(
  kind : @UiNative.NativeKind,
  prop : NativeProp,
) -> ControlledVal? {
  match (kind, prop) {
    (TextField | SearchField, Value(s)) => Some(CVStr(s))
    (Checkbox | Switch, Checked(b)) => Some(CVBool(b))
    (Segmented, Selected(s)) => Some(CVStr(s))
    (Slider, NumValue(v)) => Some(CVNum(v))
    _ => None
  }
}

///|
fn prop_for_controlled(
  kind : @UiNative.NativeKind,
  val : ControlledVal,
) -> NativeProp? {
  match (kind, val) {
    (TextField | SearchField, CVStr(s)) => Some(Value(s))
    (Checkbox | Switch, CVBool(b)) => Some(Checked(b))
    (Segmented, CVStr(s)) => Some(Selected(s))
    (Slider, CVNum(v)) => Some(NumValue(v))
    _ => None
  }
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
fn flatten_rendered(node : @Ui.RenderedNode, out : Array[FlatNode]) -> Unit {
  match node {
    REmpty => ()
    RText(s) => {
      if s.is_empty() {
        return
      }
      out.push({
        kind: @UiNative.NativeKind::Label,
        key: None,
        ref_name: None,
        props: [("text", Text(s))],
        dyn_props: [],
        events: [],
        children: [],
      })
    }
    RDynText(compute) =>
      out.push({
        kind: @UiNative.NativeKind::Label,
        key: None,
        ref_name: None,
        props: [],
        dyn_props: [("text", fn() { Some(Text(compute())) })],
        events: [],
        children: [],
      })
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
      let mut has_pad_nums = false
      let mut pad_top = 0.0
      let mut pad_right = 0.0
      let mut pad_bottom = 0.0
      let mut pad_left = 0.0
      for pair in props {
        match pair {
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
                decoded_props.push((k, np))
              }
              None => ()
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
      if !has_testid {
        for pair in attrs {
          if pair.0 == "data-testid" && !pair.1.is_empty() {
            decoded_props.push(("testid", TestId(pair.1)))
            break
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
      let flat_children : Array[FlatNode] = []
      if kind.is_container() {
        for child in children {
          flatten_rendered(child, flat_children)
        }
      }
      out.push({
        kind,
        key,
        ref_name,
        props: decoded_props,
        dyn_props: decoded_dyn_props,
        events,
        children: flat_children,
      })
    }
  }
}

///|
fn flatten_root(node : @Ui.RenderedNode) -> Array[FlatNode] {
  let out : Array[FlatNode] = []
  flatten_rendered(node, out)
  out
}

///|
fn[Node] dispose_live_dyn_owner(live : LiveNode[Node]) -> Unit {
  match live.dyn_owner {
    Some(owner) => {
      live.dyn_owner = None
      owner.dispose()
    }
    None => ()
  }
}

///|
fn[Node] write_prop_guarded(
  host : HostOps[Node],
  live : LiveNode[Node],
  prop : NativeProp,
) -> Unit {
  live.syncing = true
  (host.set_prop)(live.node, prop)
  live.syncing = false
}

///|
fn[Node] mark_layout_prop_dirty(
  layout_engine : LayoutEngine[Node]?,
  live : LiveNode[Node],
  k : String,
) -> Unit {
  match layout_engine {
    Some(eng) => {
      if is_layout_style_prop(k) {
        live.style_dirty = true
        eng.needs_layout = true
      }
      if is_layout_content_prop(k) {
        live.content_dirty = true
        eng.needs_layout = true
      }
    }
    None => ()
  }
}

///|
fn[Node] apply_single_prop(
  host : HostOps[Node],
  layout_engine : LayoutEngine[Node]?,
  live : LiveNode[Node],
  k : String,
  np : NativeProp,
) -> Bool {
  match controlled_value_of(live.kind, np) {
    Some(cv) => {
      live.wanted = Some(cv)
      live.props[k] = np
      if live.actual != Some(cv) {
        live.actual = Some(cv)
        write_prop_guarded(host, live, np)
        mark_layout_prop_dirty(layout_engine, live, k)
        true
      } else {
        false
      }
    }
    None => {
      let changed = match live.props.get(k) {
        Some(prev) => prev != np
        None => true
      }
      if changed {
        live.props[k] = np
        write_prop_guarded(host, live, np)
        mark_layout_prop_dirty(layout_engine, live, k)
        true
      } else {
        false
      }
    }
  }
}

///|
fn[Node] apply_props_diff(
  graph : @Reactive.Graph,
  in_reconcile : Ref[Bool],
  host : HostOps[Node],
  layout_engine : LayoutEngine[Node]?,
  relayout_if_needed : () -> Unit,
  live : LiveNode[Node],
  next_props : Array[(String, NativeProp)],
  next_dyn_props : Array[(String, () -> NativeProp?)],
) -> Unit {
  dispose_live_dyn_owner(live)
  let next_map : Map[String, NativeProp] = Map([], capacity=next_props.length())
  for pair in next_props {
    next_map[pair.0] = pair.1
  }
  let dyn_keys : Map[String, Bool] = Map([], capacity=next_dyn_props.length())
  for pair in next_dyn_props {
    dyn_keys[pair.0] = true
  }
  // Reset removed optional props cleanly.
  let removed_keys : Array[String] = []
  for k, _ in live.props {
    if !next_map.contains(k) && !dyn_keys.contains(k) {
      removed_keys.push(k)
    }
  }
  for k in removed_keys {
    live.props.remove(k)
    if is_controlled_prop_key(live.kind, k) {
      live.wanted = None
    }
    mark_layout_prop_dirty(layout_engine, live, k)
    match default_reset_prop(k) {
      Some(reset_prop) => {
        match controlled_value_of(live.kind, reset_prop) {
          Some(cv) => live.actual = Some(cv)
          None => ()
        }
        write_prop_guarded(host, live, reset_prop)
      }
      None => ()
    }
  }
  // Apply new or changed static props only (skipping keys driven by fine-grained dyn_props).
  for pair in next_props {
    if dyn_keys.contains(pair.0) {
      continue
    }
    ignore(apply_single_prop(host, layout_engine, live, pair.0, pair.1))
  }
  // Bind fine-grained reactive properties in a dedicated per-widget @Reactive.Owner.
  if !next_dyn_props.is_empty() {
    let (owner, _) = graph.root(fn() {
      for pair in next_dyn_props {
        let k = pair.0
        let compute_prop = pair.1
        ignore(
          graph.render_effect(fn() {
            if live.disposed {
              return
            }
            match compute_prop() {
              Some(np) =>
                if apply_single_prop(host, layout_engine, live, k, np) &&
                  !in_reconcile.val {
                  relayout_if_needed()
                  (host.commit)()
                }
              None => ()
            }
          }),
        )
      }
    })
    live.dyn_owner = Some(owner)
  }
}

///|
fn dispatch_dom_events(
  events : Array[(String, @Ui.PreventDefault, (@Ui.DomEventPayload) -> Unit)],
  names : ArrayView[String],
  payload : @Ui.DomEventPayload,
) -> Bool {
  let mut handled = false
  for ev in events {
    if names.contains(ev.0) {
      handled = true
      (ev.2)(payload)
    }
  }
  handled
}

///|
fn[Node] sync_node_listener(
  host : HostOps[Node],
  live : LiveNode[Node],
  flush_if_dirty : () -> Unit,
) -> Unit {
  let need_listener = !live.events.is_empty() ||
    (live.kind.is_controlled() && live.wanted is Some(_))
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
      if live.disposed || live.syncing {
        return
      }
      match ev {
        Press =>
          ignore(
            dispatch_dom_events(
              live.events,
              ["click", "press"],
              @Ui.DomEventPayload::make(),
            ),
          )
        Dismiss =>
          ignore(
            dispatch_dom_events(
              live.events,
              ["dismiss"],
              @Ui.DomEventPayload::make(),
            ),
          )
        KeyDown(k) => {
          let payload = @Ui.DomEventPayload::make(key=k)
          ignore(dispatch_dom_events(live.events, ["keydown"], payload))
          if k == "Enter" &&
            !payload.is_default_prevented() &&
            (live.kind == TextField || live.kind == SearchField) {
            let cur_val = match live.actual {
              Some(CVStr(s)) => s
              _ =>
                match live.wanted {
                  Some(CVStr(s)) => s
                  _ => ""
                }
            }
            ignore(
              dispatch_dom_events(
                live.events,
                ["submit"],
                @Ui.DomEventPayload::make(value=cur_val),
              ),
            )
          }
        }
        Edit(s) => {
          if live.kind == TextField || live.kind == SearchField {
            live.actual = Some(CVStr(s))
          }
          ignore(
            dispatch_dom_events(
              live.events,
              ["input", "edit"],
              @Ui.DomEventPayload::make(value=s),
            ),
          )
        }
        ChangeBool(b) => {
          if live.kind == Checkbox || live.kind == Switch {
            live.actual = Some(CVBool(b))
          }
          ignore(
            dispatch_dom_events(
              live.events,
              ["change"],
              @Ui.DomEventPayload::make(checked=b),
            ),
          )
        }
        ChangeStr(s) => {
          if live.kind == Segmented {
            live.actual = Some(CVStr(s))
          }
          ignore(
            dispatch_dom_events(
              live.events,
              ["change", "select"],
              @Ui.DomEventPayload::make(value=s),
            ),
          )
        }
        ChangeNum(v) => {
          if live.kind == Slider {
            live.actual = Some(CVNum(v))
          }
          ignore(
            dispatch_dom_events(
              live.events,
              ["change"],
              @Ui.DomEventPayload::make(value=v.to_string()),
            ),
          )
        }
        Scroll(x, y) =>
          ignore(
            dispatch_dom_events(
              live.events,
              ["scroll"],
              @Ui.DomEventPayload::make(value="\{x},\{y}"),
            ),
          )
      }
      // Flush synchronously so controlled `live.wanted` reflects the post-update Model.
      flush_if_dirty()
      // Centralized controlled-widget guard: if Model rejected or transformed the edit,
      // force the native host widget back to `wanted` without triggering an event loop.
      if !live.disposed {
        match live.wanted {
          Some(wanted_cv) if live.actual != Some(wanted_cv) =>
            match prop_for_controlled(live.kind, wanted_cv) {
              Some(prop) => {
                live.actual = Some(wanted_cv)
                write_prop_guarded(host, live, prop)
                (host.commit)()
              }
              None => ()
            }
          _ => ()
        }
      }
    }),
  )
}

///|
fn[Node] update_ref(
  refs : Map[String, Node],
  live : LiveNode[Node],
  next_ref : String?,
) -> Unit {
  if live.ref_name != next_ref {
    match live.ref_name {
      Some(old_name) => refs.remove(old_name)
      None => ()
    }
    live.ref_name = next_ref
  }
  match next_ref {
    Some(name) if !name.is_empty() => refs[name] = live.node
    _ => ()
  }
}

///|
fn[Node] dispose_live_tree(
  host : HostOps[Node],
  layout_engine : LayoutEngine[Node]?,
  refs : Map[String, Node],
  live : LiveNode[Node],
  detach_top : Bool,
) -> Unit {
  if live.disposed {
    return
  }
  live.disposed = true
  dispose_live_dyn_owner(live)
  match live.ref_name {
    Some(name) => refs.remove(name)
    None => ()
  }
  if live.listening {
    live.listening = false
    (host.set_listener)(live.node, None)
  }
  for child in live.children {
    dispose_live_tree(host, layout_engine, refs, child, false)
  }
  live.children = []
  match layout_engine {
    Some(eng) => detach_layout_node(eng, live)
    None => ()
  }
  if detach_top {
    (host.detach_node)(live.node)
  }
  (host.destroy_node)(live.node)
}

///|
fn[Node] sync_live_container_layout_children(
  layout_engine : LayoutEngine[Node]?,
  live : LiveNode[Node],
) -> Unit {
  match layout_engine {
    Some(eng) => {
      let parent_lid = if live.kind == Scroll || live.kind == Popover {
        live.sub_layout_id
      } else {
        live.layout_id
      }
      match parent_lid {
        Some(pid) => sync_layout_children(eng, pid, live.children)
        None => ()
      }
    }
    None => ()
  }
}

///|
fn[Node] create_live_node(
  graph : @Reactive.Graph,
  in_reconcile : Ref[Bool],
  host : HostOps[Node],
  layout_engine : LayoutEngine[Node]?,
  relayout_if_needed : () -> Unit,
  refs : Map[String, Node],
  flat : FlatNode,
  flush_if_dirty : () -> Unit,
) -> LiveNode[Node] {
  let node = (host.create_node)(flat.kind)
  let live : LiveNode[Node] = {
    node,
    kind: flat.kind,
    key: flat.key,
    ref_name: None,
    props: Map([], capacity=flat.props.length() + flat.dyn_props.length()),
    events: flat.events,
    children: [],
    listening: false,
    wanted: None,
    actual: None,
    syncing: false,
    disposed: false,
    dyn_owner: None,
    layout_id: None,
    sub_layout_id: None,
    style_dirty: true,
    content_dirty: true,
    last_frame: None,
    last_scroll_size: None,
    last_popover_size: None,
  }
  match layout_engine {
    Some(eng) => attach_layout_node(eng, live)
    None => ()
  }
  update_ref(refs, live, flat.ref_name)
  apply_props_diff(
    graph,
    in_reconcile,
    host,
    layout_engine,
    relayout_if_needed,
    live,
    flat.props,
    flat.dyn_props,
  )
  sync_node_listener(host, live, flush_if_dirty)
  if !flat.children.is_empty() {
    let created_children : Array[LiveNode[Node]] = Array(
      capacity=flat.children.length(),
    )
    for child_flat in flat.children {
      let child_live = create_live_node(
        graph, in_reconcile, host, layout_engine, relayout_if_needed, refs, child_flat,
        flush_if_dirty,
      )
      (host.insert_before)(node, child_live.node, None)
      created_children.push(child_live)
    }
    live.children = created_children
  }
  if live.kind.is_container() {
    sync_live_container_layout_children(layout_engine, live)
  }
  live
}

///|
fn[Node] patch_live_node(
  graph : @Reactive.Graph,
  in_reconcile : Ref[Bool],
  host : HostOps[Node],
  layout_engine : LayoutEngine[Node]?,
  relayout_if_needed : () -> Unit,
  refs : Map[String, Node],
  live : LiveNode[Node],
  flat : FlatNode,
  flush_if_dirty : () -> Unit,
) -> Unit {
  live.events = flat.events
  update_ref(refs, live, flat.ref_name)
  apply_props_diff(
    graph,
    in_reconcile,
    host,
    layout_engine,
    relayout_if_needed,
    live,
    flat.props,
    flat.dyn_props,
  )
  sync_node_listener(host, live, flush_if_dirty)
  if live.kind.is_container() {
    live.children = reconcile_children(
      graph,
      in_reconcile,
      host,
      layout_engine,
      relayout_if_needed,
      refs,
      live.node,
      live.children,
      flat.children,
      flush_if_dirty,
    )
    sync_live_container_layout_children(layout_engine, live)
  }
}

///|
fn[Node] reconcile_children(
  graph : @Reactive.Graph,
  in_reconcile : Ref[Bool],
  host : HostOps[Node],
  layout_engine : LayoutEngine[Node]?,
  relayout_if_needed : () -> Unit,
  refs : Map[String, Node],
  parent : Node,
  old_list : Array[LiveNode[Node]],
  next_list : Array[FlatNode],
  flush_if_dirty : () -> Unit,
) -> Array[LiveNode[Node]] {
  let old_len = old_list.length()
  let next_len = next_list.length()
  if old_len == 0 && next_len == 0 {
    return []
  }
  if next_len == 0 {
    for old_node in old_list {
      dispose_live_tree(host, layout_engine, refs, old_node, true)
    }
    return []
  }
  // Index keyed old nodes for O(1) lookup.
  let keyed_old : Map[String, Int32] = Map([])
  for i in 0..<old_len {
    match old_list[i].key {
      Some(k) => keyed_old[k] = i
      None => ()
    }
  }
  let used_old : Array[Bool] = Array::make(old_len, false)
  let matched_old_idx : Array[Int32] = Array::make(next_len, -1)
  // 1. Match keyed siblings by key + kind, and unkeyed siblings positionally by kind.
  for i in 0..<next_len {
    let flat = next_list[i]
    match flat.key {
      Some(k) =>
        match keyed_old.get(k) {
          Some(old_i) if !used_old[old_i] && old_list[old_i].kind == flat.kind => {
            used_old[old_i] = true
            matched_old_idx[i] = old_i
          }
          _ => ()
        }
      None =>
        if i < old_len &&
          !used_old[i] &&
          old_list[i].key is None &&
          old_list[i].kind == flat.kind {
          used_old[i] = true
          matched_old_idx[i] = i
        }
    }
  }
  // 2. Dispose removed old nodes before computing placements.
  for i in 0..<old_len {
    if !used_old[i] {
      dispose_live_tree(host, layout_engine, refs, old_list[i], true)
    }
  }
  // 3. Compute Longest Increasing Subsequence over surviving old indices for minimal moves.
  let surviving_old : Array[Int32] = []
  let surviving_new : Array[Int32] = []
  for i in 0..<next_len {
    if matched_old_idx[i] >= 0 {
      surviving_old.push(matched_old_idx[i].to_int())
      surviving_new.push(i)
    }
  }
  let keep_in_place : Array[Bool] = Array::make(next_len, false)
  if !surviving_old.is_empty() {
    let lis_flags = @Reactive.longest_increasing_subsequence(surviving_old)
    for k in 0..<surviving_new.length() {
      if lis_flags[k] {
        keep_in_place[surviving_new[k]] = true
      }
    }
  }
  // 4. Patch surviving nodes and construct newly inserted nodes.
  let next_live : Array[LiveNode[Node]] = Array(capacity=next_len)
  for i in 0..<next_len {
    let old_i = matched_old_idx[i]
    if old_i >= 0 {
      let live = old_list[old_i]
      patch_live_node(
        graph,
        in_reconcile,
        host,
        layout_engine,
        relayout_if_needed,
        refs,
        live,
        next_list[i],
        flush_if_dirty,
      )
      next_live.push(live)
    } else {
      next_live.push(
        create_live_node(
          graph,
          in_reconcile,
          host,
          layout_engine,
          relayout_if_needed,
          refs,
          next_list[i],
          flush_if_dirty,
        ),
      )
    }
  }
  // 5. Place moved & newly created nodes right-to-left using insert_before.
  let mut idx = next_len - 1
  while idx >= 0 {
    if !keep_in_place[idx] {
      let anchor : Node? = if idx + 1 < next_len {
        Some(next_live[idx + 1].node)
      } else {
        None
      }
      (host.insert_before)(parent, next_live[idx].node, anchor)
    }
    idx -= 1
  }
  next_live
}

///|
/// Handle to a mounted Effect UI Native application reconciled against `HostOps[Node]`.
pub struct MountedNativeRoot[Node, Model, Msg] {
  priv tree : Ref[@Ui.MountedTree[Model, Msg]]
  priv refs : Map[String, Node]
  priv live_children : Ref[Array[LiveNode[Node]]]
  priv flush_fn : () -> Unit
  priv relayout_fn : () -> Unit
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
  self.tree.val.send(msg)
}

///|
/// Reconcile any pending rendered tree changes into the native host immediately.
pub fn[Node, Model, Msg] MountedNativeRoot::flush(
  self : MountedNativeRoot[Node, Model, Msg],
) -> Unit {
  (self.flush_fn)()
}

///|
/// Re-run the persistent `@Layout.LayoutTree` pass at the current `host.viewport_size()`
/// and diff `set_frame` updates without re-rendering any VNodes.
pub fn[Node, Model, Msg] MountedNativeRoot::relayout(
  self : MountedNativeRoot[Node, Model, Msg],
) -> Unit {
  (self.relayout_fn)()
}

///|
fn[Node : Eq] find_live_frame(
  nodes : Array[LiveNode[Node]],
  target : Node,
) -> @Layout.Rect? {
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
) -> @Layout.Rect? {
  find_live_frame(self.live_children.val, node)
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
  self.refs.get(elem_ref.name())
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
pub fn[Node, Props, Model, Msg] mount_native_root(
  host : HostOps[Node],
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  initial_url~ : String = "/",
  hydrated_state? : Json,
  graph? : @Reactive.Graph,
) -> MountedNativeRoot[Node, Model, Msg] {
  let dyn_graph = graph.unwrap_or(@Reactive.Graph::default_graph())
  let root = (host.root_node)()
  let layout_engine : LayoutEngine[Node]? = if host.engine_layout {
    Some(LayoutEngine::new(host))
  } else {
    None
  }
  let refs : Map[String, Node] = Map([])
  let live_children : Ref[Array[LiveNode[Node]]] = Ref([])
  let dirty : Ref[Bool] = Ref(false)
  let flushing : Ref[Bool] = Ref(false)
  let in_reconcile : Ref[Bool] = Ref(false)
  let needs_reflush : Ref[Bool] = Ref(false)
  let scheduled : Ref[Bool] = Ref(false)
  let disposed : Ref[Bool] = Ref(false)
  let tree_ref : Ref[@Ui.MountedTree[Model, Msg]?] = Ref(None)
  let flush_ref : Ref[() -> Unit] = Ref(fn() { () })
  fn relayout_if_needed() -> Unit {
    if disposed.val {
      return
    }
    match layout_engine {
      Some(eng) =>
        if eng.needs_layout {
          run_layout_pass(host, eng, live_children.val)
        }
      None => ()
    }
  }
  fn do_relayout() -> Unit {
    if disposed.val {
      return
    }
    match layout_engine {
      Some(eng) => {
        run_layout_pass(host, eng, live_children.val, force=true)
        (host.commit)()
      }
      None => ()
    }
  }
  fn flush_if_dirty() -> Unit {
    if dirty.val && !disposed.val {
      (flush_ref.val)()
    }
  }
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
          let rendered = tree.render()
          let flat = flatten_root(rendered)
          in_reconcile.val = true
          live_children.val = reconcile_children(
            dyn_graph,
            in_reconcile,
            host,
            layout_engine,
            relayout_if_needed,
            refs,
            root,
            live_children.val,
            flat,
            flush_if_dirty,
          )
          in_reconcile.val = false
          match layout_engine {
            Some(eng) => {
              sync_layout_children(eng, eng.root_id, live_children.val)
              run_layout_pass(host, eng, live_children.val)
            }
            None => ()
          }
          (host.commit)()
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
  fn wire_runtime(rt : @Ui.RuntimeContext) -> Unit {
    rt.set_host_effect_handler(fn(kind, target, arg) {
      match kind {
        "window_title" => {
          (host.set_window_title)(arg)
          "ok"
        }
        "native_focus" | "native_blur" =>
          match refs.get(target) {
            Some(node) => (host.run_host_effect)(kind, Some(node), arg)
            None => "false"
          }
        "copy_clipboard" => (host.run_host_effect)(kind, None, arg)
        _ => (host.run_host_effect)(kind, refs.get(target), arg)
      }
    })
    rt.set_on_dirty(fn() {
      if disposed.val {
        return
      }
      dirty.val = true
      if flushing.val {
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
  let initial_tree = @Ui.MountedTree::mount(comp, props, initial_rt)
  let tree_box : Ref[@Ui.MountedTree[Model, Msg]] = Ref(initial_tree)
  tree_ref.val = Some(initial_tree)
  do_flush()
  {
    tree: tree_box,
    refs,
    live_children,
    flush_fn: do_flush,
    relayout_fn: do_relayout,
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
      for live in live_children.val {
        dispose_live_tree(host, layout_engine, refs, live, true)
      }
      live_children.val = []
      match layout_engine {
        Some(eng) => {
          eng.node_by_layout.clear()
          eng.tree.remove(eng.root_id)
        }
        None => ()
      }
      refs.clear()
      tree_box.val.dispose()
      (host.commit)()
    },
  }
}

///|
priv struct DiffModel {
  title : String
  show_border : Bool
  items : Array[String]
}

///|
priv enum DiffMsg {
  SetTitle(String)
  ToggleBorder
  SetItems(Array[String])
  NoOp
}

///|
test "reconciler skips unchanged props, resets removed props, and uses LIS for minimal moves" {
  let mut next_id : Int32 = 1
  let mut creates : Int32 = 0
  let mut destroys : Int32 = 0
  let mut inserts : Int32 = 0
  let mut prop_writes : Int32 = 0
  let children_map : Map[Int32, Array[Int32]] = Map([(0, [])])
  let parent_map : Map[Int32, Int32] = Map([])
  let props_map : Map[Int32, Map[String, @UiNativeReconciler.NativeProp]] = Map([
      (0, Map([])),
    ],
  )

  fn unlink(id : Int32) -> Unit {
    match parent_map.get(id) {
      Some(pid) => {
        match children_map.get(pid) {
          Some(arr) =>
            for i in 0..<arr.length() {
              if arr[i] == id {
                ignore(arr.remove(i))
                break
              }
            }
          None => ()
        }
        parent_map.remove(id)
      }
      None => ()
    }
  }

  let host : @UiNativeReconciler.HostOps[Int32] = @UiNativeReconciler.HostOps::make(
    root_node=fn() { 0 },
    create_node=fn(_kind) {
      let id = next_id
      next_id += 1
      creates += 1
      children_map[id] = []
      props_map[id] = Map([])
      id
    },
    insert_before=fn(parent, child, before) {
      inserts += 1
      unlink(child)
      let arr = children_map.get(parent).unwrap()
      let mut idx = arr.length()
      match before {
        Some(anchor) =>
          for i in 0..<arr.length() {
            if arr[i] == anchor {
              idx = i
              break
            }
          }
        None => ()
      }
      arr.insert(idx, child)
      parent_map[child] = parent
    },
    detach_node=fn(id) { unlink(id) },
    destroy_node=fn(id) {
      unlink(id)
      destroys += 1
      children_map.remove(id)
      props_map.remove(id)
    },
    set_prop=fn(id, prop) {
      prop_writes += 1
      match props_map.get(id) {
        Some(m) => m[prop.key()] = prop
        None => ()
      }
    },
    set_listener=fn(_id, _cb) { () },
  )

  let comp : @Ui.UiComp[Unit, DiffModel, DiffMsg, @Ui.NoEnv] = @Ui.UiComp::make(
    "DiffTest",
    init=fn(ctx) {
      ctx.set({
        title: "Hello",
        show_border: true,
        items: ["a", "b", "c", "d"],
      })
    },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        SetTitle(t) => ctx.set({ ..m, title: t, })
        ToggleBorder => ctx.set({ ..m, show_border: !m.show_border, })
        SetItems(xs) => ctx.set({ ..m, items: xs, })
        NoOp => ctx.set({ ..m, })
      }
    },
    view=fn(_ctx, m) {
      let row_nodes : Array[@Ui.ViewNode[DiffMsg, @Ui.NoEnv]] = []
      for item in m.items {
        row_nodes.push(@UiNative.label(item, key=item))
      }
      @UiNative.vstack(
        spacing=8.0,
        border?=if m.show_border { Some(true) } else { None },
        [
          @UiNative.label(m.title, key="title"),
          @Ui.ViewNode::fragment(row_nodes),
        ],
      )
    },
  )

  let root = @UiNativeReconciler.mount_native_root(host, comp, ())
  let vstack_id = children_map.get(0).unwrap()[0]
  let initial_kids = children_map.get(vstack_id).unwrap().copy()
  // [title, a, b, c, d]
  assert_eq(initial_kids.length(), 5)
  assert_eq(props_map.get(vstack_id).unwrap().get("border"), Some(Border(true)))

  // 1. Re-rendering with no prop changes performs 0 set_prop and 0 inserts.
  creates = 0
  destroys = 0
  inserts = 0
  prop_writes = 0
  root.send(NoOp)
  assert_eq(creates, 0)
  assert_eq(destroys, 0)
  assert_eq(inserts, 0)
  assert_eq(prop_writes, 0)

  // 2. Updating only title writes exactly 1 prop.
  root.send(SetTitle("Updated"))
  assert_eq(prop_writes, 1)
  assert_eq(
    props_map.get(initial_kids[0]).unwrap().get("text"),
    Some(Text("Updated")),
  )

  // 3. Removing optional `border` resets it to `Border(false)`.
  prop_writes = 0
  root.send(ToggleBorder)
  assert_eq(prop_writes, 1)
  assert_eq(
    props_map.get(vstack_id).unwrap().get("border"),
    Some(Border(false)),
  )

  // 4. Rotating ["a","b","c","d"] -> ["d","a","b","c"] moves ONLY `d` (1 insert_before, 0 creates, 0 destroys)!
  creates = 0
  destroys = 0
  inserts = 0
  prop_writes = 0
  root.send(SetItems(["d", "a", "b", "c"]))
  assert_eq(creates, 0)
  assert_eq(destroys, 0)
  assert_eq(inserts, 1)
  assert_eq(prop_writes, 0)
  let after_rotate = children_map.get(vstack_id).unwrap()
  assert_eq(after_rotate, [
    initial_kids[0],
    initial_kids[4],
    initial_kids[1],
    initial_kids[2],
    initial_kids[3],
  ])

  // 5. Dispose destroys all created nodes cleanly.
  destroys = 0
  root.dispose()
  assert_eq(destroys, 6) // vstack + 5 labels
  assert_eq(children_map.get(0).unwrap().length(), 0)
}

///|
test "schedule_flush coalesces multiple dirty notifications" {
  let pending : Array[() -> Unit] = []
  let mut commits : Int32 = 0
  let host : @UiNativeReconciler.HostOps[Int32] = @UiNativeReconciler.HostOps::make(
    root_node=fn() { 0 },
    create_node=fn(_k) { 1 },
    insert_before=fn(_p, _c, _b) { () },
    detach_node=fn(_n) { () },
    destroy_node=fn(_n) { () },
    set_prop=fn(_n, _p) { () },
    set_listener=fn(_n, _l) { () },
    schedule_flush=fn(cb) { pending.push(cb) },
    commit=fn() { commits += 1 },
  )
  let sig = @Ui.Signal::new(0)
  let comp : @Ui.UiComp[Unit, Int32, Int32, @Ui.NoEnv] = @Ui.UiComp::make(
    "SchedTest",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, msg) { ctx.set(msg) },
    view=fn(_ctx, m) { @UiNative.label("v=\{m}") },
    subscriptions=fn(_m, _p) {
      [@Ui.SubItem::from_signal("sig", sig, fn(v) { v })]
    },
  )
  let root = @UiNativeReconciler.mount_native_root(host, comp, ())
  assert_eq(commits, 1)
  commits = 0
  ignore(sig.set(1))
  ignore(sig.set(2))
  root.send(3)
  // Only one flush callback was scheduled despite multiple dirty notifications.
  assert_eq(pending.length(), 1)
  assert_eq(commits, 0)
  assert_eq(root.model(), 3)
  pending[0]()
  assert_eq(commits, 1)
  root.dispose()
}

///|
test "zero-VDOM dyn_label, dyn_progress, bind_color, bind_disabled, and RDynText patch in O(1) with zero leaks" {
  let g = @Ui.Graph::new()
  let fps_sig = g.signal("60fps")
  let pct_sig = g.signal(0.25)
  let tone_sig = g.signal(@UiNative.ColorToken::Primary)
  let disabled_sig = g.signal(false)
  let base_slots = g.topology().slots().0

  let mut next_id : Int32 = 1
  let props_map : Map[Int32, Map[String, @UiNativeReconciler.NativeProp]] = Map([],
  )
  let testid_map : Map[String, Int32] = Map([])
  let mut creates : Int32 = 0
  let mut destroys : Int32 = 0
  let mut inserts : Int32 = 0
  let mut prop_writes : Int32 = 0
  let mut commits : Int32 = 0
  let host : @UiNativeReconciler.HostOps[Int32] = @UiNativeReconciler.HostOps::make(
    root_node=fn() { 0 },
    create_node=fn(_kind) {
      let id = next_id
      next_id += 1
      creates += 1
      props_map[id] = Map([])
      id
    },
    insert_before=fn(_p, _c, _b) { inserts += 1 },
    detach_node=fn(_n) { () },
    destroy_node=fn(n) {
      destroys += 1
      props_map.remove(n)
    },
    set_prop=fn(n, p) {
      prop_writes += 1
      match p {
        TestId(tid) => testid_map[tid] = n
        _ => ()
      }
      match props_map.get(n) {
        Some(m) => m[p.key()] = p
        None => ()
      }
    },
    set_listener=fn(_n, _l) { () },
    commit=fn() { commits += 1 },
  )

  let view_renders = Ref(0)
  let comp : @Ui.UiComp[Unit, Int32, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "HudNative",
    init=fn(ctx) { ctx.set(1) },
    update=fn(ctx, _) { ctx.set(ctx.model() + 1) },
    model_codec=@Ui.Codec::json(),
    view=fn(h, _m) {
      view_renders.val += 1
      @UiNative.vstack([
        @UiNative.bind_color(
          @UiNative.dyn_label(fn() { fps_sig.get() }, testid="hud-fps"),
          fn() { tone_sig.get() },
        ),
        @UiNative.dyn_progress(fn() { pct_sig.get() }, testid="hud-prog"),
        @UiNative.bind_disabled(
          @UiNative.button("Go", on_press=(), testid="hud-btn"),
          fn() { disabled_sig.get() },
        ),
        h.dyn_text(fn() { "raw:" + fps_sig.get() }),
      ])
    },
  )

  let root = @UiNativeReconciler.mount_native_root(host, comp, (), graph=g)
  assert_eq(view_renders.val, 1)
  assert_eq(commits, 1)
  let fps_id = testid_map.get("hud-fps").unwrap()
  let prog_id = testid_map.get("hud-prog").unwrap()
  let btn_id = testid_map.get("hud-btn").unwrap()
  assert_eq(props_map.get(fps_id).unwrap().get("text"), Some(Text("60fps")))
  assert_eq(
    props_map.get(prog_id).unwrap().get("num_value"),
    Some(NumValue(0.25)),
  )
  assert_eq(
    props_map.get(btn_id).unwrap().get("disabled"),
    Some(Disabled(false)),
  )

  // Drive 50 rapid signal updates bypassing VDOM completely!
  creates = 0
  destroys = 0
  inserts = 0
  prop_writes = 0
  commits = 0
  for i in 1..<=50 {
    ignore(fps_sig.set(i.to_string() + "fps"))
    ignore(pct_sig.set(i.to_double() / 50.0))
  }
  // Batch multiple property writes cleanly
  g.batch(fn() {
    ignore(tone_sig.set(@UiNative.ColorToken::Accent))
    ignore(disabled_sig.set(true))
  })

  assert_eq(view_renders.val, 1)
  assert_eq(creates, 0)
  assert_eq(destroys, 0)
  assert_eq(inserts, 0)
  assert_eq(props_map.get(fps_id).unwrap().get("text"), Some(Text("50fps")))
  assert_eq(
    props_map.get(fps_id).unwrap().get("color"),
    Some(Color(@UiNative.ColorToken::Accent)),
  )
  assert_eq(
    props_map.get(prog_id).unwrap().get("num_value"),
    Some(NumValue(1.0)),
  )
  assert_eq(
    props_map.get(btn_id).unwrap().get("disabled"),
    Some(Disabled(true)),
  )
  assert_true(prop_writes >= 102)
  assert_true(commits >= 50)

  // State snapshot hot-reload rebinds dynamic owners cleanly without leaking old observers
  let snap = root.export_state_json()
  root.reload_state_json(snap)
  assert_eq(view_renders.val, 2)
  ignore(fps_sig.set("120fps"))
  assert_eq(props_map.get(fps_id).unwrap().get("text"), Some(Text("120fps")))
  assert_eq(view_renders.val, 2)

  // Dispose reclaims every single reactive slot allocated on graph `g`
  root.dispose()
  assert_eq(g.topology().slots().0, base_slots)
}

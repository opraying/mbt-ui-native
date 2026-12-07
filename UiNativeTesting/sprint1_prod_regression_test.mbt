///|
/// Sprint 1 production regression tests (pure MoonBit, `native + js`):
/// 1. 1,000-row `virtual_scroll` continuous multi-stop scrolling, bounded O(window) live nodes,
///    zero out-of-bounds, keyed controlled-item state isolation, and scroll-takeover press/pan cancel.
/// 2. Visual-only fast path (`bind_opacity`, `bind_translate_x`, `bind_scale`, and `hover:*`)
///    with zero VDOM rebuilds, zero widget churn, and zero Taffy layout recomputation.
/// 3. Dynamic SafeArea continuous Portrait <-> Landscape rotation updating only affected `*-safe`
///    containers while leaving unaffected sibling frames untouched.

///|
priv struct ProdListModel {
  scroll_y : Double
  edits : Map[Int32, String]
  press_count : Int32
  press_in_count : Int32
  press_out_count : Int32
  pan_starts : Int32
  cancel_vels : Array[(Double, Double)]
}

///|
priv enum ProdListMsg {
  Scrolled(Double, Double)
  EditRow(Int32, String)
  RowPress
  RowPressIn
  RowPressOut
  PanStarted
  PanMoved
  PanCancelled(Double, Double)
}

///|
test "1000-row VirtualList continuous scrolling stays O(window), isolates keyed state, and cancels press/pan on scroll takeover" {
  let items : Array[Int32] = Array(capacity=1000)
  for i in 0..<1000 {
    items.push(i)
  }
  let observed_indices : Ref[Array[Int32]] = Ref([])
  let comp : @Ui.UiComp[Unit, ProdListModel, ProdListMsg, @Ui.NoEnv] = @Ui.UiComp::make(
    "ProdVirtualList1000",
    init=fn(ctx) {
      ctx.set({
        scroll_y: 0.0,
        edits: Map([]),
        press_count: 0,
        press_in_count: 0,
        press_out_count: 0,
        pan_starts: 0,
        cancel_vels: [],
      })
    },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        Scrolled(_x, y) => ctx.set({ ..m, scroll_y: y, })
        EditRow(idx, txt) => {
          let next_edits = m.edits.copy()
          next_edits[idx] = txt
          ctx.set({ ..m, edits: next_edits, })
        }
        RowPress => ctx.set({ ..m, press_count: m.press_count + 1, })
        RowPressIn => ctx.set({ ..m, press_in_count: m.press_in_count + 1, })
        RowPressOut => ctx.set({ ..m, press_out_count: m.press_out_count + 1, })
        PanStarted => ctx.set({ ..m, pan_starts: m.pan_starts + 1, })
        PanMoved => ctx.set(m)
        PanCancelled(vx, vy) => {
          let next_vels = m.cancel_vels.copy()
          next_vels.push((vx, vy))
          ctx.set({ ..m, cancel_vels: next_vels, })
        }
      }
    },
    view=fn(_ctx, m) {
      let batch : Array[Int32] = []
      let node = @UiNative.virtual_scroll(
        items~,
        item_height=fn(_i, _v) { 48.0 },
        scroll_y=m.scroll_y,
        viewport_height=480.0,
        overscan=144.0,
        on_scroll=fn(x, y) { ProdListMsg::Scrolled(x, y) },
        grow=true,
        testid="prod-vlist",
        render_item=fn(i, _v) {
          batch.push(i)
          let cur_val = m.edits.get(i).unwrap_or("seed-\{i}")
          @UiNative.pan(
            @UiNative.pressable(
              key="row-\{i}",
              height=48.0,
              on_press=RowPress,
              on_press_in=RowPressIn,
              on_press_out=RowPressOut,
              testid="prow-\{i}",
              [
                @UiNative.label("Row #\{i}", testid="plbl-\{i}"),
                @UiNative.text_field(
                  value=cur_val,
                  on_edit=fn(s) { EditRow(i, s) },
                  testid="pinput-\{i}",
                ),
                @UiNative.checkbox(
                  "",
                  checked=i % 5 == 0,
                  on_change=fn(_b) { RowPress },
                  testid="pchk-\{i}",
                ),
              ],
            )
            |> @UiNative.bind_class(fn() {
              "flex flex-row items-center gap-2 px-3 bg-white active:bg-blue-500"
            }),
            threshold=8.0,
            on_start=fn(_g) { Some(PanStarted) },
            on_move=fn(_g) { PanMoved },
            on_cancel=fn(g) { PanCancelled(g.vx, g.vy) },
          )
        },
      )
      observed_indices.val = batch
      node
    },
  )
  let (host, root) = @UiNativeTesting.mount_root(
    comp,
    (),
    viewport_w=800.0,
    viewport_h=480.0,
  )
  let vlist_id = host.node_by_testid("prod-vlist").unwrap()
  // Bounded O(window) live node count: at most ~16 visible/overscan rows * 4 nodes + spacers + scroll < 90 (far below 1000 rows * 4 = 4000!)
  assert_true(host.live_node_count() < 90)
  assert_true(observed_indices.val.length() > 0)
  for idx in observed_indices.val {
    assert_true(idx >= 0 && idx < 1000)
  }

  // Edit row 3 at the top before scrolling away
  let input3 = host.node_by_testid("pinput-3").unwrap()
  host.edit_text(input3, "edited-row-3")
  assert_eq(host.prop_of(input3, "value"), Some(Value("edited-row-3")))
  assert_eq(
    host.prop_of(host.node_by_testid("pinput-4").unwrap(), "value"),
    Some(Value("seed-4")),
  )

  // Continuous multi-stop scrolling across all 1,000 rows (including top/bottom overscroll bounce)
  let stops : Array[Double] = [
    0.0, 1200.0, 9600.0, 24000.0, 47520.0, 52000.0, -200.0, 24000.0, 0.0,
  ]
  for s_idx in 0..<stops.length() {
    let y = stops[s_idx]
    host.scroll_to(vlist_id, 0.0, y)
    assert_true(host.live_node_count() < 90)
    if y >= 0.0 && y <= 47520.0 {
      assert_true(observed_indices.val.length() > 0)
    }
    for idx in observed_indices.val {
      assert_true(idx >= 0 && idx < 1000)
    }
    // Edit row 502 on first visit to middle stop (y = 24000 -> row 500)
    if s_idx == 3 {
      let input502 = host.node_by_testid("pinput-502").unwrap()
      assert_eq(host.prop_of(input502, "value"), Some(Value("seed-502")))
      host.edit_text(input502, "edited-row-502")
      assert_eq(host.prop_of(input502, "value"), Some(Value("edited-row-502")))
      assert_eq(
        host.prop_of(host.node_by_testid("pinput-503").unwrap(), "value"),
        Some(Value("seed-503")),
      )
      assert_eq(
        host.prop_of(host.node_by_testid("pchk-500").unwrap(), "checked"),
        Some(Checked(true)),
      )
      assert_eq(
        host.prop_of(host.node_by_testid("pchk-501").unwrap(), "checked"),
        Some(Checked(false)),
      )
    }
    // Verify row 502 retained its edit on second visit to middle stop
    if s_idx == 7 {
      let input502 = host.node_by_testid("pinput-502").unwrap()
      assert_eq(host.prop_of(input502, "value"), Some(Value("edited-row-502")))
      assert_eq(
        host.prop_of(host.node_by_testid("pinput-503").unwrap(), "value"),
        Some(Value("seed-503")),
      )
    }
  }

  // Returned to y = 0: row 3 preserved edit, neighbors have zero cross-contamination
  let input3_back = host.node_by_testid("pinput-3").unwrap()
  assert_eq(host.prop_of(input3_back, "value"), Some(Value("edited-row-3")))
  assert_eq(
    host.prop_of(host.node_by_testid("pinput-2").unwrap(), "value"),
    Some(Value("seed-2")),
  )
  assert_eq(
    host.prop_of(host.node_by_testid("pinput-4").unwrap(), "value"),
    Some(Value("seed-4")),
  )

  // Scroll takeover during active press + high-velocity pan cancels both without fling or click
  let row2 = host.node_by_testid("prow-2").unwrap()
  let base_bg = host.visuals_of(row2).unwrap().view.background
  host.press_in(row2)
  assert_eq(root.model().press_in_count, 1)
  assert_true(host.visuals_of(row2).unwrap().view.background != base_bg)
  host.pointer_down(row2, 20.0, 10.0, time_ms=0.0)
  // Fast vertical swipe (dy = 32px in 8ms -> vy = 4000 px/s) claims pan and cancels active press
  host.pointer_move(row2, 20.0, 42.0, time_ms=8.0)
  assert_eq(root.model().pan_starts, 1)
  assert_eq(root.model().press_out_count, 1)
  assert_eq(host.visuals_of(row2).unwrap().view.background, base_bg)
  // Scroll container takes over mid-pan -> Pan(Cancel) emits with vx == 0.0, vy == 0.0
  host.scroll_to(vlist_id, 0.0, 240.0)
  assert_eq(root.model().cancel_vels.length(), 1)
  assert_eq(root.model().cancel_vels[0], (0.0, 0.0))
  assert_eq(root.model().press_count, 0)

  // Also verify direct scroll takeover cancelling an active press (before pan claims)
  let row6 = host.node_by_testid("prow-6").unwrap()
  let row6_base_bg = host.visuals_of(row6).unwrap().view.background
  host.press_in(row6)
  assert_true(host.visuals_of(row6).unwrap().view.background != row6_base_bg)
  host.scroll_to(vlist_id, 0.0, 288.0)
  assert_eq(root.model().press_out_count, 2)
  assert_eq(host.visuals_of(row6).unwrap().view.background, row6_base_bg)
  assert_eq(root.model().press_count, 0)

  root.dispose()
}

///|
test "Visual-only fast path (bind_opacity, bind_translate_x, bind_scale, hover) runs with 0 VDOM rebuilds and 0 Taffy layout passes" {
  let g = @Reactive.Graph::new()
  let op_sig = g.signal(1.0)
  let tx_sig = g.signal(0.0)
  let sc_sig = g.signal(1.0)
  let view_renders : Ref[Int32] = Ref(0)
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "VisualFastPathRegression",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _msg) { ctx.set(()) },
    view=fn(_ctx, _m) {
      view_renders.val += 1
      let anim_card = @UiNative.vstack(
          class="w-40 h-20 p-3 bg-white",
          testid="fp-anim-card",
          [@UiNative.label("Animated Card", testid="fp-anim-lbl")],
        )
        |> @UiNative.bind_opacity(fn() { op_sig.get() })
        |> @UiNative.bind_translate_x(fn() { tx_sig.get() })
        |> @UiNative.bind_scale(fn() { sc_sig.get() })
      @UiNative.vstack(class="p-4 gap-3", [
        @UiNative.label("Static Header Leaf", testid="fp-hdr-lbl"),
        anim_card,
        @UiNative.box(
          class="w-40 h-12 bg-white hover:bg-blue-500 hover:opacity-75 hover:scale-105",
          testid="fp-hover-card",
          [@UiNative.label("Hover Target", testid="fp-hover-lbl")],
        ),
      ])
    },
  )
  let host = @UiNativeTesting.MockNativeHost::new(
    viewport_w=800.0,
    viewport_h=600.0,
  )
  let root = @UiNativeReconciler.mount_root(host.host_ops(), comp, (), graph=g)
  let anim_id = host.node_by_testid("fp-anim-card").unwrap()
  let hover_id = host.node_by_testid("fp-hover-card").unwrap()
  let initial_layout_passes = root.layout_pass_count()
  assert_eq(view_renders.val, 1)
  assert_eq(initial_layout_passes, 1)

  let hover_base_bg = host.visuals_of(hover_id).unwrap().view.background
  host.reset_counters()

  // Drive 60 frames of continuous opacity, translate_x, and scale updates
  // via the zero-VDOM reactive fast path (no root.flush / VDOM reconcile needed)
  for frame in 1..<=60 {
    let t = frame.to_double() / 60.0
    g.batch(fn() {
      ignore(op_sig.set(1.0 - 0.75 * t))
      ignore(tx_sig.set(120.0 * t))
      ignore(sc_sig.set(1.0 - 0.15 * t))
    })
  }
  assert_true((host.opacity_of(anim_id) - 0.25).abs() < 1.0e-6)
  let (tx, _ty, sx, sy) = host.transform_of(anim_id)
  assert_true((tx - 120.0).abs() < 1.0e-6)
  assert_true((sx - 0.85).abs() < 1.0e-6)
  assert_true((sy - 0.85).abs() < 1.0e-6)

  // Toggle visual-only hover:* transitions on sibling card
  host.hover(hover_id, true)
  let hovered_vis = host.visuals_of(hover_id).unwrap()
  assert_true(hovered_vis.view.background != hover_base_bg)
  assert_true((hovered_vis.view.opacity - 0.75).abs() < 1.0e-6)
  assert_true((hovered_vis.view.transform.sx - 1.05).abs() < 1.0e-6)
  host.hover(hover_id, false)
  let unhovered_vis = host.visuals_of(hover_id).unwrap()
  assert_eq(unhovered_vis.view.background, hover_base_bg)
  assert_true((unhovered_vis.view.opacity - 1.0).abs() < 1.0e-6)
  assert_true((unhovered_vis.view.transform.sx - 1.0).abs() < 1.0e-6)

  // Strict zero-VDOM, zero-allocation, and zero-Taffy-layout invariants
  assert_eq(view_renders.val, 1)
  assert_eq(host.created_count(), 0)
  assert_eq(host.destroyed_count(), 0)
  assert_eq(root.layout_pass_count(), initial_layout_passes)
  assert_eq(host.measure_count(), 0)
  assert_eq(host.set_frame_count(), 0)

  root.dispose()
}

///|
test "Dynamic SafeArea Portrait <-> Landscape rotation updates *-safe containers while unaffected sibling frames stay untouched" {
  let portrait = @UiNative.Insets::make(
    top=59.0,
    right=0.0,
    bottom=34.0,
    left=0.0,
  )
  let landscape_left = @UiNative.Insets::make(
    top=0.0,
    right=12.0,
    bottom=21.0,
    left=59.0,
  )
  let landscape_right = @UiNative.Insets::make(
    top=0.0,
    right=59.0,
    bottom=21.0,
    left=12.0,
  )
  let desktop_zero = @UiNative.Insets::zero()
  let hub = @UiNative.DeviceHub::new(initial={
    ..@UiNative.DeviceState::default(),
    safe_area: portrait,
  })
  let view_renders : Ref[Int32] = Ref(0)
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "DynamicSafeAreaRotation",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _msg) { ctx.set(()) },
    view=fn(_ctx, _m) {
      view_renders.val += 1
      @UiNative.zstack(grow=true, [
        @UiNative.vstack(class="items-start", [
          @UiNative.box(
            class="pt-safe px-safe pb-safe",
            testid="rot-safe-shell",
            [@UiNative.box(class="w-20 h-6", testid="rot-safe-inner", [])],
          ),
          @UiNative.box(class="p-2 p-safe", testid="rot-safe-all", [
            @UiNative.box(class="w-20 h-6", testid="rot-safe-all-inner", []),
          ]),
          @UiNative.box(class="ps-safe", testid="rot-safe-start", [
            @UiNative.box(class="w-20 h-6", testid="rot-safe-start-inner", []),
          ]),
          @UiNative.box(class="pe-safe", testid="rot-safe-end", [
            @UiNative.box(class="w-20 h-6", testid="rot-safe-end-inner", []),
          ]),
        ]),
        // Unaffected sibling floating card anchored at (0, 0) with fixed size and no *-safe classes
        @UiNative.box(class="w-40 h-12 bg-white", testid="rot-fixed-hud", [
          @UiNative.box(class="w-10 h-4", testid="rot-fixed-hud-dot", []),
        ]),
      ])
    },
  )
  let host = @UiNativeTesting.MockNativeHost::new(
    viewport_w=844.0,
    viewport_h=390.0,
  )
  let root = @UiNativeReconciler.mount_root(
    host.host_ops(),
    comp,
    (),
    device=hub,
  )
  let shell_id = host.node_by_testid("rot-safe-shell").unwrap()
  let inner_id = host.node_by_testid("rot-safe-inner").unwrap()
  let all_inner_id = host.node_by_testid("rot-safe-all-inner").unwrap()
  let start_id = host.node_by_testid("rot-safe-start").unwrap()
  let end_id = host.node_by_testid("rot-safe-end").unwrap()
  let hud_id = host.node_by_testid("rot-fixed-hud").unwrap()
  let hud_dot_id = host.node_by_testid("rot-fixed-hud-dot").unwrap()

  // Initial Portrait (top=59, bottom=34)
  assert_eq(root.frame_of(inner_id).unwrap().x, 0.0)
  assert_eq(root.frame_of(inner_id).unwrap().y, 59.0)
  assert_eq(root.frame_of(shell_id).unwrap().h, 59.0 + 24.0 + 34.0)
  let hud_initial = root.frame_of(hud_id).unwrap()
  let hud_dot_initial = root.frame_of(hud_dot_id).unwrap()

  host.reset_counters()

  // 1. Rotate to Landscape-Left Dynamic Island (top=0, right=12, bottom=21, left=59)
  hub.set_safe_area(landscape_left)
  assert_eq(root.frame_of(inner_id).unwrap().x, 59.0)
  assert_eq(root.frame_of(inner_id).unwrap().y, 0.0)
  assert_eq(root.frame_of(shell_id).unwrap().w, 59.0 + 80.0 + 12.0)
  assert_eq(root.frame_of(shell_id).unwrap().h, 24.0 + 21.0)
  assert_eq(root.frame_of(all_inner_id).unwrap().x, 8.0 + 59.0)
  assert_eq(root.frame_of(all_inner_id).unwrap().y, 8.0)
  assert_eq(root.frame_of(start_id).unwrap().w, 80.0 + 59.0)
  assert_eq(root.frame_of(end_id).unwrap().w, 80.0 + 12.0)

  // 2. Rotate to Landscape-Right Dynamic Island (top=0, right=59, bottom=21, left=12)
  hub.set_safe_area(landscape_right)
  assert_eq(root.frame_of(inner_id).unwrap().x, 12.0)
  assert_eq(root.frame_of(inner_id).unwrap().y, 0.0)
  assert_eq(root.frame_of(shell_id).unwrap().w, 12.0 + 80.0 + 59.0)
  assert_eq(root.frame_of(all_inner_id).unwrap().x, 8.0 + 12.0)
  assert_eq(root.frame_of(start_id).unwrap().w, 80.0 + 12.0)
  assert_eq(root.frame_of(end_id).unwrap().w, 80.0 + 59.0)

  // 3. Rotate back to Portrait (top=59, right=0, bottom=34, left=0)
  hub.set_safe_area(portrait)
  assert_eq(root.frame_of(inner_id).unwrap().x, 0.0)
  assert_eq(root.frame_of(inner_id).unwrap().y, 59.0)
  assert_eq(root.frame_of(shell_id).unwrap().h, 59.0 + 24.0 + 34.0)

  // 4. Desktop zero insets (0, 0, 0, 0)
  hub.set_safe_area(desktop_zero)
  assert_eq(root.frame_of(inner_id).unwrap().x, 0.0)
  assert_eq(root.frame_of(inner_id).unwrap().y, 0.0)
  assert_eq(root.frame_of(shell_id).unwrap().w, 80.0)
  assert_eq(root.frame_of(shell_id).unwrap().h, 24.0)

  // Pure DeviceHub -> FabricStyle -> LayoutEngine updates with zero VDOM rebuilds,
  // and unaffected sibling frames never received redundant set_frame writes!
  assert_eq(view_renders.val, 1)
  assert_true(host.frame_updates_of(inner_id) >= 4)
  assert_eq(root.frame_of(hud_id).unwrap(), hud_initial)
  assert_eq(root.frame_of(hud_dot_id).unwrap(), hud_dot_initial)
  assert_eq(host.frame_updates_of(hud_id), 0)
  assert_eq(host.frame_updates_of(hud_dot_id), 0)

  root.dispose()
}

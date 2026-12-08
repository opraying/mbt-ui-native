///|
priv struct UIKitDemoModel {
  expanded : Bool
  show_banner : Bool
}

///|
priv enum UIKitDemoMsg {
  ToggleExpand
  ToggleBanner
}

///|
fn uikit_demo_app() -> @Ui.UiComp[Unit, UIKitDemoModel, UIKitDemoMsg, @Ui.NoEnv] {
  @UiNative.component(
    "UIKitMotionE2E",
    init=fn(ctx) { ctx.set({ expanded: false, show_banner: false, }) },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        ToggleExpand => ctx.set({ ..m, expanded: !m.expanded, })
        ToggleBanner => ctx.set({ ..m, show_banner: !m.show_banner, })
      }
    },
    view=fn(_ctx, m) {
      let tr = @UiNative.anim_timing(duration_ms=200.0, easing=EaseOut)
      let card = @UiNative.with_motion(
        @UiNative.box(
          class=if m.expanded {
            "bg-blue-500 rounded-xl opacity-100 p-4"
          } else {
            "bg-slate-700 rounded-md opacity-80 p-2"
          },
          key="uikit-flip-card",
          testid="uikit-flip-card",
          [
            @UiNative.vstack(height=if m.expanded { 96.0 } else { 40.0 }, [
              @UiNative.label("Card"),
            ]),
          ],
        ),
        tr,
        layout=true,
      )
      let kids : Array[@Ui.ViewNode[UIKitDemoMsg, @Ui.NoEnv]] = [card]
      if m.show_banner {
        kids.push(
          @UiNative.with_presence(
            @UiNative.box(
              class="bg-emerald-600 rounded-lg p-2",
              key="uikit-banner",
              testid="uikit-banner",
              [@UiNative.label("Banner")],
            ),
            enter=Pop(scale=0.88),
            exit=Fade,
            transition=@UiNative.anim_timing(duration_ms=120.0, easing=Linear),
          ),
        )
      }
      @UiNative.vstack(spacing=10.0, padding=@UiNative.Insets::all(12.0), kids)
    },
  )
}

///|
test "UIKitMotion delegates FLIP (centered anchor), visuals, presence enter, and centered presentation_frame" {
  let host = @UiNativeTesting.MockNativeHost::new(
    viewport_w=393.0,
    viewport_h=852.0,
  )
  let layers : Map[Int32, @QuartzCore.CALayer] = Map([])
  let um = @UiMotionUIKit.UIKitMotion::new(fn(id, _ch) {
    match layers.get(id) {
      Some(l) => Some(l)
      None => {
        let l = @QuartzCore.CALayer::new()
        l.set_anchor_point(@CoreFoundation.CGPoint::new(0.5, 0.5))
        match host.frame_of(id) {
          Some(r) => {
            l.set_bounds(@CoreFoundation.CGRect::new(0.0, 0.0, r.w, r.h))
            l.set_position(
              @CoreFoundation.CGPoint::new(r.x + r.w * 0.5, r.y + r.h * 0.5),
            )
          }
          None => ()
        }
        layers[id] = l
        Some(l)
      }
    }
  })
  let base = host.host_ops()
  let ops = @UiNativeReconciler.HostOps::make(
    root_node=base.root_node,
    create_node=base.create_node,
    insert_before=base.insert_before,
    detach_node=base.detach_node,
    destroy_node=base.destroy_node,
    set_prop=base.set_prop,
    set_listener=base.set_listener,
    run_host_effect=base.run_host_effect,
    set_window_title=base.set_window_title,
    commit=base.commit,
    engine_layout=base.engine_layout,
    viewport_size=base.viewport_size,
    titlebar_safe_insets=base.titlebar_safe_insets,
    measure_leaf=base.measure_leaf,
    set_frame=fn(id, x, y, w, h) {
      (base.set_frame)(id, x, y, w, h)
      if layers.get(id) is Some(l) {
        l.set_bounds(@CoreFoundation.CGRect::new(0.0, 0.0, w, h))
        l.set_position(@CoreFoundation.CGPoint::new(x + w * 0.5, y + h * 0.5))
      }
    },
    set_scroll_content_size=base.set_scroll_content_size,
    set_scroll_offset=base.set_scroll_offset,
    bring_to_front=base.bring_to_front,
    set_popover_frame=base.set_popover_frame,
    apply_visuals=base.apply_visuals,
    apply_layout=base.apply_layout,
    set_tracked_states=base.set_tracked_states,
    custom_views=base.custom_views,
    motion=um.motion_ops(),
  )
  let root = @UiNativeReconciler.mount_root(ops, uikit_demo_app(), ())
  root.flush()
  root.relayout()
  assert_false(root.has_active_animations())

  // 1. Expand card -> centered-anchor FLIP + visual transitions
  root.send(ToggleExpand)
  root.flush()
  root.relayout()
  assert_false(root.has_active_animations())
  let st1 = um.stats()
  assert_true(st1.frame_anims > 0, msg="expected frame_anims > 0, got \{st1}")
  assert_true(st1.visual_anims > 0, msg="expected visual_anims > 0, got \{st1}")

  // Verify presentation_frame converts centered position back to top-left (x, y, w, h)
  let card_id = host.node_by_testid("uikit-flip-card").unwrap()
  let expected = host.frame_of(card_id).unwrap()
  let got = (um.motion_ops().presentation_frame)(card_id).unwrap()
  assert_true(
    (got.x - expected.x).abs() < 0.01,
    msg="x: \{got.x} vs \{expected.x}",
  )
  assert_true(
    (got.y - expected.y).abs() < 0.01,
    msg="y: \{got.y} vs \{expected.y}",
  )
  assert_true(
    (got.w - expected.w).abs() < 0.01,
    msg="w: \{got.w} vs \{expected.w}",
  )
  assert_true(
    (got.h - expected.h).abs() < 0.01,
    msg="h: \{got.h} vs \{expected.h}",
  )

  // 2. Presence enter
  root.send(ToggleBanner)
  root.flush()
  root.relayout()
  assert_false(root.has_active_animations())
  assert_true(um.stats().enter_anims > 0)
}

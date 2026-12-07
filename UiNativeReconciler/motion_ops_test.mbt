///|
priv struct MotionSpecModel {
  tab : Int32
  badge : Bool
  shifted : Bool
}

///|
test "MotionOps delegation: visual, frame, matched_geometry & retire bypass main-thread advance_frame" {
  let mut next_id : Int32 = 1
  let mut destroys : Int32 = 0
  let anim_frames : Ref[Int32] = { val: 0, }
  let anim_visuals : Ref[Int32] = { val: 0, }
  let enters : Ref[Int32] = { val: 0, }
  let retires : Ref[Int32] = { val: 0, }
  let retire_cbs : Array[() -> Unit] = []
  let frames_map : Map[Int32, @Taffy.Rect] = Map([])

  let motion : @UiNativeReconciler.MotionOps[Int32] = @UiNativeReconciler.MotionOps::make(
    animate_frame=fn(id, _from, to, _tr) {
      anim_frames.val += 1
      frames_map[id] = to
    },
    animate_visuals=fn(_id, _prev, _next, _patch, _tr) { anim_visuals.val += 1 },
    animate_presence_enter=fn(_id, _fx, _tr) { enters.val += 1 },
    retire_node=fn(_id, _fx, _tr, done) {
      retires.val += 1
      retire_cbs.push(done)
      true
    },
    presentation_frame=fn(id) { frames_map.get(id) },
  )

  let host : @UiNativeReconciler.HostOps[Int32] = @UiNativeReconciler.HostOps::make(
    root_node=fn() { 0 },
    create_node=fn(_kind) {
      let id = next_id
      next_id += 1
      id
    },
    insert_before=fn(_parent, _child, _before) { () },
    detach_node=fn(_id) { () },
    destroy_node=fn(_id) { destroys += 1 },
    set_prop=fn(_id, _prop) { () },
    set_listener=fn(_id, _cb) { () },
    engine_layout=true,
    set_frame=fn(id, x, y, w, h) {
      frames_map[id] = @Taffy.Rect::new(x~, y~, w~, h~)
    },
    motion~,
  )

  let comp : @Ui.UiComp[Unit, MotionSpecModel, String, @Ui.NoEnv] = @Ui.UiComp::make(
    "MotionDelegationSpec",
    init=fn(ctx) { ctx.set({ tab: 0, badge: true, shifted: false, }) },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        "tab1" => ctx.set({ ..m, tab: 1, })
        "hide" => ctx.set({ ..m, badge: false, })
        "shift" => ctx.set({ ..m, shifted: !m.shifted, })
        _ => ctx.set(m)
      }
    },
    view=fn(_ctx, m) {
      let card = @UiNative.box(
        class=if m.shifted {
          "w-[160px] h-[40px] bg-blue-500 transition-colors duration-200"
        } else {
          "w-[100px] h-[40px] bg-slate-500 transition-colors duration-200"
        },
        testid="card",
        [],
      )
      let tab0_kids : Array[@Ui.ViewNode[String, @Ui.NoEnv]] = if m.tab == 0 {
        [
          @UiNative.with_matched_geometry(
            @UiNative.box(class="w-[60px] h-[24px]", key="p0", testid="pill0", []),
            "tab-pill",
          ),
        ]
      } else {
        []
      }
      let tab1_kids : Array[@Ui.ViewNode[String, @Ui.NoEnv]] = if m.tab == 1 {
        [
          @UiNative.with_matched_geometry(
            @UiNative.box(class="w-[60px] h-[24px]", key="p1", testid="pill1", []),
            "tab-pill",
          ),
        ]
      } else {
        []
      }
      let root_kids : Array[@Ui.ViewNode[String, @Ui.NoEnv]] = [
        card,
        @UiNative.hstack(spacing=40.0, [
          @UiNative.vstack(width=80.0, tab0_kids),
          @UiNative.vstack(width=80.0, tab1_kids),
        ]),
      ]
      if m.badge {
        root_kids.push(
          @UiNative.with_presence(
            @UiNative.box(
              class="w-[32px] h-[20px]",
              key="badge",
              testid="badge",
              [],
            ),
            enter=Pop(scale=0.8),
            exit=Fade,
          ),
        )
      }
      @UiNative.vstack(spacing=12.0, root_kids)
    },
  )

  let root = @UiNativeReconciler.mount_root(host, comp, ())
  // Initial mount triggers badge presence enter, zero active main-thread animations
  assert_eq(enters.val, 1)
  assert_false(root.has_active_animations())

  // Transaction animation + Tailwind transition-colors: delegated to MotionOps, 0 main-thread anims
  @UiNative.with_animation(
    @UiNative.anim_timing(duration_ms=200.0, easing=EaseOut),
    fn() {
      root.send("shift")
      root.flush()
    },
  )
  assert_true(anim_visuals.val >= 1)
  assert_true(anim_frames.val >= 1)
  assert_false(root.has_active_animations())

  // Shared element matched_geometry: pill1 slides from pill0's presentation frame
  let frames_before_tab = anim_frames.val
  root.send("tab1")
  root.flush()
  assert_true(anim_frames.val > frames_before_tab)
  assert_false(root.has_active_animations())

  // Retire exit: logical node unmounts, physical destroy_node waits until completion callback fires
  let destroys_before_hide = destroys
  root.send("hide")
  root.flush()
  assert_eq(retires.val, 1)
  assert_eq(retire_cbs.length(), 1)
  assert_eq(destroys, destroys_before_hide)
  for cb in retire_cbs {
    cb()
  }
  assert_true(destroys > destroys_before_hide)
  root.dispose()
}

///|
test "AnimTransition and PresenceEffect wire codecs round-trip" {
  let t1 = @UiNative.anim_timing(
    duration_ms=220.0,
    easing=CubicBezier(0.2, 0.8, 0.2, 1.0),
    delay_ms=15.0,
  )
  assert_eq(@UiNative.AnimTransition::decode(t1.encode()), Some(t1))
  let t2 = @UiNative.anim_spring(
    stiffness=438.6,
    damping=35.6,
    mass=1.0,
    velocity=2.5,
  )
  assert_eq(@UiNative.AnimTransition::decode(t2.encode()), Some(t2))
  assert_eq(
    @UiNative.AnimTransition::decode(@UiNative.anim_immediate().encode()),
    Some(@UiNative.Immediate),
  )
  for
    fx in [
      @UiNative.PresenceEffect::None,
      Fade,
      Grow(scale=0.9),
      Pop(scale=0.85),
      Slide(dx=0.0, dy=12.0),
    ] {
    assert_eq(@UiNative.PresenceEffect::decode(fx.encode()), Some(fx))
  }
}

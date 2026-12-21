///|
/// Regression tests for `B-P1-14`: AppKit implementations of the 6 extended
/// `UiNativeSystem` OS controls (`text_area`, `radio`, `stepper`, `date_picker`,
/// `color_well`, `glass_view`) with auto-registration, real AppKit views, IME
/// safety, and non-zero intrinsic `measure_leaf`. The views themselves live in
/// `opraying/ui-host` `HostAppKit.register_system_views` (since 0.13.4).

///|
priv struct ExtAppKitModel {
  text : String
  selected : Bool
  step_val : Double
  date_ms : Double
  color_hex : String
}

///|
priv enum ExtAppKitMsg {
  EditedText(String)
  PickedRadio
  Stepped(Double)
  PickedDate(Double)
  PickedColor(String)
}

///|
test "B-P1-14: UiAppKit backs all 6 UiNativeSystem extended controls with real AppKit views and non-zero intrinsic measure" {
  let send : Ref[(ExtAppKitMsg) -> Unit] = Ref(fn(_) { () })
  let comp : @Ui.UiComp[Unit, ExtAppKitModel, ExtAppKitMsg, @Ui.NoEnv] = @Ui.UiComp::make(
    "AppKitExtendedControls",
    init=fn(ctx) {
      ctx.set({
        text: "Hello AppKit",
        selected: true,
        step_val: 150.0,
        date_ms: 1700000000000.0,
        color_hex: "#ff0000",
      })
    },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        EditedText(s) => ctx.set({ ..m, text: s, })
        PickedRadio => ctx.set({ ..m, selected: !m.selected, })
        Stepped(v) => ctx.set({ ..m, step_val: v, })
        PickedDate(ms) => ctx.set({ ..m, date_ms: ms, })
        PickedColor(hex) => ctx.set({ ..m, color_hex: hex, })
      }
    },
    view=fn(_ctx, m) {
      @UiNative.vstack(align=Start, spacing=6.0, [
        @UiKitSystem.text_area(
          value=@Ui.Bind::of(m.text, fn(s) { (send.val)(EditedText(s)) }),
          placeholder="Notes",
          testid="ext-text_area",
        ),
        @UiKitSystem.radio(
          "Option A",
          selected=@Ui.Bind::of(m.selected, fn(_) { (send.val)(PickedRadio) }),
          testid="ext-radio",
        ),
        @UiKitSystem.stepper(
          value=@Ui.Bind::of(m.step_val, fn(v) { (send.val)(Stepped(v)) }),
          min=100.0,
          max=200.0,
          step=5.0,
          testid="ext-stepper",
        ),
        @UiKitSystem.date_picker(
          epoch_ms=@Ui.Bind::of(m.date_ms, fn(ms) {
            (send.val)(PickedDate(ms))
          }),
          mode=DateAndTime,
          testid="ext-date_picker",
        ),
        @UiKitSystem.color_well(
          hex=@Ui.Bind::of(m.color_hex, fn(hex) {
            (send.val)(PickedColor(hex))
          }),
          testid="ext-color_well",
        ),
        @UiKitSystem.glass_view(testid="ext-glass_empty"),
        @UiKitSystem.glass_view(
          material="sidebar",
          corner_radius=12.0,
          testid="ext-glass_with_child",
          children=[@UiNative.label("Inside Glass", testid="ext-glass-lbl")],
        ),
      ])
    },
  )

  let surface = @UiAppKit.AppKitSurface::new_headless(width=500.0, height=520.0)
  // Verify all 6 extended views are auto-registered on surface creation
  let ops = surface.host_ops()
  for
    name in [
      "text_area", "radio", "stepper", "date_picker", "color_well", "glass_view",
    ] {
    assert_true(ops.custom_views.contains(name))
  }

  let root = @UiNativeReconciler.mount_root_host(surface.host_ops(), comp, (), setup_session=fn(
    sess,
  ) {
    @UiAppKit.register_default_plugins(surface, sess)
  })
  send.val = fn(msg) { root.send(msg) }
  root.relayout()

  // 1. Every single one of the 6 controls (including empty glass_view) must measure non-zero!
  for
    tid in [
      "ext-text_area", "ext-radio", "ext-stepper", "ext-date_picker", "ext-color_well",
      "ext-glass_empty", "ext-glass_with_child",
    ] {
    let frame = surface.frame_by_testid(tid).unwrap()
    assert_true(frame.w > 0.0 && frame.h > 0.0)
  }

  // 2. text_area: real NSScrollView + NSTextView with IME has_marked_text safety
  let ta_id = surface.node_by_testid("ext-text_area").unwrap()
  let ta_sv = @AppKit.NSScrollView::from_object(
    surface.view_of(ta_id).unwrap().as_object(),
  )
  let doc_view = ta_sv.document_view().unwrap()
  let tv = @AppKit.NSTextView::from_object(doc_view.as_object())
  assert_false(tv.has_marked_text())
  assert_eq(tv.as_nstext().string(), "Hello AppKit")

  // 3. radio: real NSButton(radio) with title & checked state, and click dispatches PickedRadio
  let radio_id = surface.node_by_testid("ext-radio").unwrap()
  let radio_btn = @AppKit.NSButton::from_object(
    surface.view_of(radio_id).unwrap().as_object(),
  )
  assert_eq(radio_btn.title(), "Option A")
  assert_eq(radio_btn.state(), 1L)
  radio_btn.as_nscontrol().perform_click()
  assert_eq(root.model().selected, false)
  assert_eq(radio_btn.state(), 0L)

  // 4. stepper: real NSStepper with out-of-default-range value (150 in [100, 200])
  //    preserved even though UiNativeSystem::stepper emits num_value before min/max
  let stepper_id = surface.node_by_testid("ext-stepper").unwrap()
  let stepper = @AppKit.NSStepper::from_object(
    surface.view_of(stepper_id).unwrap().as_object(),
  )
  assert_eq(stepper.min_value(), 100.0)
  assert_eq(stepper.max_value(), 200.0)
  assert_eq(stepper.increment(), 5.0)
  assert_eq(stepper.as_nscontrol().double_value(), 150.0)

  // 5. date_picker: real NSDatePicker synced to epoch_ms
  let dp_id = surface.node_by_testid("ext-date_picker").unwrap()
  let dp = @AppKit.NSDatePicker::from_object(
    surface.view_of(dp_id).unwrap().as_object(),
  )
  assert_true(
    (dp.date_value().time_interval_since1970() * 1000.0 - 1700000000000.0).abs() <
    1.0,
  )

  // 6. color_well: real NSColorWell synced to #ff0000
  let cw_id = surface.node_by_testid("ext-color_well").unwrap()
  let cw = @AppKit.NSColorWell::from_object(
    surface.view_of(cw_id).unwrap().as_object(),
  )
  let srgb = cw
    .color()
    .color_using_color_space(@AppKit.NSColorSpace::s_rgb_color_space())
    .unwrap()
  assert_true(srgb.red_component() > 0.99)
  assert_true(srgb.green_component() < 0.01)
  assert_true(srgb.blue_component() < 0.01)

  // 7. glass_view: hosts backdrop subview + lays out children cleanly
  let gl_id = surface.node_by_testid("ext-glass_with_child").unwrap()
  let gl_view = surface.view_of(gl_id).unwrap()
  assert_true(gl_view.subviews().count() >= 2UL)
  let lbl_frame = surface.frame_by_testid("ext-glass-lbl").unwrap()
  assert_true(lbl_frame.w > 0.0 && lbl_frame.h > 0.0)

  // 8. Re-registering extended views / default plugins after mount must reuse
  //    surface specs without clobbering live view state maps!
  @UiAppKit.register_system_extended_views(surface, root.session())
  @UiAppKit.register_default_plugins(surface, root.session())
  root.send(EditedText("After Re-Register"))
  root.flush()
  assert_eq(tv.as_nstext().string(), "After Re-Register")
  root.send(Stepped(175.0))
  root.flush()
  assert_eq(stepper.as_nscontrol().double_value(), 175.0)
  radio_btn.as_nscontrol().perform_click()
  root.flush()
  assert_eq(root.model().selected, true)
  assert_eq(radio_btn.state(), 1L)

  root.dispose()
  surface.close()
}

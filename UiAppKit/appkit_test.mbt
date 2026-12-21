///|
/// Native AppKit E2E tests verifying widget creation across all 21 NativeKinds,
/// controlled-widget guards, host effects, E2E testid helpers, snapshot_json,
/// and TCC-free Retina PNG capture.

///|
priv struct DemoModel {
  clicks : Int32
  query : String
  submitted : String
  checked : Bool
  switched : Bool
  tab : String
  menu_choice : String
  slider_val : Double
  popover_open : Bool
  dismiss_count : Int32
  focus_ok : Bool
  blur_ok : Bool
}

///|
priv enum DemoMsg {
  ClickBtn
  ClickRow
  EditQuery(String)
  SubmitQuery(String)
  ToggleCheck(Bool)
  ToggleSwitch(Bool)
  SelectTab(String)
  PickMenu(String)
  ChangeSlider(Double)
  TogglePopover
  DismissPopover
  FocusInput
  BlurInput
  FocusDone(Bool)
  BlurDone(Bool)
  CopyNote
  UpdateTitle(String)
}

///|
fn demo_comp(
  input_ref : @Ui.ElemRef[Unit],
) -> @Ui.UiComp[Unit, DemoModel, DemoMsg, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "AppKitDemo",
    init=fn(ctx) {
      ctx.set({
        clicks: 0,
        query: "init",
        submitted: "",
        checked: false,
        switched: true,
        tab: "all",
        menu_choice: "",
        slider_val: 0.25,
        popover_open: false,
        dismiss_count: 0,
        focus_ok: false,
        blur_ok: false,
      })
    },
    update=fn(ctx, msg) {
      let model = ctx.model()
      match msg {
        ClickBtn => ctx.set({ ..model, clicks: model.clicks + 1, })
        ClickRow => ctx.set({ ..model, clicks: model.clicks + 10, })
        EditQuery(s) =>
          // Controlled guard test: reject edits containing "BLOCK"
          if s.contains("BLOCK") {
            ctx.set(model)
          } else {
            ctx.set({ ..model, query: s, })
          }
        SubmitQuery(s) => ctx.set({ ..model, submitted: s, })
        ToggleCheck(b) => ctx.set({ ..model, checked: b, })
        ToggleSwitch(b) => ctx.set({ ..model, switched: b, })
        SelectTab(id) => ctx.set({ ..model, tab: id, })
        PickMenu(id) => ctx.set({ ..model, menu_choice: id, })
        ChangeSlider(v) => ctx.set({ ..model, slider_val: v, })
        TogglePopover =>
          ctx.set({ ..model, popover_open: !model.popover_open, })
        DismissPopover =>
          ctx.set({
            ..model,
            popover_open: false,
            dismiss_count: model.dismiss_count + 1,
          })
        FocusInput =>
          ctx.run_one(
            @UiNative.focus(input_ref, on_done=fn(ok) { FocusDone(ok) }),
          )
        BlurInput =>
          ctx.run_one(
            @UiNative.blur(input_ref, on_done=fn(ok) { BlurDone(ok) }),
          )
        FocusDone(ok) => ctx.set({ ..model, focus_ok: ok, })
        BlurDone(ok) => ctx.set({ ..model, blur_ok: ok, })
        CopyNote => ctx.run_one(@UiNative.copy_clipboard("copied-from-appkit"))
        UpdateTitle(t) => ctx.run_one(@UiNative.set_window_title(t))
      }
    },
    view=fn(_ctx, model) {
      @UiNative.vstack(
        spacing=10.0,
        padding=@UiNative.Insets::all(16.0),
        surface=@UiNative.SurfaceToken::Window,
        testid="root-vstack",
        [
          @UiNative.hstack(
            spacing=8.0,
            surface=@UiNative.SurfaceToken::Toolbar,
            padding=@UiNative.Insets::xy(10.0, 6.0),
            corner_radius=8.0,
            border=true,
            testid="toolbar",
            [
              @UiNative.icon(
                "sparkles",
                size=16.0,
                color=@UiNative.ColorToken::Accent,
                testid="hdr-icon",
              ),
              @UiNative.label(
                "Clicks: \{model.clicks}",
                role=@UiNative.TextRole::HeroTitle,
                color=@UiNative.ColorToken::Primary,
                testid="hdr-title",
              ),
              @UiNative.label(
                "badge",
                role=@UiNative.TextRole::Caption,
                surface=@UiNative.SurfaceToken::SubtleCard,
                padding=@UiNative.Insets::xy(8.0, 2.0),
                corner_radius=6.0,
                testid="hdr-badge",
              ),
              @UiNative.spacer(),
              @UiNative.segmented(
                [("all", "All"), ("open", "Open"), ("done", "Done")],
                selected=model.tab,
                on_change=fn(id) { SelectTab(id) },
                testid="seg-filter",
              ),
              @UiNative.menu_button(
                "Actions",
                [("export", "Export"), ("archive", "Archive")],
                on_select=fn(id) { PickMenu(id) },
                symbol="ellipsis.circle",
                variant="toolbar",
                testid="menu-actions",
              ),
              @UiNative.popover(
                open=model.popover_open,
                on_toggle=TogglePopover,
                on_dismiss=DismissPopover,
                title="Info",
                symbol="info.circle",
                variant="plain",
                anchor_width=64.0,
                width=240.0,
                height=120.0,
                testid="pop-info",
                [
                  @UiNative.label(
                    "Popover Body",
                    role=@UiNative.TextRole::Body,
                    testid="pop-body",
                  ),
                ],
              ),
            ],
          ),
          @UiNative.divider(testid="div-h"),
          @UiNative.hstack(spacing=12.0, fill_cross=true, grow=true, [
            @UiNative.scroll(
              spacing=6.0,
              padding=@UiNative.Insets::all(8.0),
              width=220.0,
              surface=@UiNative.SurfaceToken::Sidebar,
              corner_radius=8.0,
              testid="sidebar-scroll",
              [
                @UiNative.row_button(
                  on_press=ClickRow,
                  selected=true,
                  padding=@UiNative.Insets::xy(10.0, 6.0),
                  corner_radius=6.0,
                  testid="row-first",
                  [
                    @UiNative.label(
                      "First Row",
                      role=@UiNative.TextRole::Body,
                      weight=@UiNative.FontWeight::Medium,
                    ),
                  ],
                ),
                @UiNative.checkbox(
                  "Enable feature",
                  checked=model.checked,
                  on_change=fn(b) { ToggleCheck(b) },
                  testid="chk-feature",
                ),
                @UiNative.switch(
                  checked=model.switched,
                  on_change=fn(b) { ToggleSwitch(b) },
                  title="Live sync",
                  testid="sw-sync",
                ),
              ],
            ),
            @UiNative.divider(vertical=true, testid="div-v"),
            @UiNative.zstack(
              grow=true,
              padding=@UiNative.Insets::all(12.0),
              surface=@UiNative.SurfaceToken::Card,
              corner_radius=10.0,
              border=true,
              testid="main-card",
              [
                @UiNative.vstack(spacing=8.0, [
                  @UiNative.paragraph(
                    "Pure MoonBit AppKit host rendering without JavaScriptCore.",
                    role=@UiNative.TextRole::Body,
                    selectable=true,
                    testid="para-desc",
                  ),
                  @UiNative.search_field(
                    value=model.query,
                    on_edit=fn(s) { EditQuery(s) },
                    on_submit=fn(s) { SubmitQuery(s) },
                    placeholder="Search...",
                    testid="search-box",
                  ),
                  @UiNative.text_field(
                    value=model.query,
                    on_edit=fn(s) { EditQuery(s) },
                    on_submit=fn(s) { SubmitQuery(s) },
                    placeholder="Notes...",
                    ref_=input_ref,
                    testid="text-input",
                  ),
                  @UiNative.slider(
                    value=model.slider_val,
                    on_change=fn(v) { ChangeSlider(v) },
                    min=0.0,
                    max=1.0,
                    step=0.25,
                    width=200.0,
                    testid="slider-zoom",
                  ),
                  @UiNative.progress(
                    value=model.slider_val,
                    min=0.0,
                    max=1.0,
                    indeterminate=false,
                    width=200.0,
                    testid="prog-zoom",
                  ),
                  @UiNative.button(
                    "Increment",
                    on_press=ClickBtn,
                    symbol="plus",
                    variant="accent",
                    tooltip="Add one",
                    testid="btn-inc",
                  ),
                ]),
              ],
            ),
          ]),
        ],
      )
    },
  )
}

///|
test "AppKitSurface mounts all 21 kinds, E2E helpers, controlled guard, effects, and PNG capture" {
  let app = @AppKit.ns_app()
  let win = @UiAppKit.make_vibrant_window(
    title="UiAppKit Smoke",
    width=960.0,
    height=640.0,
  )
  let menu_subs = @UiAppKit.setup_standard_menus(app, app_name="UiAppKitTest")
  let input_ref : @Ui.ElemRef[Unit] = @Ui.elem_ref("input-ref")
  let (surface, root) = @UiAppKit.mount_window(win, demo_comp(input_ref), ())

  // Verify initial mount & testid lookup
  let hdr_id = surface.node_by_testid("hdr-title")
  assert_true(hdr_id is Some(_))
  assert_true(surface.view_of(hdr_id.unwrap()) is Some(_))
  assert_eq(surface.text_by_testid("hdr-title"), Some("Clicks: 0"))
  assert_eq(surface.text_by_testid("text-input"), Some("init"))

  // Click button & row_button
  assert_true(surface.click_testid("btn-inc"))
  assert_eq(root.model().clicks, 1)
  assert_eq(surface.text_by_testid("hdr-title"), Some("Clicks: 1"))

  assert_true(surface.click_testid("row-first"))
  assert_eq(root.model().clicks, 11)

  // Toggle checkbox & switch
  assert_true(surface.toggle_testid("chk-feature", true))
  assert_true(root.model().checked)
  assert_true(surface.toggle_testid("sw-sync", false))
  assert_false(root.model().switched)

  // Select segmented & menu button
  assert_true(surface.select_testid("seg-filter", "done"))
  assert_eq(root.model().tab, "done")
  assert_true(surface.select_testid("menu-actions", "archive"))
  assert_eq(root.model().menu_choice, "archive")

  // Edit text & controlled rejection guard
  assert_true(surface.edit_testid("text-input", "alpine"))
  assert_eq(root.model().query, "alpine")
  assert_eq(surface.text_by_testid("text-input"), Some("alpine"))

  assert_true(surface.edit_testid("text-input", "BLOCK_ME"))
  // Model rejected it, reconciler forced native widget back to "alpine"
  assert_eq(root.model().query, "alpine")
  assert_eq(surface.text_by_testid("text-input"), Some("alpine"))

  // Submit via Enter key
  assert_true(surface.press_key_testid("text-input", "Enter"))
  assert_eq(root.model().submitted, "alpine")

  // Slider step snapping
  assert_true(surface.set_num_testid("slider-zoom", 0.72))
  assert_eq(root.model().slider_val, 0.75)

  // Popover toggle & dismiss
  assert_true(surface.click_testid("pop-info"))
  assert_true(root.model().popover_open)
  assert_true(surface.dismiss_testid("pop-info"))
  assert_false(root.model().popover_open)
  assert_eq(root.model().dismiss_count, 1)

  // Host effects: window title, clipboard, focus/blur
  root.send(UpdateTitle("UiAppKit Updated"))
  root.flush()
  assert_eq(win.title(), "UiAppKit Updated")

  root.send(CopyNote)
  root.flush()
  let snap = surface.snapshot_json().stringify()
  assert_true(snap.contains("UiAppKit Updated"))
  assert_true(snap.contains("copied-from-appkit"))
  assert_true(snap.contains("hdr-title"))

  root.send(FocusInput)
  root.flush()
  let _ = root.model().focus_ok
  root.send(BlurInput)
  root.flush()
  let _ = root.model().blur_ok

  // TCC-free in-process Retina PNG capture
  let png_path = "/tmp/mbt_ui_appkit_smoke_test.png"
  assert_true(surface.capture_window_png(png_path))
  let png_data = @Foundation.NSData::data_with_contents_of_file(png_path)
  assert_true(png_data is Some(_))
  match png_data {
    Some(d) => {
      let bytes = d.to_bytes()
      assert_true(bytes.length() > 100)
      // Verify PNG magic signature 0x89 'P' 'N' 'G'
      assert_eq(bytes[0], b'\x89')
      assert_eq(bytes[1], b'P')
      assert_eq(bytes[2], b'N')
      assert_eq(bytes[3], b'G')
    }
    None => ()
  }

  // Clean teardown
  root.dispose()
  surface.close()
  for s in menu_subs {
    s.cancel()
  }
}

///|
test "AppKitSurface updates dyn_label, dyn_progress, and bind_title in O(1) with zero VDOM re-renders" {
  let g = @Ui.Graph::new()
  let status_sig = g.signal("Ready")
  let prog_sig = g.signal(0.1)
  let btn_title_sig = g.signal("Start")
  let base_slots = g.topology().slots().0
  let view_renders = Ref(0)

  let win = @UiAppKit.make_vibrant_window(
    title="Reactive AppKit Smoke",
    width=640.0,
    height=320.0,
  )
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "AppKitReactiveHud",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_h, _) {
      view_renders.val += 1
      @UiNative.vstack(spacing=8.0, padding=@UiNative.Insets::all(12.0), [
        @UiNative.dyn_label(
          fn() { status_sig.get() },
          role=@UiNative.TextRole::HeroTitle,
          testid="ak-dyn-status",
        ),
        @UiNative.dyn_progress(
          fn() { prog_sig.get() },
          width=240.0,
          testid="ak-dyn-prog",
        ),
        @UiNative.bind_title(
          @UiNative.button("Init", on_press=(), testid="ak-dyn-btn"),
          fn() { btn_title_sig.get() },
        ),
      ])
    },
  )

  let (surface, root) = @UiAppKit.mount_window(win, comp, (), graph=g)
  assert_eq(view_renders.val, 1)
  assert_eq(surface.text_by_testid("ak-dyn-status"), Some("Ready"))

  for i in 1..<=25 {
    ignore(status_sig.set("Frame \{i}"))
    ignore(prog_sig.set(i.to_double() / 25.0))
  }
  ignore(btn_title_sig.set("Done"))

  assert_eq(view_renders.val, 1)
  assert_eq(surface.text_by_testid("ak-dyn-status"), Some("Frame 25"))
  let snap = surface.snapshot_json().stringify()
  assert_true(snap.contains("Frame 25"))
  assert_true(snap.contains("Done"))

  root.dispose()
  surface.close()
  assert_eq(g.topology().slots().0, base_slots)
}

///|
priv struct LayoutV2Model {
  pop_open : Bool
  scroll_x : Double
  scroll_y : Double
}

///|
priv enum LayoutV2Msg {
  TogglePop
  DismissPop
  Scrolled(Double, Double)
}

///|
fn layout_v2_comp() -> @Ui.UiComp[Unit, LayoutV2Model, LayoutV2Msg, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "AppKitLayoutV2",
    init=fn(ctx) { ctx.set({ pop_open: false, scroll_x: 0.0, scroll_y: 0.0, }) },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        TogglePop => ctx.set({ ..m, pop_open: !m.pop_open, })
        DismissPop => ctx.set({ ..m, pop_open: false, })
        Scrolled(x, y) => ctx.set({ ..m, scroll_x: x, scroll_y: y, })
      }
    },
    view=fn(_ctx, model) {
      let scroll_rows : Array[@Ui.ViewNode[LayoutV2Msg, @Ui.NoEnv]] = []
      for i in 0..<24 {
        scroll_rows.push(
          @UiNative.label(
            "Scroll item \{i}",
            padding=@UiNative.Insets::xy(4.0, 6.0),
            key="row-\{i}",
            testid="scroll-row-\{i}",
          ),
        )
      }
      @UiNative.vstack(
        spacing=10.0,
        grow=true,
        surface=@UiNative.SurfaceToken::Window,
        testid="v2-root",
        [
          @UiNative.hstack(
            spacing=8.0,
            padding=@UiNative.Insets::xy(12.0, 8.0),
            titlebar_safe_area=true,
            surface=@UiNative.SurfaceToken::Toolbar,
            testid="v2-toolbar",
            [
              @UiNative.label("Toolbar", testid="v2-toolbar-lbl"),
              @UiNative.spacer(testid="v2-spacer"),
              @UiNative.menu_button(
                "More",
                [("a", "Alpha"), ("b", "Beta")],
                on_select=fn(_) { DismissPop },
                symbol="ellipsis.circle",
                testid="v2-default-menu",
              ),
              @UiNative.popover(
                open=model.pop_open,
                on_toggle=TogglePop,
                on_dismiss=DismissPop,
                title="Auto",
                symbol="info.circle",
                testid="v2-auto-pop",
                [
                  @UiNative.vstack(
                    spacing=6.0,
                    padding=@UiNative.Insets::all(12.0),
                    testid="v2-pop-stack",
                    [
                      @UiNative.label(
                        "Auto-sized Popover Title",
                        role=@UiNative.TextRole::SectionHeader,
                        testid="v2-pop-title",
                      ),
                      @UiNative.label(
                        "Computed directly by LayoutTree",
                        role=@UiNative.TextRole::Caption,
                        testid="v2-pop-sub",
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          @UiNative.vstack(
            align=@UiNative.Align::Center,
            padding=@UiNative.Insets::xy(16.0, 0.0),
            testid="v2-center-wrap",
            [
              @UiNative.vstack(
                spacing=10.0,
                max_width=640.0,
                testid="v2-maxw-col",
                [
                  @UiNative.grid(
                    columns=[
                      @UiNative.GridTrack::Fr(1.0),
                      @UiNative.GridTrack::Fr(1.0),
                      @UiNative.GridTrack::Fr(1.0),
                    ],
                    column_gap=12.0,
                    testid="v2-grid",
                    [
                      @UiNative.vstack(
                        padding=@UiNative.Insets::all(10.0),
                        surface=@UiNative.SurfaceToken::SubtleCard,
                        corner_radius=8.0,
                        testid="grid-cell-0",
                        [@UiNative.label("Notes: 12")],
                      ),
                      @UiNative.vstack(
                        padding=@UiNative.Insets::all(10.0),
                        surface=@UiNative.SurfaceToken::SubtleCard,
                        corner_radius=8.0,
                        testid="grid-cell-1",
                        [@UiNative.label("Open: 4")],
                      ),
                      @UiNative.vstack(
                        padding=@UiNative.Insets::all(10.0),
                        surface=@UiNative.SurfaceToken::SubtleCard,
                        corner_radius=8.0,
                        testid="grid-cell-2",
                        [@UiNative.label("Done: 8")],
                      ),
                    ],
                  ),
                  @UiNative.paragraph(
                    "Editorial prose constrained to a maximum column width for comfortable reading on wide displays.",
                    testid="v2-prose",
                  ),
                ],
              ),
            ],
          ),
          @UiNative.scroll(
            spacing=4.0,
            padding=@UiNative.Insets::all(8.0),
            grow=true,
            on_scroll=fn(x, y) { Scrolled(x, y) },
            testid="v2-scroll",
            scroll_rows,
          ),
        ],
      )
    },
  )
}

///|
test "AppKitSurface v0.2 layout: Grid, MaxWidth, TitlebarSafeArea, Popover auto-sizing, Scroll, live resize, and visual fixes" {
  let win = @UiAppKit.make_vibrant_window(
    title="UiAppKit v0.2 Layout",
    width=960.0,
    height=640.0,
    chromeless=true,
  )
  let (surface, root) = @UiAppKit.mount_window(win, layout_v2_comp(), ())

  // 1. TitlebarSafeArea shifts toolbar's first child by >= 76pt + 12pt padding = 88pt
  let tb_lbl = surface.frame_by_testid("v2-toolbar-lbl").unwrap()
  assert_true(tb_lbl.x >= 88.0)

  // 2. Spacer is 100% transparent (bare NSView, zero subviews, no layer)
  let sp_id = surface.node_by_testid("v2-spacer").unwrap()
  let sp_view = surface.view_of(sp_id).unwrap()
  assert_eq(sp_view.subviews().len(), 0)
  assert_false(sp_view.wants_layer())

  // 3. Default MenuButton uses NSBezelStyle::toolbar(), NEVER glass()
  let menu_id = surface.node_by_testid("v2-default-menu").unwrap()
  let menu_view = surface.view_of(menu_id).unwrap()
  match @AppKit.NSButton::cast(menu_view) {
    Some(btn) => {
      assert_eq(btn.bezel_style(), @AppKit.NSBezelStyle::toolbar())
      assert_true(btn.bezel_style() != @AppKit.NSBezelStyle::glass())
    }
    None => fail("Expected NSButton for MenuButton")
  }

  // 4. MaxWidth constrains editorial column <= 640pt and centers it horizontally
  let col_fr = surface.frame_by_testid("v2-maxw-col").unwrap()
  assert_true(col_fr.w > 0.0 && col_fr.w <= 640.0)
  assert_true(col_fr.x >= 100.0)

  // 5. 3-column 1fr Grid places 3 equal-width cells horizontally across column
  let c0 = surface.frame_by_testid("grid-cell-0").unwrap()
  let c1 = surface.frame_by_testid("grid-cell-1").unwrap()
  let c2 = surface.frame_by_testid("grid-cell-2").unwrap()
  assert_true(c0.w > 100.0)
  assert_true((c0.w - c1.w).abs() <= 1.0)
  assert_true((c1.w - c2.w).abs() <= 1.0)
  assert_true(c1.x > c0.x + c0.w)
  assert_true(c2.x > c1.x + c1.w)

  // 6. Popover auto-sizing computes positive non-zero natural size from children
  assert_true(surface.click_testid("v2-auto-pop"))
  assert_true(root.model().pop_open)
  let pop_stack_fr = surface.frame_by_testid("v2-pop-stack").unwrap()
  assert_true(pop_stack_fr.w > 80.0)
  assert_true(pop_stack_fr.h > 40.0)
  assert_true(surface.dismiss_testid("v2-auto-pop"))
  assert_false(root.model().pop_open)

  // 7. Scroll helper scrolls clip view and fires on_scroll
  assert_true(surface.scroll_testid("v2-scroll", 0.0, 96.0))
  assert_eq(root.model().scroll_x, 0.0)
  assert_true(root.model().scroll_y > 0.0)

  // 8. Live window resize triggers NSWindowDidResizeNotification -> relayout() automatically
  let root_before = surface.frame_by_testid("v2-root").unwrap()
  win.set_frame(
    @CoreFoundation.CGRect::new(0.0, 0.0, 1200.0, 760.0),
    display=true,
  )
  let root_after = surface.frame_by_testid("v2-root").unwrap()
  assert_true(root_after.w > root_before.w)
  assert_true(root_after.h > root_before.h)
  // MaxWidth column stays <= 640pt and re-centers further right on wider window
  let col_after = surface.frame_by_testid("v2-maxw-col").unwrap()
  assert_true(col_after.w <= 640.0)
  assert_true(col_after.x > col_fr.x)

  // 9. Retina PNG capture succeeds in both Light and Dark Aqua after live resize
  let app = @AppKit.ns_app()
  @UiAppKit.set_app_appearance(app, Some(false))
  let light_path = "/tmp/mbt_ui_appkit_v2_layout_light.png"
  assert_true(surface.capture_window_png(light_path))
  match @Foundation.NSData::data_with_contents_of_file(light_path) {
    Some(d) => {
      let bytes = d.to_bytes()
      assert_true(bytes.length() > 100)
      assert_eq(bytes[0], b'\x89')
      assert_eq(bytes[1], b'P')
    }
    None => fail("Expected Light PNG output")
  }
  @UiAppKit.set_app_appearance(app, Some(true))
  let dark_path = "/tmp/mbt_ui_appkit_v2_layout_dark.png"
  assert_true(surface.capture_window_png(dark_path))
  match @Foundation.NSData::data_with_contents_of_file(dark_path) {
    Some(d) => {
      let bytes = d.to_bytes()
      assert_true(bytes.length() > 100)
      assert_eq(bytes[0], b'\x89')
      assert_eq(bytes[1], b'P')
    }
    None => fail("Expected Dark PNG output")
  }
  @UiAppKit.set_app_appearance(app, None)

  root.dispose()
  surface.close()
}

///|
test "AppKit v0.3.0 Image, opacity/transform, sticky section headers in NSScrollView, and haptics/share" {
  let win = @UiAppKit.make_vibrant_window(
    title="UiAppKit v0.3.0 Test",
    width=480.0,
    height=320.0,
    chromeless=false,
  )
  let shared_items : Array[String] = []
  let comp : @Ui.UiComp[Unit, Unit, Bool, @Ui.NoEnv] = @Ui.UiComp::make(
    "AppKitV030",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, trigger) {
      if trigger {
        ctx
        .set(())
        .run([
          @UiNative.share("Kestrel postcard", title="Alps"),
          @UiNative.vibrate(style=Generic),
        ])
      } else {
        ctx.set(())
      }
    },
    view=fn(_ctx, _) {
      @UiNative.vstack(spacing=8.0, [
        @UiNative.with_transform(
          @UiNative.with_opacity(
            @UiNative.image(
              Symbol("mountain.2.fill"),
              fit=Contain,
              tint=Teal,
              corner_radius=8.0,
              width=32.0,
              height=32.0,
              testid="ak-image",
            ),
            0.75,
          ),
          translate_x=12.0,
        ),
        @UiNative.scroll(height=180.0, testid="ak-sticky-scroll", [
          @UiNative.with_sticky(
            @UiNative.vstack(height=36.0, testid="ak-hdr-1", [
              @UiNative.label("Header 1"),
            ]),
          ),
          @UiNative.vstack(height=164.0, [@UiNative.label("Body 1")]),
          @UiNative.with_sticky(
            @UiNative.vstack(height=36.0, testid="ak-hdr-2", [
              @UiNative.label("Header 2"),
            ]),
          ),
          @UiNative.vstack(height=280.0, [@UiNative.label("Body 2")]),
        ]),
      ])
    },
  )

  let (surface, root) = @UiAppKit.mount_window(win, comp, ())
  surface.set_share_handler(
    Some(fn(payload) {
      shared_items.push(payload)
      true
    }),
  )

  // Image view exists with opacity 0.75 and translate_x=12 applied via GPU CALayer transform!
  let img_id = surface.node_by_testid("ak-image").unwrap()
  let img_view = surface.view_of(img_id).unwrap()
  assert_true((img_view.alpha_value() - 0.75).abs() < 1.0e-3)
  let img_layer = img_view.layer().unwrap()
  assert_true((img_view.frame().origin.x - 0.0).abs() < 1.0)
  assert_true((img_layer.frame().origin.x - 12.0).abs() < 1.0)

  // Sticky header pins to scroll offset y=90 inside live NSScrollView!
  assert_true(surface.scroll_testid("ak-sticky-scroll", 0.0, 90.0))
  let hdr1_frame = surface.frame_by_testid("ak-hdr-1").unwrap()
  assert_true((hdr1_frame.y - 90.0).abs() <= 1.0)

  // Share + vibrate host effects execute cleanly on live AppKitSurface!
  root.send(true)
  root.flush()
  assert_eq(shared_items.length(), 1)
  assert_true(surface.last_shared().contains("Kestrel postcard"))
  assert_eq(surface.vibrate_count(), 1)

  root.dispose()
  surface.close()
}

///|
test "AppKitSurface apply_visuals handles single-side border, clips, and focus reset" {
  let win = @UiAppKit.make_vibrant_window(
    title="AppKit Visuals Reset Test",
    width=480.0,
    height=320.0,
    chromeless=false,
  )
  let input_ref : @Ui.ElemRef[Unit] = @Ui.elem_ref("vis_input")
  let comp : @Ui.UiComp[Unit, Unit, Bool, @Ui.NoEnv] = @Ui.UiComp::make(
    "AppKitVisualsReset",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, do_focus) {
      if do_focus {
        ctx.run_one(@UiNative.focus(input_ref))
      } else {
        ctx.run_one(@UiNative.blur(input_ref))
      }
    },
    view=fn(_ctx, _) {
      @UiNative.vstack(class="p-4 gap-2", testid="vis-root", [
        @UiNative.box(
          class="border-b-2 border-blue-500 overflow-hidden bg-slate-100 rounded-md p-2",
          testid="vis-card",
          [
            @UiNative.label(
              "Italic Mono",
              class="italic font-mono text-center",
              testid="vis-label",
            ),
          ],
        ),
        @UiNative.text_field(
          value="hello",
          on_edit=fn(_) { false },
          ref_=input_ref,
          class="bg-white border-b border-slate-300 focus:text-red-500 focus:border-green-500",
          testid="vis-input",
        ),
      ])
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, ())
  let card_id = surface.node_by_testid("vis-card").unwrap()
  let card_view = surface.view_of(card_id).unwrap()
  // Single-side border-b + overflow-hidden sets clipsToBounds and creates border box without crash.
  assert_true(card_view.clips_to_bounds())
  assert_true(surface.snapshot_json().stringify().contains("vis-card"))

  // Trigger native_focus -> focus:text-red-500 activates; then native_blur -> resets cleanly.
  root.send(true)
  root.flush()
  root.send(false)
  root.flush()

  root.dispose()
  surface.close()
}

///|
test "CustomViewSpec: mount_window setup, register_view, set_frame, and pointer on_event" {
  let win = @UiAppKit.make_vibrant_window(
    title="CustomView Test",
    width=400.0,
    height=300.0,
    chromeless=false,
  )
  let frames : Array[(Double, Double, Double, Double)] = []
  let events : Array[@UiNativeReconciler.NativeEvent] = []
  let custom_id : Ref[Int32] = { val: -1, }
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "CustomViewTest",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _msg) { ctx.set(()) },
    view=fn(_ctx, _) {
      @UiNative.vstack(grow=true, [
        @UiNative.custom_view(
          "motion_canvas",
          width=180.0,
          height=90.0,
          testid="custom-canvas",
        ),
      ])
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, (), setup=fn(s) {
    s.define_view(
      "motion_canvas",
      @UiNativeReconciler.CustomViewSpec::make(
        create=fn() {
          let (id, _view) = s.create_custom_view(name="motion_canvas")
          custom_id.val = id
          id
        },
        measure_leaf=fn(_id, _w, _h) { (180.0, 90.0) },
        set_frame=fn(_id, x, y, w, h) { frames.push((x, y, w, h)) },
        on_event=fn(_id, ev) { events.push(ev) },
      ),
    )
  })
  assert_true(custom_id.val > 0)
  assert_true(frames.length() > 0)
  let last = frames[frames.length() - 1]
  assert_eq(last.2, 180.0)
  assert_eq(last.3, 90.0)

  // Verify pointer and hover events reach CustomViewSpec::on_event
  surface.dispatch_event(custom_id.val, Hover(true))
  surface.dispatch_event(custom_id.val, PointerDown(10.0, 20.0, 1.0))
  surface.dispatch_event(custom_id.val, PointerMove(15.0, 25.0, 1.1))
  surface.dispatch_event(custom_id.val, PointerUp(15.0, 25.0, 1.2))
  assert_eq(events.length(), 4)
  assert_eq(events[0], Hover(true))
  assert_eq(events[1], PointerDown(10.0, 20.0, 1.0))
  assert_eq(events[2], PointerMove(15.0, 25.0, 1.1))
  assert_eq(events[3], PointerUp(15.0, 25.0, 1.2))

  // Also verify register_view works for externally constructed NSView
  let ext_view = @AppKit.NSView::with_frame(
    @CoreFoundation.CGRect::new(0.0, 0.0, 50.0, 50.0),
  )
  let ext_id = surface.register_view(ext_view)
  assert_true(surface.view_of(ext_id) is Some(_))

  let (mw, mh) = root.measure_content_size(max_width=400.0)
  assert_eq(mw, 180.0)
  assert_eq(mh, 90.0)

  root.dispose()
  surface.close()
}

///|
priv struct VisualPatchModel {
  dimmed : Bool
  thick_border : Bool
}

///|
priv enum VisualPatchMsg {
  SetDimmed(Bool)
  SetThickBorder(Bool)
}

///|
test "UI-P0-2, UI-P1-1 & UI-P1-4: AppKit dark:* sync, VisualPatch incremental updates, italic mono font, CALayer border, and interactive view dealloc" {
  let win = @UiAppKit.make_vibrant_window(
    title="AppKit Dark & VisualPatch Test",
    width=480.0,
    height=320.0,
    chromeless=false,
  )
  let comp : @Ui.UiComp[Unit, VisualPatchModel, VisualPatchMsg, @Ui.NoEnv] = @Ui.UiComp::make(
    "AppKitDarkPatch",
    init=fn(ctx) { ctx.set({ dimmed: false, thick_border: false, }) },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        SetDimmed(d) => ctx.set({ ..m, dimmed: d, })
        SetThickBorder(b) => ctx.set({ ..m, thick_border: b, })
      }
    },
    view=fn(_ctx, m) {
      let card_cls = if m.thick_border {
        "bg-white dark:bg-slate-900 border-4 border-blue-500 p-2 opacity-100"
      } else if m.dimmed {
        "bg-white dark:bg-slate-900 border-2 border-blue-500 p-2 opacity-50 translate-x-4"
      } else {
        "bg-white dark:bg-slate-900 border-2 border-blue-500 p-2 opacity-100"
      }
      let tf_cls = if m.thick_border {
        "italic font-mono text-xl text-slate-900 dark:text-white"
      } else {
        "italic font-mono text-base text-slate-900 dark:text-white"
      }
      @UiNative.vstack(class="p-4", [
        @UiNative.box(class=card_cls, testid="vp-card", [
          @UiNative.text_field(
            value="Italic Mono",
            on_edit=fn(_) { SetDimmed(false) },
            class=tf_cls,
            testid="vp-tf",
          ),
        ]),
      ])
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, ())
  surface.set_appearance(Some(false))
  let card_id = surface.node_by_testid("vp-card").unwrap()
  let card_view = surface.view_of(card_id).unwrap()
  let tf_id = surface.node_by_testid("vp-tf").unwrap()
  let tf_view = surface.view_of(tf_id).unwrap()
  let tf = match @AppKit.NSTextField::cast(tf_view) {
    Some(t) => t
    None => {
      let sub : @AppKit.NSView = tf_view.subviews().get_as(0).unwrap()
      @AppKit.NSTextField::cast(sub).unwrap()
    }
  }

  // 1. Styled border uses CALayer directly (zero NSBox subview!)
  let card_layer = card_view.layer().unwrap()
  assert_eq(card_layer.border_width(), 2.0)
  assert_eq(card_view.subviews().len(), 1)
  assert_false(tf.is_bezeled())
  assert_false(tf.draws_background())
  assert_true(tf.as_nsview().frame().origin.x >= 0.0)

  // 2. italic + font-mono resolved an actual italic NSFont via FontDescriptor
  let init_font = tf.as_nscontrol().font().unwrap()
  assert_true(
    init_font
    .font_descriptor()
    .symbolic_traits()
    .contains(@AppKit.NSFontDescriptorSymbolicTraits::trait_italic()) ||
    init_font.italic_angle() != 0.0,
  )

  // 3. Appearance switching updates dark:* styles via NSView::on_effective_appearance_change
  let light_bg = card_layer
    .with_background_color(fn(cg) {
      cg.bind(@AppKit.NSColor::color_with_cg_color)
    })
    .unwrap()
  assert_true(light_bg.red_component() > 0.9)
  light_bg.with_cg_color(cg => {
    assert_true(@AppKit.NSColor::color_with_cg_color(cg) is Some(_))
  })
  surface.set_appearance(Some(true))
  assert_true(surface.window_is_dark())
  assert_eq(root.appearance(), Dark)
  let dark_bg = card_layer
    .with_background_color(fn(cg) {
      cg.bind(@AppKit.NSColor::color_with_cg_color)
    })
    .unwrap()
  assert_true(dark_bg.red_component() < 0.2)
  surface.set_appearance(Some(false))
  assert_false(surface.window_is_dark())
  let back_light = card_layer
    .with_background_color(fn(cg) {
      cg.bind(@AppKit.NSColor::color_with_cg_color)
    })
    .unwrap()
  assert_true(back_light.red_component() > 0.9)
  match @AppKit.NSImage::from_bytes(appkit_test_png_1x1) {
    Some(ns_img) =>
      match ns_img.to_rgba_bytes() {
        Some((w, h, rgba)) => {
          assert_eq(w, 1)
          assert_eq(h, 1)
          assert_eq(rgba.length(), 4)
        }
        None => fail("Expected RGBA bytes from NSImage::to_rgba_bytes")
      }
    None => fail("Expected NSImage::from_bytes")
  }

  // 4. VisualPatch incremental update: opacity/transform change must NOT reset border or font!
  let x_before = card_view.frame().origin.x
  card_layer.set_border_width(7.0)
  let sentinel_font = @AppKit.NSFont::system_font_of_size(29.0)
  tf.as_nscontrol().set_font(Some(sentinel_font))

  root.send(SetDimmed(true))
  root.flush()
  assert_true((card_view.alpha_value() - 0.5).abs() < 1.0e-3)
  assert_true((card_view.frame().origin.x - x_before).abs() < 1.0)
  assert_true((card_layer.frame().origin.x - (x_before + 16.0)).abs() < 1.0)
  assert_eq(card_layer.border_width(), 7.0)
  assert_eq(tf.as_nscontrol().font().unwrap().point_size(), 29.0)

  // Real border + font size change DOES update them
  root.send(SetThickBorder(true))
  root.flush()
  assert_eq(card_layer.border_width(), 4.0)
  assert_eq(tf.as_nscontrol().font().unwrap().point_size(), 20.0)

  // 5. Interactive custom view deallocates cleanly with WeakRef + on_dealloc
  let weak_custom : Ref[@Objc2Runtime.WeakRef[@AppKit.NSView]?] = { val: None, }
  @Objc2Runtime.autoreleasepool(fn() {
    let win2 = @UiAppKit.make_vibrant_window(
      title="Dealloc Check",
      width=200.0,
      height=200.0,
      chromeless=false,
    )
    let s2 = @UiAppKit.AppKitSurface::new(win2)
    let (_cid, cview) = s2.create_custom_view(name="ephemeral_canvas")
    weak_custom.val = Some(@Objc2Runtime.WeakRef::new(cview))
    s2.close()
    win2.close()
  })
  @Objc2Runtime.drain_deferred_releases()
  assert_true(weak_custom.val.unwrap().get() is None)

  surface.set_appearance(None)
  root.dispose()
  surface.close()
}

///|
let appkit_test_png_1x1 : Bytes = b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01\x08\x06\x00\x00\x00\x1f\x15\xc4\x89\x00\x00\x00\rIDATx\x9cc\xf8\xcf\xc0\xf0\x1f\x00\x05\x00\x01\xff\x89\x99=\x1d\x00\x00\x00\x00IEND\xaeB`\x82"

///|
priv struct AppKitR2Model {
  transform_mode : Int32
  uniform_border : Bool
  cover_fit : Bool
  row_disabled : Bool
}

///|
priv enum AppKitR2Msg {
  SetTransformMode(Int32)
  SetUniformBorder(Bool)
  SetCoverFit(Bool)
  SetRowDisabled(Bool)
}

///|
test "UI-R2-1..5: AppKit GPU CALayer transform (rotate_deg & scale=0), ImageFit::Cover, single-side border-b, maskedCorners, and Disabled+Opacity commutativity" {
  let win = @UiAppKit.make_vibrant_window(
    title="AppKit R2 Test",
    width=480.0,
    height=360.0,
    chromeless=false,
  )
  let comp : @Ui.UiComp[Unit, AppKitR2Model, AppKitR2Msg, @Ui.NoEnv] = @Ui.UiComp::make(
    "AppKitR2",
    init=fn(ctx) {
      ctx.set({
        transform_mode: 0,
        uniform_border: false,
        cover_fit: true,
        row_disabled: true,
      })
    },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        SetTransformMode(mode) => ctx.set({ ..m, transform_mode: mode, })
        SetUniformBorder(u) => ctx.set({ ..m, uniform_border: u, })
        SetCoverFit(c) => ctx.set({ ..m, cover_fit: c, })
        SetRowDisabled(d) => ctx.set({ ..m, row_disabled: d, })
      }
    },
    view=fn(_ctx, m) {
      let tr_cls = match m.transform_mode {
        0 =>
          "w-24 h-16 bg-blue-500 translate-x-3 translate-y-2 scale-50 rotate-45"
        1 => "w-24 h-16 bg-blue-500 scale-0"
        _ => "w-24 h-16 bg-blue-500"
      }
      let border_cls = if m.uniform_border {
        "w-40 h-12 bg-white border-2 border-blue-500 rounded-t-xl"
      } else {
        "w-40 h-12 bg-white border-b-2 border-blue-500 rounded-t-xl"
      }
      @UiNative.vstack(class="p-4 gap-2", [
        @UiNative.box(class=tr_cls, testid="r2-tr-box", [
          @UiNative.label("X", testid="r2-tr-lbl"),
        ]),
        @UiNative.box(class=border_cls, testid="r2-border-box", []),
        @UiNative.with_class(
          @UiNative.image(
            RawBytes(appkit_test_png_1x1),
            fit=if m.cover_fit { Cover } else { Contain },
            width=60.0,
            height=40.0,
            testid="r2-cover-img",
          ),
          "rounded-t-lg",
        ),
        @UiNative.with_opacity(
          @UiNative.row_button(
            on_press=SetRowDisabled(false),
            disabled=m.row_disabled,
            class="p-2",
            testid="r2-row-btn",
            [@UiNative.label("Row")],
          ),
          0.5,
        ),
      ])
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, ())

  // 1. [UI-R2-1] GPU CALayer::set_affine_transform with rotate_deg=45 & scale=0.5, keeping natural NSView.frame
  let tr_id = surface.node_by_testid("r2-tr-box").unwrap()
  let tr_view = surface.view_of(tr_id).unwrap()
  assert_true((tr_view.frame().size.width - 96.0).abs() < 1.0)
  assert_true((tr_view.frame().size.height - 64.0).abs() < 1.0)
  let tr_layer = tr_view.layer().unwrap()
  let mat = tr_layer.affine_transform()
  let expected_diag = 0.5 * @math.cos(45.0 * @math.PI / 180.0)
  let expected_off = 0.5 * @math.sin(45.0 * @math.PI / 180.0)
  assert_true((mat.a - expected_diag).abs() < 1.0e-3)
  assert_true((mat.b - expected_off).abs() < 1.0e-3)
  assert_true((mat.c + expected_off).abs() < 1.0e-3)
  assert_true((mat.d - expected_diag).abs() < 1.0e-3)

  // scale-0 must collapse layer to 0x0 (not clamp back to 1.0) while preserving natural NSView.frame
  root.send(SetTransformMode(1))
  root.flush()
  let mat0 = tr_layer.affine_transform()
  assert_true(mat0.a.abs() < 1.0e-6 && mat0.b.abs() < 1.0e-6)
  assert_true(mat0.c.abs() < 1.0e-6 && mat0.d.abs() < 1.0e-6)
  assert_true(tr_layer.frame().size.width.abs() < 1.0e-3)
  assert_true(tr_layer.frame().size.height.abs() < 1.0e-3)
  assert_true((tr_view.frame().size.width - 96.0).abs() < 1.0)

  // Resetting transform restores identity
  root.send(SetTransformMode(2))
  root.flush()
  assert_eq(
    tr_layer.affine_transform(),
    @CoreFoundation.CGAffineTransform::identity(),
  )
  assert_true((tr_layer.frame().size.width - 96.0).abs() < 1.0)

  // 2. [UI-R2-2] ImageFit::Cover sets contentsGravity=resizeAspectFill + masksToBounds + cover_layer
  // Note: HostAppKit (ui-host@0.1.14, APPKIT-02) wraps NSImageView inside a flipped host container
  // so rounded images retain unclipped outer shadows and outlines.
  let img_id = surface.node_by_testid("r2-cover-img").unwrap()
  let img_host = surface.view_of(img_id).unwrap()
  let img_view = img_host.subviews().object_at_index(0UL).unwrap()
  let img_layer = img_view.layer().unwrap()
  assert_true(img_view.clips_to_bounds())
  assert_true(img_layer.masks_to_bounds())
  assert_eq(img_layer.contents_gravity(), "resizeAspectFill")
  let cover_subs = img_layer.sublayer_list()
  assert_eq(cover_subs.length(), 1)
  assert_eq(cover_subs[0].contents_gravity(), "resizeAspectFill")

  // Switching to Contain removes cover sublayer and switches gravity to resizeAspect
  root.send(SetCoverFit(false))
  root.flush()
  assert_eq(img_layer.contents_gravity(), "resizeAspect")
  assert_eq(img_layer.sublayer_list().length(), 0)

  // 3. [UI-R2-4] Single-side border-b uses 1 bottom CALayer sublayer (not 4-sided borderWidth)
  let box_id = surface.node_by_testid("r2-border-box").unwrap()
  let box_view = surface.view_of(box_id).unwrap()
  let box_layer = box_view.layer().unwrap()
  assert_eq(box_layer.border_width(), 0.0)
  let border_subs = box_layer.sublayer_list()
  assert_eq(border_subs.length(), 1)
  let bfr = border_subs[0].frame()
  assert_true((bfr.origin.y - 46.0).abs() < 1.0)
  assert_true((bfr.size.width - 160.0).abs() < 1.0)
  assert_true((bfr.size.height - 2.0).abs() < 1.0)

  // Switching to uniform border-2 clears edge sublayers and takes CALayer.borderWidth fast path
  root.send(SetUniformBorder(true))
  root.flush()
  assert_eq(box_layer.border_width(), 2.0)
  assert_eq(box_layer.sublayer_list().length(), 0)

  // 4. [UI-R2-4] Independent 4-corner radii on flipped box & Image flipped host container
  assert_eq(box_layer.corner_radius(), 12.0)
  assert_eq(
    box_layer.masked_corners(),
    @QuartzCore.CACornerMask::layer_min_x_min_y_corner() |
    @QuartzCore.CACornerMask::layer_max_x_min_y_corner(),
  )
  let img_host_layer = img_host.layer().unwrap()
  assert_eq(img_host_layer.corner_radius(), 8.0)
  assert_eq(
    img_host_layer.masked_corners(),
    @QuartzCore.CACornerMask::layer_min_x_min_y_corner() |
    @QuartzCore.CACornerMask::layer_max_x_min_y_corner(),
  )
  assert_eq(img_layer.corner_radius(), 8.0)

  // 5. [UI-R2-5] Disabled + Opacity commutativity on AppKit RowButton (including styled apply_visuals).
  // An explicit style opacity owns the disabled look: the host fallback dim
  // (0.45) applies only when the style left opacity at 1.0 (dim once).
  let row_id = surface.node_by_testid("r2-row-btn").unwrap()
  let row_view = surface.view_of(row_id).unwrap()
  assert_true((row_view.alpha_value() - 0.5).abs() < 1.0e-3)
  root.send(SetRowDisabled(false))
  root.flush()
  assert_true((row_view.alpha_value() - 0.5).abs() < 1.0e-3)

  // Direct HostOps order-independence check: Disabled->Opacity vs Opacity->Disabled
  let ops = surface.host_ops()
  let n_a = (ops.create_node)(RowButton)
  (ops.set_prop)(n_a, Disabled(true))
  (ops.set_prop)(n_a, Opacity(0.5))
  let n_b = (ops.create_node)(RowButton)
  (ops.set_prop)(n_b, Opacity(0.5))
  (ops.set_prop)(n_b, Disabled(true))
  let alpha_a = surface.view_of(n_a).unwrap().alpha_value()
  let alpha_b = surface.view_of(n_b).unwrap().alpha_value()
  assert_true((alpha_a - 0.5).abs() < 1.0e-3)
  assert_true((alpha_b - 0.5).abs() < 1.0e-3)
  assert_true((alpha_a - alpha_b).abs() < 1.0e-6)
  // No style opacity: the host fallback dim applies, and lifts on enable.
  let n_c = (ops.create_node)(RowButton)
  (ops.set_prop)(n_c, Disabled(true))
  assert_true(
    (surface.view_of(n_c).unwrap().alpha_value() - 0.45).abs() < 1.0e-3,
  )
  (ops.set_prop)(n_c, Disabled(false))
  assert_true(
    (surface.view_of(n_c).unwrap().alpha_value() - 1.0).abs() < 1.0e-3,
  )
  (ops.destroy_node)(n_c)
  (ops.set_prop)(n_a, Disabled(false))
  (ops.set_prop)(n_b, Disabled(false))
  assert_true(
    (surface.view_of(n_a).unwrap().alpha_value() - 0.5).abs() < 1.0e-3,
  )
  assert_true(
    (surface.view_of(n_b).unwrap().alpha_value() - 0.5).abs() < 1.0e-3,
  )
  (ops.destroy_node)(n_a)
  (ops.destroy_node)(n_b)

  root.dispose()
  surface.close()
}

///|
test "AppKit horizontal scroll locks off-axis elasticity and content height" {
  let win = @UiAppKit.make_vibrant_window(
    title="HScroll Test",
    width=300.0,
    height=200.0,
    chromeless=false,
  )
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "HScrollTest",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _msg) { ctx.set(()) },
    view=fn(_ctx, _m) {
      @UiNative.scroll(
        horizontal=true,
        spacing=8.0,
        height=90.0,
        testid="hscroll",
        [
          @UiNative.vstack(width=120.0, height=60.0, []),
          @UiNative.vstack(width=120.0, height=60.0, []),
          @UiNative.vstack(width=120.0, height=60.0, []),
          @UiNative.vstack(width=120.0, height=60.0, []),
        ],
      )
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, ())
  let id = surface.node_by_testid("hscroll").unwrap()
  let sv = @AppKit.NSScrollView::cast(surface.view_of(id).unwrap()).unwrap()
  assert_true(sv.has_horizontal_scroller())
  assert_true(!sv.has_vertical_scroller())
  assert_eq(sv.vertical_scroll_elasticity(), @AppKit.NSScrollElasticity::none())
  assert_eq(
    sv.horizontal_scroll_elasticity(),
    @AppKit.NSScrollElasticity::automatic(),
  )
  let clip_h = sv.content_view().as_nsview().frame().size.height
  let doc_sz = sv.document_view().unwrap().frame().size
  assert_true(doc_sz.width > 400.0)
  assert_true(doc_sz.height <= clip_h + 0.5)
  // Scroll must keep clipping enabled even with corner_radius == 0 and no overflow-hidden
  assert_true(sv.as_nsview().clips_to_bounds())
  assert_true(sv.content_view().as_nsview().clips_to_bounds())
  root.dispose()
  surface.close()
}

///|
test "AppKit Scroll clipping, DeviceHub zero safe-area, and cancel gesture invariants" {
  let win = @UiAppKit.make_vibrant_window(
    title="Sprint1 AppKit Invariants",
    width=400.0,
    height=300.0,
    chromeless=false,
  )
  let hub = @UiNative.DeviceHub::new(initial={
    ..@UiNative.DeviceState::default(),
    safe_area: @UiNative.Insets::make(
      top=59.0,
      right=0.0,
      bottom=34.0,
      left=0.0,
    ),
  })
  let press_count = Ref(0)
  let cancel_vels : Array[(Double, Double)] = []
  let comp : @Ui.UiComp[Unit, Unit, String, @Ui.NoEnv] = @Ui.UiComp::make(
    "AppKitInvariants",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, msg) {
      if msg == "press" {
        press_count.val += 1
      }
      ctx.set(())
    },
    view=fn(_ctx, _m) {
      @UiNative.vstack(class="pt-safe", testid="ak-safe-root", [
        @UiNative.scroll(class="h-24 bg-white", testid="ak-scroll-styled", [
          @UiNative.pan(
            @UiNative.row_button(
              on_press="press",
              class="h-12 bg-gray-100 active:bg-blue-500",
              testid="ak-pan-row",
              [@UiNative.label("Row")],
            ),
            threshold=5.0,
            on_cancel=fn(g) {
              cancel_vels.push((g.vx, g.vy))
              "cancel"
            },
          ),
        ]),
        @UiNative.scroll(
          class="appearance-auto",
          height=80.0,
          testid="ak-scroll-system",
          [@UiNative.label("System Scroll")],
        ),
      ])
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, (), device_hub=hub)
  // Desktop AppKit normalizes safe_area to Insets::zero()
  assert_eq(hub.state().safe_area, @UiNative.Insets::zero())
  // Scroll preserves clipping in both Styled (corner_radius=0) and System chrome
  let styled_scroll = surface
    .view_of(surface.node_by_testid("ak-scroll-styled").unwrap())
    .unwrap()
  let sys_scroll = surface
    .view_of(surface.node_by_testid("ak-scroll-system").unwrap())
    .unwrap()
  assert_true(styled_scroll.clips_to_bounds())
  assert_true(sys_scroll.clips_to_bounds())
  // PointerCancel zeroes pan velocity and does not misfire Press
  let row_id = surface.node_by_testid("ak-pan-row").unwrap()
  surface.dispatch_event(row_id, PressIn)
  surface.dispatch_event(row_id, PointerDown(10.0, 10.0, 0.0))
  surface.dispatch_event(row_id, PointerMove(10.0, 30.0, 10.0))
  surface.dispatch_event(row_id, PointerCancel)
  assert_eq(press_count.val, 0)
  assert_eq(cancel_vels.length(), 1)
  assert_eq(cancel_vels[0], (0.0, 0.0))
  root.dispose()
  surface.close()
}

///|
test "AppKitSurface clamps rounded-full cornerRadius to half min side on CALayer" {
  let win = @UiAppKit.make_vibrant_window(
    title="Pill Clamp",
    width=320.0,
    height=200.0,
    chromeless=false,
  )
  let hub = @UiNative.DeviceHub::new()
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "PillClamp",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _msg) { ctx.set(()) },
    view=fn(_ctx, _m) {
      @UiNative.box(class="flex flex-row items-center gap-3 p-4 bg-white", [
        @UiNative.box(
          testid="ak-pill-box",
          class="w-[40] h-[24] rounded-full bg-blue-500 border border-blue-700",
          [],
        ),
        @UiNative.box(
          testid="ak-circle-dot",
          class="w-[10] h-[10] rounded-full bg-red-500",
          [],
        ),
      ])
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, (), device_hub=hub)
  root.relayout()
  let pill_layer = surface
    .view_of(surface.node_by_testid("ak-pill-box").unwrap())
    .unwrap()
    .layer()
    .unwrap()
  let dot_layer = surface
    .view_of(surface.node_by_testid("ak-circle-dot").unwrap())
    .unwrap()
    .layer()
    .unwrap()
  assert_eq(pill_layer.corner_radius(), 12.0)
  assert_eq(dot_layer.corner_radius(), 5.0)
  root.dispose()
  surface.close()
}

///|
test "AppKitSurface renders shadow, cornerCurve continuous, outline, and linear gradient" {
  let win = @UiAppKit.make_vibrant_window(
    title="Visual FX",
    width=360.0,
    height=240.0,
    chromeless=false,
  )
  let hub = @UiNative.DeviceHub::new()
  let show_fx = Ref(true)
  let comp : @Ui.UiComp[Unit, Bool, Bool, @Ui.NoEnv] = @Ui.UiComp::make(
    "VisualFxTest",
    init=fn(ctx) { ctx.set(show_fx.val) },
    update=fn(ctx, v) { ctx.set(v) },
    view=fn(_ctx, on) {
      let card_cls = if on {
        "w-[160] h-[64] rounded-xl corner-continuous bg-white shadow-md outline-2 outline-offset-2 outline-blue-500"
      } else {
        "w-[160] h-[64] rounded-xl bg-white"
      }
      let grad_cls = if on {
        "w-[160] h-[32] rounded-lg bg-gradient-to-r from-blue-500 to-purple-500"
      } else {
        "w-[160] h-[32] rounded-lg bg-slate-200"
      }
      @UiNative.box(class="flex flex-col gap-4 p-4 bg-white", [
        @UiNative.box(testid="fx-card", class=card_cls, []),
        @UiNative.box(testid="fx-grad", class=grad_cls, []),
      ])
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, (), device_hub=hub)
  root.relayout()
  let card_view = surface
    .view_of(surface.node_by_testid("fx-card").unwrap())
    .unwrap()
  let card_layer = card_view.layer().unwrap()
  // CSS box-shadow layers are composited as sublayers of a masked host (one per
  // `BoxShadowSpec`; `shadow-md` = 2 layers), never as the layer's own native shadow.
  assert_eq(card_layer.shadow_opacity(), 0.0)
  let mut shadow_layers = 0
  for host in card_layer.sublayer_list() {
    for sl in host.sublayer_list() {
      if sl.shadow_opacity() > 0.0 &&
        sl.shadow_radius() > 0.0 &&
        sl.with_shadow_path(fn(sp) { sp is Some(_) }) {
        shadow_layers += 1
      }
    }
  }
  assert_eq(shadow_layers, 2)
  assert_true(!card_layer.masks_to_bounds())
  match @QuartzCore.k_ca_corner_curve_continuous() {
    Some(cur) => assert_eq(card_layer.corner_curve(), cur)
    None => ()
  }
  assert_true(card_layer.sublayer_list().length() >= 1)

  let grad_layer = surface
    .view_of(surface.node_by_testid("fx-grad").unwrap())
    .unwrap()
    .layer()
    .unwrap()
  assert_true(grad_layer.sublayer_list().length() >= 1)

  root.send(false)
  root.flush()
  assert_eq(card_layer.shadow_opacity(), 0.0)
  assert_eq(card_layer.sublayer_list().length(), 0)
  assert_eq(grad_layer.sublayer_list().length(), 0)

  root.dispose()
  surface.close()
}

///|
test "AppKitSurface centers and pads Styled TextField inside rounded-full host via apply_layout" {
  let win = @UiAppKit.make_vibrant_window(
    title="Padded TextField",
    width=320.0,
    height=180.0,
    chromeless=false,
  )
  let hub = @UiNative.DeviceHub::new()
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "PaddedTextFieldTest",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _msg) { ctx.set(()) },
    view=fn(_ctx, _m) {
      @UiNative.box(class="p-4 bg-white", [
        @UiNative.text_field(
          value="hello",
          on_edit=fn(_) { () },
          class="w-[180] h-9 px-3 bg-slate-900 text-white rounded-full",
          testid="padded-tf",
        ),
      ])
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, (), device_hub=hub)
  root.relayout()
  let host_view = surface
    .view_of(surface.node_by_testid("padded-tf").unwrap())
    .unwrap()
  let sub_view : @AppKit.NSView = host_view.subviews().get_as(0).unwrap()
  let tf = @AppKit.NSTextField::cast(sub_view).unwrap()
  let fr = tf.as_nsview().frame()
  assert_true(fr.origin.x >= 12.0)
  assert_true(fr.origin.y > 0.0)
  assert_true(fr.origin.y + fr.size.height < 36.0)
  root.dispose()
  surface.close()
}

///|
test "AppKitSurface clickable box preserves column layout, targeted hover restyle, and deferred attach" {
  let win = @UiAppKit.make_vibrant_window(
    title="Box Press & Targeted Hover",
    width=400.0,
    height=300.0,
    chromeless=false,
  )
  let hub = @UiNative.DeviceHub::new()
  let comp : @Ui.UiComp[Unit, Int32, Bool, @Ui.NoEnv] = @Ui.UiComp::make(
    "BoxPressTest",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, show) { ctx.set(if show { ctx.model() + 1 } else { 0 }) },
    view=fn(_ctx, count) {
      let children : Array[@Ui.ViewNode[Bool, @Ui.NoEnv]] = [
        @UiNative.box(
          class="p-2 gap-1 bg-slate-200 hover:bg-slate-300",
          on_press=true,
          testid="press-box",
          [
            @UiNative.label("top", testid="top-lbl"),
            @UiNative.label("bot", testid="bot-lbl"),
          ],
        ),
        @UiNative.label("idle-1"),
        @UiNative.label("idle-2"),
      ]
      if count > 0 {
        children.push(
          @UiNative.box(class="p-2", [
            @UiNative.row_button(on_press=false, testid="nested-deferred-btn", [
              @UiNative.label("Reset"),
            ]),
          ]),
        )
      }
      @UiNative.box(class="p-4 gap-2", children)
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, (), device_hub=hub)
  root.relayout()

  // 1. box(on_press=...) preserves Column layout (top above bot) and fires Press via click_testid
  let top_fr = surface
    .view_of(surface.node_by_testid("top-lbl").unwrap())
    .unwrap()
    .frame()
  let bot_fr = surface
    .view_of(surface.node_by_testid("bot-lbl").unwrap())
    .unwrap()
    .frame()
  assert_true(bot_fr.origin.y >= top_fr.origin.y + top_fr.size.height)

  // 2. Targeted hover restyle patches <= 1 node and skips layout
  let box_id = surface.node_by_testid("press-box").unwrap()
  surface.dispatch_event(box_id, Hover(true))
  let stats = root.frame_profiler().latest().unwrap()
  assert_true(stats.nodes_patched <= 1)
  assert_true(stats.layout_skipped)
  surface.dispatch_event(box_id, Hover(false))

  // 3. Clicking box mounts deferred multi-level subtree cleanly after commit
  assert_true(surface.click_testid("press-box"))
  assert_eq(root.model(), 1)
  let nested_id = surface.node_by_testid("nested-deferred-btn").unwrap()
  let nested_view = surface.view_of(nested_id).unwrap()
  assert_true(nested_view.superview() is Some(_))
  assert_true(nested_view.window() is Some(_))
  assert_true(surface.click_testid("nested-deferred-btn"))
  assert_eq(root.model(), 0)

  root.dispose()
  surface.close()
}

///|
test "AppKit pressable box: mouse-down / mouse-up drive PressIn, PressOut and Press on one plain view" {
  let win = @UiAppKit.make_vibrant_window(
    title="Press states",
    width=320.0,
    height=200.0,
    chromeless=false,
  )
  let hub = @UiNative.DeviceHub::new()
  let comp : @Ui.UiComp[Unit, Int32, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "PressStates",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _m) { ctx.set(ctx.model() + 1) },
    view=fn(_ctx, count) {
      @UiNative.box(class="p-4 gap-2", [
        @UiNative.box(
          class="p-2 bg-slate-200 active:bg-slate-400",
          on_press=(),
          testid="press-row",
          [@UiNative.label("count \{count}", testid="press-count")],
        ),
        @UiNative.paragraph(
          "Selectable body copy",
          selectable=true,
          testid="sel-par",
        ),
        @UiNative.paragraph("Static body copy", testid="static-par"),
      ])
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, (), device_hub=hub)
  root.relayout()
  let row_id = surface.node_by_testid("press-row").unwrap()
  let row_view = surface.view_of(row_id).unwrap()
  // One view per pressable row: no hidden NSButton, the label is its only subview.
  assert_eq(row_view.subviews().count().to_int(), 1)
  assert_true(row_view.is_flipped())
  // Labels are display-only text views unless selectable.
  let lbl_view = surface
    .view_of(surface.node_by_testid("press-count").unwrap())
    .unwrap()
  assert_true(lbl_view.is_static_text())
  assert_eq(lbl_view.subviews().count().to_int(), 0)
  assert_eq(surface.text_by_testid("press-count"), Some("count 0"))
  let static_par = surface
    .view_of(surface.node_by_testid("static-par").unwrap())
    .unwrap()
  assert_eq(static_par.subviews().count().to_int(), 0)
  let sel_par = surface
    .view_of(surface.node_by_testid("sel-par").unwrap())
    .unwrap()
  assert_eq(sel_par.subviews().count().to_int(), 1)
  assert_eq(surface.text_by_testid("sel-par"), Some("Selectable body copy"))
  let lbl_fr = lbl_view.frame()
  assert_true(lbl_fr.size.width > 20.0 && lbl_fr.size.height >= 12.0)
  // A real mouse click inside the row.
  let fr = row_view.frame()
  let in_window = row_view.convert_point_to_view(
    @CoreFoundation.CGPoint::new(fr.size.width / 2.0, fr.size.height / 2.0),
  )
  let mouse = fn(ty : @AppKit.NSEventType) {
    @AppKit.NSEvent::mouse_event_with_type(
      ty,
      location=in_window,
      modifier_flags=@Objc2Runtime.Bitflags::empty(),
      timestamp=0.0,
      window_number=win.window_number(),
      context=None,
      event_number=0L,
      click_count=1L,
      pressure=1.0,
    ).unwrap()
  }
  row_view
  .as_nsresponder()
  .mouse_down(mouse(@AppKit.NSEventType::left_mouse_down()))
  // PressIn restyles only this node (active:bg-*), no layout.
  let stats = root.frame_profiler().latest().unwrap()
  assert_eq(stats.nodes_patched, 1)
  assert_true(stats.layout_skipped)
  assert_eq(root.model(), 0)
  row_view
  .as_nsresponder()
  .mouse_up(mouse(@AppKit.NSEventType::left_mouse_up()))
  assert_eq(root.model(), 1)
  assert_eq(surface.text_by_testid("press-count"), Some("count 1"))
  root.dispose()
  surface.close()
}

///|
test "text-shadow layers, scroll_into_view and class_lists on a mounted AppKit tree" {
  let win = @UiAppKit.make_vibrant_window(
    title="Text shadow + reveal",
    width=320.0,
    height=200.0,
    chromeless=false,
  )
  let hub = @UiNative.DeviceHub::new()
  let target : @Ui.ElemRef[Unit] = @Ui.elem_ref("reveal-target")
  let comp : @Ui.UiComp[Unit, Int32, Int32, @Ui.NoEnv] = @Ui.UiComp::make(
    "TextShadowRevealTest",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _n) {
      ctx.run_one(@UiNative.scroll_into_view(target, margin=16.0))
    },
    view=fn(_ctx, _n) {
      @UiNative.box(class="flex flex-col w-[320px] h-[200px] bg-white", [
        @UiNative.scroll(grow=true, testid="ts-scroll", [
          @UiNative.label(
            "Hard edge",
            testid="ts-title",
            class="text-2xl font-bold text-black [text-shadow:2px_2px_0_#ff0000,-1px_-1px_0_#00ffff]",
          ),
          @UiNative.box(class="h-[600px] w-[100px] shrink-0 bg-slate-100", []),
          @UiNative.box(
            ref_=target,
            testid="ts-target",
            class="h-[80px] w-[100px] shrink-0 bg-slate-100",
            [],
          ),
          @UiNative.box(class="h-[600px] w-[100px] shrink-0 bg-slate-100", []),
        ]),
        @UiNative.box(
          testid="ts-go",
          class="h-[24px] w-[100px] shrink-0 bg-slate-100",
          on_press=1,
          [],
        ),
      ])
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, (), device_hub=hub)
  root.relayout()

  // Layer 2 of the text-shadow list rides the label's CALayer shadow (layer 1
  // is the NSShadow attribute of the attributed string).
  let title = surface
    .view_of(surface.node_by_testid("ts-title").unwrap())
    .unwrap()
  let layer = title.layer().unwrap()
  assert_true(layer.shadow_opacity() > 0.99)
  assert_eq(layer.shadow_radius(), 0.0)
  let off = layer.shadow_offset()
  assert_eq((off.width, off.height), (-1.0, -1.0))

  // Mounted class lists are reported once each, in document order.
  let lists = root.class_lists()
  assert_eq(lists[0], "flex flex-col w-[320px] h-[200px] bg-white")
  let mut tall = 0
  for c in lists {
    if c == "h-[600px] w-[100px] shrink-0 bg-slate-100" {
      tall += 1
    }
  }
  assert_eq(tall, 1)

  // scroll_into_view brings the referenced node to the top of its scroller,
  // keeping the requested margin.
  let target_view = surface
    .view_of(surface.node_by_testid("ts-target").unwrap())
    .unwrap()
  let scroll_view = surface
    .view_of(surface.node_by_testid("ts-scroll").unwrap())
    .unwrap()
  // Window coordinates are y-up: distance from the scroller's top edge down
  // to the target's top edge.
  let gap = fn() {
    let top = scroll_view.convert_rect_to_view(scroll_view.bounds())
    let tgt = target_view.convert_rect_to_view(target_view.bounds())
    top.origin.y + top.size.height - (tgt.origin.y + tgt.size.height)
  }
  assert_true(gap() > 600.0)
  assert_true(surface.click_testid("ts-go"))
  assert_eq(gap(), 16.0)
  root.dispose()
  surface.close()
}

///|
test "background-image layers, repeat tiles and pointer-events-none on a mounted AppKit tree" {
  let win = @UiAppKit.make_vibrant_window(
    title="Background paint",
    width=320.0,
    height=200.0,
    chromeless=false,
  )
  let hub = @UiNative.DeviceHub::new()
  let comp : @Ui.UiComp[Unit, Int32, Int32, @Ui.NoEnv] = @Ui.UiComp::make(
    "BackgroundPaintTest",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, msg) { ctx.set(msg) },
    view=fn(_ctx, n) {
      let pass = if n == 0 { "pointer-events-none " } else { "" }
      @UiNative.box(class="relative w-[320px] h-[200px] bg-white", [
        @UiNative.box(
          testid="bp-canvas",
          class="pointer-events-none absolute inset-0 rounded-[12px] [background-image:radial-gradient(40%_30%_at_25%_50%,#ff0000,transparent_100%),linear-gradient(90deg,rgba(0,0,255,0.5),transparent_50%)]",
          [],
        ),
        @UiNative.box(
          testid="bp-under",
          class="absolute left-[20px] top-[20px] w-[100px] h-[40px] bg-slate-200",
          on_press=1,
          [],
        ),
        @UiNative.box(
          testid="bp-texture",
          class="\{pass}absolute inset-0 [background-image:repeating-linear-gradient(0deg,rgba(0,0,0,0.9)_0px,rgba(0,0,0,0.9)_1px,transparent_1px,transparent_3px)] [opacity:0.25] [mix-blend-mode:multiply]",
          [],
        ),
      ])
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, (), device_hub=hub)
  root.relayout()
  let view = fn(id : String) {
    surface.view_of(surface.node_by_testid(id).unwrap()).unwrap()
  }
  let paint_layers = fn(v : @AppKit.NSView) {
    v.layer().unwrap().sublayer_list().filter(fn(l) { l.z_position() == -0.5 })
  }

  // Full-box layers: one CAGradientLayer each, last CSS layer first (bottom).
  let canvas = paint_layers(view("bp-canvas"))
  assert_eq(canvas.length(), 2)
  let linear = @QuartzCore.CAGradientLayer::from_object(canvas[0].as_object())
  let radial = @QuartzCore.CAGradientLayer::from_object(canvas[1].as_object())
  assert_eq(linear.type_(), "axial")
  assert_eq(radial.type_(), "radial")
  let f = canvas[1].frame()
  assert_eq((f.size.width, f.size.height), (320.0, 200.0))
  assert_eq(canvas[1].corner_radius(), 12.0)
  // 40% x 30% ellipse centred at 25% / 50% of a 320 x 200 box (flipped view).
  let s = radial.start_point()
  let e = radial.end_point()
  assert_eq((s.x, s.y), (0.25, 0.5))
  assert_true((e.x - 0.65).abs() < 1.0e-9 && (e.y - 0.8).abs() < 1.0e-9)
  // 90deg runs left to right across the whole width.
  let ls = linear.start_point()
  let le = linear.end_point()
  assert_true(ls.x.abs() < 1.0e-9 && (le.x - 1.0).abs() < 1.0e-9)
  assert_true((ls.y - 0.5).abs() < 1.0e-9 && (le.y - 0.5).abs() < 1.0e-9)

  // Repeat tile: one pattern-filled layer with the blend filter; the node's
  // own alpha carries [opacity:...].
  let texture_view = view("bp-texture")
  let texture = paint_layers(texture_view)
  assert_eq(texture.length(), 1)
  assert_true(texture[0].compositing_filter() is Some(_))
  assert_eq(texture_view.alpha_value(), 0.25)

  // pointer-events-none: both overlays are skipped by hit testing, so the box
  // under them takes the click.
  let under = view("bp-under")
  let hit = fn() {
    let p = under.convert_point_to_view(
      @CoreFoundation.CGPoint::new(10.0, 10.0),
    )
    let root_view = surface.root_nsview()
    let q = match root_view.superview() {
      Some(sv) => sv.convert_point_from_view(p)
      None => p
    }
    root_view.hit_test(q)
  }
  let is_view = fn(a : @AppKit.NSView?, b : @AppKit.NSView) {
    match a {
      Some(v) => @Objc2Runtime.object_is_equal(v.as_object(), b.as_object())
      None => false
    }
  }
  assert_true(is_view(hit(), under))
  assert_eq(root.model(), 0)
  // Dropping the class makes the texture a hit target again.
  surface.dispatch_event(surface.node_by_testid("bp-under").unwrap(), Press)
  assert_eq(root.model(), 1)
  assert_true(is_view(hit(), texture_view))
  root.dispose()
  surface.close()
}

///|
test "background-attachment: fixed keeps the image box in the scroll viewport" {
  let win = @UiAppKit.make_vibrant_window(
    title="Fixed canvas",
    width=320.0,
    height=200.0,
    chromeless=false,
  )
  let hub = @UiNative.DeviceHub::new()
  let comp : @Ui.UiComp[Unit, Int32, Int32, @Ui.NoEnv] = @Ui.UiComp::make(
    "FixedCanvasTest",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, msg) { ctx.set(msg) },
    view=fn(_ctx, _n) {
      @UiNative.box(class="flex flex-col w-[320px] h-[200px] bg-white", [
        @UiNative.scroll(grow=true, testid="fx-scroll", [
          @UiNative.box(class="h-[50px] w-[100px] shrink-0", []),
          @UiNative.box(class="relative h-[900px] w-[300px] shrink-0", [
            @UiNative.box(
              testid="fx-canvas",
              class="pointer-events-none absolute inset-0 overflow-hidden [background-image:radial-gradient(50%_50%_at_50%_50%,#ff0000,transparent_100%)] [background-attachment:fixed]",
              [],
            ),
          ]),
        ]),
      ])
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, (), device_hub=hub)
  root.relayout()
  let canvas = surface
    .view_of(surface.node_by_testid("fx-canvas").unwrap())
    .unwrap()
  let scroll_h = surface.frame_by_testid("fx-scroll").unwrap().height()
  let box = fn() {
    let layers = canvas
      .layer()
      .unwrap()
      .sublayer_list()
      .filter(fn(l) { l.z_position() == -0.5 })
    let f = layers[0].frame()
    (layers.length(), f.origin.y, f.size.width, f.size.height)
  }
  // At rest the node starts 50pt into the viewport: the box sits at its top,
  // one viewport tall and as wide as the node.
  assert_eq(box(), (1, 0.0, 300.0, scroll_h))
  // Scrolled 250pt, the node's top is 200pt above the viewport: the box
  // follows so it stays where the viewport is.
  assert_true(surface.scroll_testid("fx-scroll", 0.0, 250.0))
  assert_eq(box(), (1, 200.0, 300.0, scroll_h))
  root.dispose()
  surface.close()
}

///|
test "AppKit mounts rich_text with mixed sans + mono runs and wraps cleanly" {
  let win = @UiAppKit.make_vibrant_window(
    title="Rich text test",
    width=360.0,
    height=200.0,
    chromeless=false,
  )
  let hub = @UiNative.DeviceHub::new()
  let comp : @Ui.UiComp[Unit, Int32, Int32, @Ui.NoEnv] = @Ui.UiComp::make(
    "RichTextAppKitTest",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, msg) { ctx.set(msg) },
    view=fn(_ctx, _n) {
      @UiNative.box(class="flex flex-col w-[260px] p-4 gap-2 bg-white", [
        @UiNative.rich_text(
          [
            @UiNative.text_run("One "),
            @UiNative.text_run(
              "DesignSystemSpec ",
              class="font-mono text-sm leading-6 text-foreground",
            ),
            @UiNative.text_run("drives everything below compiled live by "),
            @UiNative.text_run(
              "TailwindSheet",
              class="font-mono text-sm leading-6 text-foreground",
            ),
            @UiNative.text_run("."),
          ],
          class="text-base text-muted-foreground",
          testid="rt-para",
        ),
        @UiNative.rich_text(
          [
            @UiNative.text_run("Add "),
            @UiNative.text_run("solve_fill_pair", class="font-mono text-xs"),
            @UiNative.text_run(" to ColorsDesign"),
          ],
          class="text-sm text-muted-foreground line-through",
          testid="rt-strike",
        ),
      ])
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, (), device_hub=hub)
  root.relayout()
  let pf = surface.frame_by_testid("rt-para").unwrap()
  let sf = surface.frame_by_testid("rt-strike").unwrap()
  assert_true(pf.width() > 150.0)
  assert_true(pf.height() >= 48.0)
  assert_true(sf.width() > 100.0)
  assert_true(sf.height() >= 18.0)
  root.dispose()
  surface.close()
}

///|
test "AppKit titlebar_safe_insets and configure_window_chrome" {
  // 1. fit_screen=false honors exact dimensions + explicit vibrancy material
  let win = @UiAppKit.make_vibrant_window(
    title="Chrome Matrix Test",
    width=420.0,
    height=240.0,
    min_width=200.0,
    min_height=160.0,
    chromeless=true,
    fit_screen=false,
    material=@AppKit.NSVisualEffectMaterial::sidebar(),
    chrome={
      ..@UiAppKit.WindowChromeOptions::default(),
      toolbar_style: Some(@AppKit.NSWindowToolbarStyle::unified_compact()),
      titlebar_separator_style: Some(@AppKit.NSTitlebarSeparatorStyle::none()),
      window_level: Some(@UiAppKit.WindowLevel::Floating),
      exclude_from_capture: Some(true),
    },
  )
  assert_eq(win.level(), 3L)
  assert_eq(win.sharing_type(), @AppKit.NSWindowSharingType::none())
  let close_btn = win
    .standard_window_button(@AppKit.NSWindowButton::close_button())
    .unwrap()
  let orig_close_x = close_btn.as_nsview().frame().origin.x
  // Applying traffic_light_offset twice must be idempotent against captured baseline.
  @UiAppKit.configure_window_chrome(win, {
    ..@UiAppKit.WindowChromeOptions::default(),
    traffic_light_offset: Some((24.0, 0.0)),
  })
  let shifted_once = close_btn.as_nsview().frame().origin.x
  @UiAppKit.configure_window_chrome(win, {
    ..@UiAppKit.WindowChromeOptions::default(),
    traffic_light_offset: Some((24.0, 0.0)),
  })
  let shifted_twice = close_btn.as_nsview().frame().origin.x
  assert_true((shifted_once - (orig_close_x + 24.0)).abs() <= 0.5)
  assert_true((shifted_twice - shifted_once).abs() <= 0.5)

  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "ChromeSafeAreaComp",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_ctx, _m) {
      @UiNative.hstack(
        padding=@UiNative.Insets::all(8.0),
        titlebar_safe_area=true,
        testid="chrome-tb",
        [@UiNative.label("Titlebar", testid="chrome-lbl")],
      )
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, ())
  root.relayout()
  let lbl_shifted = surface.frame_by_testid("chrome-lbl").unwrap()
  assert_true(lbl_shifted.x >= 96.0)

  // Non-chromeless window computes zero titlebar_safe_insets
  let plain_win = @UiAppKit.make_vibrant_window(
    title="Plain Window",
    width=420.0,
    height=240.0,
    chromeless=false,
    fit_screen=false,
  )
  let (plain_surface, plain_root) = @UiAppKit.mount_window(plain_win, comp, ())
  plain_root.relayout()
  let lbl_plain = plain_surface.frame_by_testid("chrome-lbl").unwrap()
  assert_true((lbl_plain.x - 8.0).abs() <= 0.5)

  plain_root.dispose()
  plain_surface.close()
  root.dispose()
  surface.close()
}

///|
test "AppKit accessibility_announce and window_drag region" {
  let win = @UiAppKit.make_vibrant_window(
    title="A11y and Drag Test",
    width=380.0,
    height=200.0,
    chromeless=true,
    fit_screen=false,
  )
  let comp : @Ui.UiComp[Unit, Unit, String, @Ui.NoEnv] = @Ui.UiComp::make(
    "A11yDragComp",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, msg) {
      match msg {
        "announce" =>
          ctx.run_one(@UiNative.announce_accessibility("Theme applied"))
        "announce_empty" => ctx.run_one(@UiNative.announce_accessibility(""))
        _ => ctx.set(())
      }
    },
    view=fn(_ctx, _m) {
      @UiNative.vstack(testid="a11y-root", [
        @UiNative.hstack(height=36.0, window_drag=true, testid="drag-header", [
          @UiNative.label("Header"),
        ]),
        @UiNative.button("Announce", on_press="announce", testid="announce-btn"),
      ])
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, ())
  root.relayout()
  let drag_id = surface.node_by_testid("drag-header").unwrap()
  assert_true(surface.is_window_drag(drag_id))
  assert_false(
    surface.is_window_drag(surface.node_by_testid("announce-btn").unwrap()),
  )
  assert_true(surface.frame_by_testid("drag-header").unwrap().height() >= 36.0)
  assert_true(surface.click_testid("announce-btn"))
  assert_eq(surface.last_announcement(), "Theme applied")
  root.send("announce_empty")
  root.flush()
  assert_eq(surface.last_announcement(), "")
  root.dispose()
  surface.close()
}

///|
test "AppKit popover focus restore, switch auto-size, cache trim, and secure field" {
  let win = @UiAppKit.make_vibrant_window(
    title="Controls Port Test",
    width=460.0,
    height=320.0,
    chromeless=false,
    fit_screen=false,
  )
  let input_ref : @Ui.ElemRef[Unit] = @Ui.elem_ref("controls-port-input")
  // model: (pop_open, secure, text_val)
  let comp : @Ui.UiComp[Unit, (Bool, Bool, String), String, @Ui.NoEnv] = @Ui.UiComp::make(
    "ControlsPortComp",
    init=fn(ctx) { ctx.set((false, true, "secret-token")) },
    update=fn(ctx, msg) {
      let (pop_open, sec, txt) = ctx.model()
      match msg {
        "toggle_pop" => ctx.set((!pop_open, sec, txt))
        "dismiss_pop" => ctx.set((false, sec, txt))
        "toggle_sec" => ctx.set((pop_open, !sec, txt))
        "focus_input" => ctx.run_one(@UiNative.focus(input_ref))
        _ => ctx.set((pop_open, sec, msg))
      }
    },
    view=fn(_ctx, st) {
      let (pop_open, sec, txt) = st
      @UiNative.vstack(spacing=8.0, padding=@UiNative.Insets::all(12.0), [
        @UiNative.text_field(
          value=txt,
          on_edit=fn(v) { v },
          placeholder="Enter secret",
          secure=sec,
          ref_=input_ref,
          testid="sec-field",
        ),
        @UiNative.hstack(spacing=8.0, [
          @UiNative.switch(
            checked=true,
            on_change=fn(_) { "noop" },
            class="w-[36px]",
            testid="sw-mini",
          ),
          @UiNative.switch(
            checked=true,
            on_change=fn(_) { "noop" },
            class="w-[44px]",
            testid="sw-small",
          ),
          @UiNative.switch(
            checked=true,
            on_change=fn(_) { "noop" },
            class="w-[64px]",
            testid="sw-large",
          ),
        ]),
        @UiNative.menu_button(
          "Actions",
          [
            ("a", "Alpha"),
            ("---", "---"),
            ("__disabled:x", "Disabled"),
            ("b", "Beta"),
          ],
          selected="b",
          on_select=fn(s) { s },
          testid="rich-menu",
        ),
        @UiNative.popover(
          open=pop_open,
          on_toggle="toggle_pop",
          on_dismiss="dismiss_pop",
          title="Pop",
          testid="focus-pop",
          [@UiNative.label("Inside popover")],
        ),
      ])
    },
  )
  let (surface, root) = @UiAppKit.mount_window(win, comp, ())
  root.relayout()

  // 1. Switch auto-sizes to fit narrow/wide slots without clipping
  let get_sw_size = fn(tid : String) {
    let host = surface.view_of(surface.node_by_testid(tid).unwrap()).unwrap()
    let sub : @AppKit.NSView = host.subviews().get_as(0).unwrap()
    @AppKit.NSControl::from_object(sub.as_object()).control_size()
  }
  assert_eq(get_sw_size("sw-mini"), @AppKit.NSControlSize::mini())
  assert_eq(get_sw_size("sw-small"), @AppKit.NSControlSize::small())
  assert_eq(get_sw_size("sw-large"), @AppKit.NSControlSize::large())

  // 2. Secure TextField mounts NSSecureTextField and preserves text on toggle
  let get_tf = fn() {
    let host = surface
      .view_of(surface.node_by_testid("sec-field").unwrap())
      .unwrap()
    let sub : @AppKit.NSView = host.subviews().get_as(0).unwrap()
    @AppKit.NSTextField::from_object(sub.as_object())
  }
  let tf_secure = get_tf()
  assert_true(@AppKit.NSSecureTextField::cast(tf_secure.as_object()) is Some(_))
  assert_eq(tf_secure.text(), "secret-token")

  root.send("toggle_sec")
  root.flush()
  let tf_plain = get_tf()
  assert_true(@AppKit.NSSecureTextField::cast(tf_plain.as_object()) is None)
  assert_eq(tf_plain.text(), "secret-token")

  // 3. Popover open -> programmatic dismiss keeps surface/focus state healthy
  root.send("focus_input")
  root.flush()
  assert_true(surface.click_testid("focus-pop"))
  assert_true(root.model().0)
  root.send("dismiss_pop")
  root.flush()
  assert_false(root.model().0)

  // 4. trim_caches succeeds and subsequent relayout remains intact
  surface.trim_caches()
  assert_false(surface.is_occluded())
  root.relayout()
  assert_true(surface.frame_by_testid("rich-menu").unwrap().width() > 0.0)

  root.dispose()
  surface.close()
}

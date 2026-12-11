///|
/// Host-safe and live iOS Simulator E2E tests for `UiUIKit`.
///
/// On plain macOS (`is_uikit_available() == false`), verifies color/surface
/// token resolution, slider snapping, insets conversion, and font weight math.
/// Inside iOS Simulator (`is_uikit_available() == true`), exercises a live
/// `UIWindow` + `UIKitSurface` + `UiNativeReconciler` tree across all
/// `NativeKind`s, controlled-widget guards, host effects, `DeviceHub`, custom
/// views, sticky z-ordering, and Retina PNG capture.

///|
let test_png_1x1 : Bytes = b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01\x08\x06\x00\x00\x00\x1f\x15\xc4\x89\x00\x00\x00\nIDATx\x9cc\x00\x01\x00\x00\x05\x00\x01\r\n-\xb4\x00\x00\x00\x00IEND\xaeB`\x82"

///|
test "host-safe token palettes, slider snapping, insets, and font weights" {
  let (lr, lg, lb, la) = @UiUIKit.resolve_color_rgba(Primary, dark=false)
  assert_eq((lr, lg, lb, la), (0.0, 0.0, 0.0, 1.0))
  let (dr, dg, db, da) = @UiUIKit.resolve_color_rgba(Primary, dark=true)
  assert_eq((dr, dg, db, da), (1.0, 1.0, 1.0, 1.0))

  assert_true(@UiUIKit.resolve_surface_rgba(None) is None)
  assert_true(@UiUIKit.resolve_surface_rgba(Window, dark=false) is Some(_))
  assert_true(@UiUIKit.resolve_surface_rgba(Card, dark=true) is Some(_))
  assert_true(@UiUIKit.resolve_surface_rgba(Popover, dark=true) is Some(_))

  assert_eq(@UiUIKit.snap_slider_value(-5.0, 0.0, 10.0, 0.5), 0.0)
  assert_eq(@UiUIKit.snap_slider_value(12.0, 0.0, 10.0, 0.5), 10.0)
  assert_eq(@UiUIKit.snap_slider_value(2.7, 0.0, 10.0, 0.5), 2.5)
  assert_eq(@UiUIKit.snap_slider_value(3.3, 0.0, 10.0, 0.0), 3.3)

  let ins = @UiUIKit.insets_from_ui_edge_insets(
    @UIKit.UIEdgeInsets::new(47.0, 0.0, 34.0, 0.0),
  )
  assert_eq(ins.top, 47.0)
  assert_eq(ins.bottom, 34.0)
  assert_eq(@UiUIKit.font_weight_raw(Regular), 0.0)
  assert_eq(@UiUIKit.font_weight_raw(Bold), 0.40)
}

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
  scroll_y : Double
  refreshed : Int32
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
  Scrolled(Double, Double)
  DoRefresh
  FocusInput
  BlurInput
  FocusDone(Bool)
  BlurDone(Bool)
  ClearInput
  SelectInput
  CopyNote
  UpdateTitle(String)
  VibrateNow
  ShareNow
}

///|
fn demo_comp(
  input_ref : @Ui.ElemRef[Unit],
) -> @Ui.UiComp[Unit, DemoModel, DemoMsg, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "UIKitDemo",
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
        scroll_y: 0.0,
        refreshed: 0,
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
        Scrolled(_x, y) => ctx.set({ ..model, scroll_y: y, })
        DoRefresh => ctx.set({ ..model, refreshed: model.refreshed + 1, })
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
        ClearInput => ctx.run_one(@UiNative.clear_text(input_ref))
        SelectInput =>
          ctx.run_one(@UiNative.set_selection(input_ref, start=0, end=4))
        CopyNote => ctx.run_one(@UiNative.copy_clipboard("copied-from-uikit"))
        UpdateTitle(t) => ctx.run_one(@UiNative.set_window_title(t))
        VibrateNow => ctx.run_one(@UiNative.vibrate(style=Selection))
        ShareNow => ctx.run_one(@UiNative.share("share-uikit-note"))
      }
    },
    view=fn(_ctx, model) {
      @UiNative.vstack(
        spacing=10.0,
        padding=@UiNative.Insets::all(16.0),
        surface=Window,
        testid="root-vstack",
        [
          @UiNative.hstack(
            spacing=8.0,
            surface=Toolbar,
            padding=@UiNative.Insets::xy(10.0, 6.0),
            corner_radius=8.0,
            border=true,
            testid="toolbar",
            [
              @UiNative.icon(
                "sparkles",
                size=16.0,
                color=Accent,
                testid="hdr-icon",
              ),
              @UiNative.label(
                "Clicks: \{model.clicks}",
                role=HeroTitle,
                color=Primary,
                testid="hdr-title",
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
                width=220.0,
                height=100.0,
                testid="pop-info",
                [@UiNative.label("Popover Body", testid="pop-body")],
              ),
            ],
          ),
          @UiNative.divider(testid="div-h"),
          @UiNative.scroll(
            spacing=8.0,
            padding=@UiNative.Insets::all(8.0),
            grow=true,
            surface=Sidebar,
            corner_radius=8.0,
            on_scroll=fn(x, y) { Scrolled(x, y) },
            testid="main-scroll",
            [
              @UiNative.refresh_control(
                refreshing=false,
                on_refresh=DoRefresh,
                testid="pull-refresh",
              ),
              @UiNative.row_button(
                on_press=ClickRow,
                selected=true,
                padding=@UiNative.Insets::xy(10.0, 6.0),
                corner_radius=6.0,
                testid="row-first",
                [@UiNative.label("First Row", weight=Medium)],
              ),
              @UiNative.checkbox(
                "Complete task",
                checked=model.checked,
                on_change=fn(b) { ToggleCheck(b) },
                testid="chk-task",
              ),
              @UiNative.switch(
                checked=model.switched,
                on_change=fn(b) { ToggleSwitch(b) },
                title="Offline Sync",
                testid="sw-sync",
              ),
              @UiNative.search_field(
                value=model.query,
                on_edit=fn(s) { EditQuery(s) },
                on_submit=fn(s) { SubmitQuery(s) },
                placeholder="Search…",
                ref_=input_ref,
                testid="tf-search",
              ),
              @UiNative.slider(
                value=model.slider_val,
                on_change=fn(v) { ChangeSlider(v) },
                min=0.0,
                max=1.0,
                step=0.25,
                testid="sl-val",
              ),
              @UiNative.progress(
                value=model.slider_val,
                min=0.0,
                max=1.0,
                testid="prog-val",
              ),
              @UiNative.activity_indicator(animating=true, testid="spinner"),
              @UiNative.image(
                @UiNative.ImageSource::RawBytes(test_png_1x1),
                fit=Contain,
                width=24.0,
                height=24.0,
                testid="img-raw",
              ),
              @UiNative.paragraph(
                "Longer paragraph text for UIKit sizeThatFits wrapping verification.",
                testid="para-body",
              ),
              @UiNative.with_transform(
                @UiNative.with_opacity(
                  @UiNative.button(
                    "Increment",
                    on_press=ClickBtn,
                    variant="accent",
                    testid="btn-inc",
                  ),
                  0.9,
                ),
                translate_x=4.0,
                translate_y=2.0,
              ),
              @UiNative.custom_view(
                "BadgeBox",
                width=80.0,
                height=24.0,
                testid="custom-badge",
              ),
            ],
          ),
        ],
      )
    },
  )
}

///|
test "live UIKitSurface E2E across all NativeKinds, effects, DeviceHub, and Retina PNG" {
  if !@UiUIKit.is_uikit_available() {
    return
  }
  let input_ref : @Ui.ElemRef[Unit] = @Ui.elem_ref("uikit-input-ref")
  let win = @UiUIKit.make_uikit_window(width=420.0, height=760.0)
  win.make_key_and_visible()
  let hub = @UiNative.DeviceHub::new()
  let surface = @UiUIKit.UIKitSurface::new(win)
  surface.attach_device_hub(hub)
  let custom_created : Ref[Int32] = { val: 0, }
  surface.define_view(
    "BadgeBox",
    @UiNativeReconciler.CustomViewSpec::make(
      create=fn() {
        custom_created.val += 1
        let v = @UIKit.UIView::new_with_frame(
          @CoreFoundation.CGRect::new(0.0, 0.0, 80.0, 24.0),
        )
        surface.register_view(v)
      },
      measure_leaf=fn(_id, _w, _h) { (80.0, 24.0) },
    ),
  )
  let root = @UiNativeReconciler.mount_root(
    surface.host_ops(),
    demo_comp(input_ref),
    (),
  )
  assert_eq(custom_created.val, 1)
  assert_true(surface.node_by_testid("root-vstack") is Some(_))
  assert_eq(surface.text_by_testid("hdr-title"), Some("Clicks: 0"))

  // Button tap & RowButton tap
  assert_true(surface.tap_testid("btn-inc"))
  assert_eq(root.model().clicks, 1)
  assert_eq(surface.text_by_testid("hdr-title"), Some("Clicks: 1"))
  assert_true(surface.tap_testid("row-first"))
  assert_eq(root.model().clicks, 11)

  // Controlled UITextField edit + BLOCK rejection + Enter submit
  assert_true(surface.edit_testid("tf-search", "alps"))
  assert_eq(root.model().query, "alps")
  assert_eq(surface.text_by_testid("tf-search"), Some("alps"))
  assert_true(surface.edit_testid("tf-search", "BLOCK-me"))
  assert_eq(root.model().query, "alps")
  assert_eq(surface.text_by_testid("tf-search"), Some("alps"))
  assert_true(surface.press_key_testid("tf-search", "Enter"))
  assert_eq(root.model().submitted, "alps")

  // Checkbox, Switch, Segmented, MenuButton, Slider, Scroll
  assert_true(surface.toggle_testid("chk-task", true))
  assert_true(root.model().checked)
  assert_true(surface.toggle_testid("sw-sync", false))
  assert_false(root.model().switched)
  assert_true(surface.select_testid("seg-filter", "done"))
  assert_eq(root.model().tab, "done")
  assert_true(surface.select_testid("menu-actions", "archive"))
  assert_eq(root.model().menu_choice, "archive")
  assert_true(surface.set_num_testid("sl-val", 0.72))
  assert_eq(root.model().slider_val, 0.75)
  assert_true(surface.scroll_testid("main-scroll", 0.0, 40.0))
  assert_eq(root.model().scroll_y, 40.0)

  // Popover open + dismiss
  assert_true(surface.tap_testid("pop-info"))
  assert_true(root.model().popover_open)
  assert_true(surface.node_by_testid("pop-body") is Some(_))
  assert_true(surface.dismiss_testid("pop-info"))
  assert_false(root.model().popover_open)
  assert_eq(root.model().dismiss_count, 1)

  // Host effects: clipboard, window title, focus/blur, vibrate, share, clear_text, selection
  root.send(CopyNote)
  root.flush()
  assert_eq(surface.last_clipboard(), "copied-from-uikit")
  root.send(UpdateTitle("UIKit Title"))
  root.flush()
  assert_eq(surface.window_title(), "UIKit Title")
  root.send(FocusInput)
  root.flush()
  ignore(root.model().focus_ok)
  root.send(BlurInput)
  root.flush()
  ignore(root.model().blur_ok)
  root.send(VibrateNow)
  root.flush()
  assert_eq(surface.vibrate_count(), 1)
  root.send(ShareNow)
  root.flush()
  assert_true(surface.last_shared().contains("share-uikit-note"))
  root.send(SelectInput)
  root.flush()
  root.send(ClearInput)
  root.flush()
  assert_eq(root.model().query, "")

  // Light / Dark UIUserInterfaceStyle + DeviceHub sync
  surface.set_appearance(Some(true))
  assert_eq(hub.state().color_scheme, @UiNative.ColorScheme::Dark)
  surface.set_appearance(Some(false))
  assert_eq(hub.state().color_scheme, @UiNative.ColorScheme::Light)

  // Snapshot JSON & Retina PNG capture
  let snap = surface.snapshot_json().stringify()
  assert_true(snap.contains("UIKit Title"))
  assert_true(surface.capture_window_png("/tmp/uikit_surface_unit_test.png"))
  let url = @Foundation.NSURL::file_url_with_path(
    "/tmp/uikit_surface_unit_test.png",
  )
  match @Foundation.NSData::data_with_contents_of_url(url) {
    Some(data) => assert_true(data.length() > 100UL)
    None => abort("expected PNG data at /tmp/uikit_surface_unit_test.png")
  }
  match
    @UIKit.UIImage::image_with_contents_of_file(
      "/tmp/uikit_surface_unit_test.png",
    ) {
    Some(captured_img) =>
      match captured_img.to_rgba_bytes() {
        Some((pw, ph, rgba)) => {
          assert_true(pw > 0 && ph > 0)
          assert_eq(rgba.length(), (pw * ph * 4).to_int())
        }
        None => abort("expected RGBA bytes from UIImage::to_rgba_bytes")
      }
    None => abort("expected UIImage from /tmp/uikit_surface_unit_test.png")
  }

  root.dispose()
  surface.close()
}

///|
priv struct UkPatchModel {
  dimmed : Bool
  thick_border : Bool
}

///|
priv enum UkPatchMsg {
  SetDimmed(Bool)
  SetThickBorder(Bool)
}

///|
test "UI-P0-2, UI-P1-1 & UI-P1-3: UIKit dark:* sync, VisualPatch incremental updates, italic mono font, safeArea, and keyboard" {
  if !@UiUIKit.is_uikit_available() {
    return
  }
  let win = @UiUIKit.make_uikit_window(width=420.0, height=760.0)
  win.make_key_and_visible()
  let hub = @UiNative.DeviceHub::new()
  let comp : @Ui.UiComp[Unit, UkPatchModel, UkPatchMsg, @Ui.NoEnv] = @Ui.UiComp::make(
    "UIKitDarkPatch",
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
      let lbl_cls = if m.thick_border {
        "italic font-mono text-xl text-slate-900 dark:text-white"
      } else {
        "italic font-mono text-base text-slate-900 dark:text-white"
      }
      @UiNative.vstack(class="p-4", [
        @UiNative.box(class=card_cls, testid="uk-vp-card", [
          @UiNative.label("Italic Mono", class=lbl_cls, testid="uk-vp-lbl"),
        ]),
        @UiNative.box(class="pt-safe pb-safe px-safe", testid="uk-safe-box", [
          @UiNative.box(class="h-6 w-20", testid="uk-safe-inner", []),
        ]),
      ])
    },
  )
  let (surface, root) = @UiUIKit.mount_window(win, comp, (), device_hub=hub)
  surface.set_appearance(Some(false))
  let card_id = surface.node_by_testid("uk-vp-card").unwrap()
  let card_view = surface.view_of(card_id).unwrap()
  let lbl_id = surface.node_by_testid("uk-vp-lbl").unwrap()
  let lbl_view = surface.view_of(lbl_id).unwrap()
  let lbl_sub = lbl_view.subview_list()[0]
  let lbl = @UIKit.UILabel::cast(lbl_sub).unwrap()

  // 1. italic + font-mono resolved via UIFont::resolve_styled
  let init_font = lbl.font().unwrap()
  assert_true(
    init_font
    .font_descriptor()
    .symbolic_traits()
    .contains(@UIKit.UIFontDescriptorSymbolicTraits::trait_italic()),
  )

  // 2. dark:* appearance switching updates UIView.backgroundColor and DeviceHub
  let light_bg = card_view.background_color().unwrap()
  surface.set_appearance(Some(true))
  assert_eq(hub.state().color_scheme, @UiNative.ColorScheme::Dark)
  let dark_bg = card_view.background_color().unwrap()
  assert_true(dark_bg != light_bg)
  surface.set_appearance(Some(false))
  assert_eq(hub.state().color_scheme, @UiNative.ColorScheme::Light)
  let back_light_bg = card_view.background_color().unwrap()
  assert_true(back_light_bg == light_bg)

  // 3. VisualPatch incremental update: opacity/transform must NOT reset border or font!
  let card_layer = card_view.layer()
  assert_eq(card_layer.border_width(), 2.0)
  card_layer.set_border_width(7.0)
  let sentinel_font = @UIKit.UIFont::system_font_of_size(29.0)
  lbl.set_font(sentinel_font)

  root.send(SetDimmed(true))
  root.flush()
  assert_true((card_view.alpha() - 0.5).abs() < 1.0e-3)
  assert_eq(card_layer.border_width(), 7.0)
  assert_eq(lbl.font().unwrap().point_size_value(), 29.0)

  // Real border + font size change updates them
  root.send(SetThickBorder(true))
  root.flush()
  assert_eq(card_layer.border_width(), 4.0)
  assert_eq(lbl.font().unwrap().point_size_value(), 20.0)

  // 4. Real keyboard frame change updates DeviceHub with actual height & duration_ms
  let kb_name = @UIKit.ui_keyboard_will_change_frame_notification().unwrap_or(
    "UIKeyboardWillChangeFrameNotification",
  )
  let end_key = @UIKit.ui_keyboard_frame_end_user_info_key().unwrap_or(
    "UIKeyboardFrameEndUserInfoKey",
  )
  let dur_key = @UIKit.ui_keyboard_animation_duration_user_info_key().unwrap_or(
    "UIKeyboardAnimationDurationUserInfoKey",
  )
  let info = @Foundation.NSMutableDictionary::new()
  let kb_rect = @CoreFoundation.CGRect::new(0.0, 480.0, 420.0, 280.0)
  info.set_object_for_key(
    @UIKit.ns_value_value_with_cg_rect(kb_rect).as_nsobject(),
    @Foundation.NSString::of(end_key).as_nsobject(),
  )
  info.set_object_for_key(
    @Foundation.NSNumber::number_with_double(0.35).as_nsobject(),
    @Foundation.NSString::of(dur_key).as_nsobject(),
  )
  let center = @Foundation.NSNotificationCenter::default_center()
  center.post_notification_name(
    @Foundation.NSString::of(kb_name),
    user_info=info.as_nsdictionary(),
  )
  assert_true(hub.state().keyboard.visible)
  assert_true((hub.state().keyboard.height - 280.0).abs() < 1.0)
  assert_true((hub.state().keyboard.animation_duration_ms - 350.0).abs() < 1.0)

  // Keyboard hide frame -> visible=false, height=0.0
  let hide_info = @Foundation.NSMutableDictionary::new()
  hide_info.set_object_for_key(
    @UIKit.ns_value_value_with_cg_rect(
      @CoreFoundation.CGRect::new(0.0, 760.0, 420.0, 280.0),
    ).as_nsobject(),
    @Foundation.NSString::of(end_key).as_nsobject(),
  )
  hide_info.set_object_for_key(
    @Foundation.NSNumber::number_with_double(0.20).as_nsobject(),
    @Foundation.NSString::of(dur_key).as_nsobject(),
  )
  center.post_notification_name(
    @Foundation.NSString::of(kb_name),
    user_info=hide_info.as_nsdictionary(),
  )
  assert_false(hub.state().keyboard.visible)
  assert_eq(hub.state().keyboard.height, 0.0)

  // 5. Live UIView::on_safe_area_change syncs DeviceHub -> FabricStyle (pt-safe/pb-safe/px-safe)
  //    and exercises UIColor::with_cg_color & UITraitSnapshot without Perceus UAF
  @UIKit.UIColor::separator_color().with_cg_color(fn(cg) {
    card_layer.set_border_color(Some(cg))
  })
  let trait_snap = card_view.trait_snapshot()
  assert_true(trait_snap.display_scale > 0.0)
  match win.root_view_controller() {
    Some(vc) => {
      vc.set_additional_safe_area_insets(
        @UIKit.UIEdgeInsets::new(47.0, 12.0, 34.0, 16.0),
      )
      win.as_uiview().layout_if_needed()
      assert_true(hub.state().safe_area.top >= 47.0)
      assert_true(hub.state().safe_area.left >= 12.0)
      assert_true(hub.state().safe_area.bottom >= 34.0)
      assert_true(hub.state().safe_area.right >= 16.0)
      let safe_inner_fr = surface.frame_by_testid("uk-safe-inner").unwrap()
      assert_true(safe_inner_fr.x >= 12.0)
      assert_true(safe_inner_fr.y >= 47.0)
    }
    None => abort("expected root_view_controller on UIWindow")
  }

  surface.set_appearance(None)
  root.dispose()
  surface.close()
}

///|
priv struct UkR2Model {
  uniform_border : Bool
  show_refresh : Bool
  refresh_key : String
}

///|
priv enum UkR2Msg {
  SetUniformBorder(Bool)
  SetShowRefresh(Bool)
  SetRefreshKey(String)
  NoOp
}

///|
test "UI-R2-3..6: UIKit @2x logical pt image size, single-side border-b, maskedCorners, Disabled+Opacity commutativity, and RefreshControl detach" {
  if !@UiUIKit.is_uikit_available() {
    return
  }
  // Generate a real 60x40 pixel PNG saved with @2x suffix -> logical size must be 30x20 pt!
  let img_2x_path = "/tmp/uikit_r2_icon@2x.png"
  let fmt = @UIKit.UIGraphicsImageRendererFormat::default_format()
  fmt.set_scale(1.0)
  fmt.set_opaque(true)
  let renderer = @UIKit.UIGraphicsImageRenderer::new_with_bounds_format(
    @CoreFoundation.CGRect::new(0.0, 0.0, 60.0, 40.0),
    fmt,
  )
  let png_data = renderer.png_data_with_actions(fn(ctx) {
    @UIKit.UIColor::system_blue_color().set_fill()
    ctx
    .as_uigraphicsrenderercontext()
    .fill_rect(@CoreFoundation.CGRect::new(0.0, 0.0, 60.0, 40.0))
  })
  assert_true(png_data.write_to_file(img_2x_path, atomically=true))

  let win = @UiUIKit.make_uikit_window(width=420.0, height=760.0)
  win.make_key_and_visible()
  let comp : @Ui.UiComp[Unit, UkR2Model, UkR2Msg, @Ui.NoEnv] = @Ui.UiComp::make(
    "UIKitR2",
    init=fn(ctx) {
      ctx.set({
        uniform_border: false,
        show_refresh: true,
        refresh_key: "rc-1",
      })
    },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        SetUniformBorder(u) => ctx.set({ ..m, uniform_border: u, })
        SetShowRefresh(s) => ctx.set({ ..m, show_refresh: s, })
        SetRefreshKey(k) => ctx.set({ ..m, refresh_key: k, })
        NoOp => ctx.set(m)
      }
    },
    view=fn(_ctx, m) {
      let border_cls = if m.uniform_border {
        "w-40 h-12 bg-white border-2 border-blue-500 rounded-t-xl"
      } else {
        "w-40 h-12 bg-white border-b-2 border-blue-500 rounded-t-xl"
      }
      let scroll_kids : Array[@Ui.ViewNode[UkR2Msg, @Ui.NoEnv]] = []
      if m.show_refresh {
        scroll_kids.push(
          @UiNative.refresh_control(
            refreshing=true,
            on_refresh=NoOp,
            key=m.refresh_key,
            testid="uk-r2-rc",
          ),
        )
      }
      scroll_kids.push(@UiNative.label("Scroll item"))
      @UiNative.vstack(class="p-4 gap-2 items-start", [
        @UiNative.image(FilePath(img_2x_path), testid="uk-r2-img-2x"),
        @UiNative.image(Symbol("star.fill"), testid="uk-r2-img-sym"),
        @UiNative.box(class=border_cls, testid="uk-r2-box", []),
        @UiNative.scroll(
          width=240.0,
          height=140.0,
          testid="uk-r2-scroll",
          scroll_kids[:],
        ),
      ])
    },
  )
  let (surface, root) = @UiUIKit.mount_window(win, comp, ())

  // 1. [UI-R2-3] @2x 60x40px image measures at 30x20 logical points (not 60x40 physical pixels)
  let fr_2x = surface.frame_by_testid("uk-r2-img-2x").unwrap()
  assert_true((fr_2x.w - 30.0).abs() < 1.0)
  assert_true((fr_2x.h - 20.0).abs() < 1.0)
  // SF Symbol also measures at logical point size (<= 48pt for point_size=24, not 2x/3x pixel size)
  let fr_sym = surface.frame_by_testid("uk-r2-img-sym").unwrap()
  assert_true(fr_sym.w > 0.0 && fr_sym.w < 48.0)
  assert_true(fr_sym.h > 0.0 && fr_sym.h < 48.0)

  // 2. [UI-R2-4] Single-side border-b uses 1 bottom CALayer sublayer + rounded-t-xl maskedCorners
  let box_id = surface.node_by_testid("uk-r2-box").unwrap()
  let box_view = surface.view_of(box_id).unwrap()
  let box_layer = box_view.layer()
  assert_eq(box_layer.border_width(), 0.0)
  let border_subs = box_layer.sublayer_list()
  assert_eq(border_subs.length(), 1)
  let bfr = border_subs[0].frame()
  assert_true((bfr.origin.y - 46.0).abs() < 1.0)
  assert_true((bfr.size.width - 160.0).abs() < 1.0)
  assert_true((bfr.size.height - 2.0).abs() < 1.0)
  assert_eq(box_layer.corner_radius(), 12.0)
  assert_eq(
    box_layer.masked_corners(),
    @QuartzCore.CACornerMask::layer_min_x_min_y_corner() |
    @QuartzCore.CACornerMask::layer_max_x_min_y_corner(),
  )

  // Switching to uniform border-2 clears edge sublayers and sets CALayer.borderWidth=2.0
  root.send(SetUniformBorder(true))
  root.flush()
  assert_eq(box_layer.border_width(), 2.0)
  assert_eq(box_layer.sublayer_list().length(), 0)

  // 3. [UI-R2-5] Disabled + Opacity commutativity on UIKit Button and RowButton
  let ops = surface.host_ops()
  let btn_a = (ops.create_node)(Button)
  (ops.set_prop)(btn_a, Disabled(true))
  (ops.set_prop)(btn_a, Opacity(0.5))
  let btn_b = (ops.create_node)(Button)
  (ops.set_prop)(btn_b, Opacity(0.5))
  (ops.set_prop)(btn_b, Disabled(true))
  let alpha_a = surface.view_of(btn_a).unwrap().alpha()
  let alpha_b = surface.view_of(btn_b).unwrap().alpha()
  assert_true((alpha_a - 0.225).abs() < 1.0e-3)
  assert_true((alpha_b - 0.225).abs() < 1.0e-3)
  assert_true((alpha_a - alpha_b).abs() < 1.0e-6)
  (ops.set_prop)(btn_a, Disabled(false))
  (ops.set_prop)(btn_b, Disabled(false))
  assert_true((surface.view_of(btn_a).unwrap().alpha() - 0.5).abs() < 1.0e-3)
  assert_true((surface.view_of(btn_b).unwrap().alpha() - 0.5).abs() < 1.0e-3)
  (ops.destroy_node)(btn_a)
  (ops.destroy_node)(btn_b)

  // 4. [UI-R2-6] RefreshControl keyed swap & unmount unbinds UIScrollView.refreshControl
  let scroll_id = surface.node_by_testid("uk-r2-scroll").unwrap()
  let scroll_view = surface.view_of(scroll_id).unwrap()
  let sv = @UIKit.UIScrollView::cast(scroll_view).unwrap()
  assert_true(sv.refresh_control() is Some(_))

  // Keyed replacement must keep the newly mounted RefreshControl bound
  root.send(SetRefreshKey("rc-2"))
  root.flush()
  assert_true(sv.refresh_control() is Some(_))

  // Unmounting RefreshControl must unbind UIScrollView.refreshControl to None
  root.send(SetShowRefresh(false))
  root.flush()
  assert_true(sv.refresh_control() is None)

  root.dispose()
  surface.close()
}

///|
priv struct UkParityModel {
  tall : Bool
  pressed_in : Int32
  pressed_out : Int32
  last_scroll_y : Double
}

///|
priv enum UkParityMsg {
  SetTall(Bool)
  GotPressIn
  GotPressOut
  GotScroll(Double)
  RowPressed
}

///|
test "UIKit parity: UIScrollView clipsToBounds, initial scroll_offset_y + shrink clamp, Perceus-safe separator border, and RowButton touchCancel" {
  if !@UiUIKit.is_uikit_available() {
    return
  }
  let win = @UiUIKit.make_uikit_window(width=390.0, height=700.0)
  win.make_key_and_visible()
  let comp : @Ui.UiComp[Unit, UkParityModel, UkParityMsg, @Ui.NoEnv] = @Ui.UiComp::make(
    "UIKitParity",
    init=fn(ctx) {
      ctx.set({
        tall: true,
        pressed_in: 0,
        pressed_out: 0,
        last_scroll_y: -1.0,
      })
    },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        SetTall(t) => ctx.set({ ..m, tall: t, })
        GotPressIn => ctx.set({ ..m, pressed_in: m.pressed_in + 1, })
        GotPressOut => ctx.set({ ..m, pressed_out: m.pressed_out + 1, })
        GotScroll(y) => ctx.set({ ..m, last_scroll_y: y, })
        RowPressed => ctx.set(m)
      }
    },
    view=fn(_ctx, m) {
      let content_h = if m.tall { 420.0 } else { 80.0 }
      @UiNative.vstack(spacing=8.0, padding=@UiNative.Insets::all(12.0), [
        @UiNative.with_scroll_offset(
          @UiNative.scroll(
            width=260.0,
            height=100.0,
            border=true,
            testid="parity-scroll-controlled",
            [@UiNative.vstack(width=240.0, height=420.0, [])],
          ),
          y=120.0,
        ),
        @UiNative.scroll(
          width=260.0,
          height=100.0,
          class="bg-slate-100 p-2",
          on_scroll=fn(_x, y) { GotScroll(y) },
          testid="parity-scroll-styled",
          [@UiNative.vstack(width=240.0, height=content_h, [])],
        ),
        @UiNative.with_class(
          @UiNative.pressable(
            on_press=RowPressed,
            on_press_in=GotPressIn,
            on_press_out=GotPressOut,
            testid="parity-row-styled",
            [@UiNative.label("Row")],
          ),
          "bg-white border-b-2 border-blue-500 p-2",
        ),
      ])
    },
  )
  let (surface, root) = @UiUIKit.mount_window(win, comp, ())

  // 1. Controlled scroll with border=true (no corner_radius) keeps clipsToBounds=true,
  //    contentInsetAdjustmentBehavior=never, Perceus-safe separator border, and initial offset 120.0
  let sv1_id = surface.node_by_testid("parity-scroll-controlled").unwrap()
  let sv1_view = surface.view_of(sv1_id).unwrap()
  let sv1 = @UIKit.UIScrollView::cast(sv1_view).unwrap()
  assert_true(sv1_view.clips_to_bounds())
  assert_eq(
    sv1.content_inset_adjustment_behavior(),
    @UIKit.UIScrollViewContentInsetAdjustmentBehavior::never(),
  )
  assert_eq(sv1_view.layer().border_width(), 1.0)
  assert_true((sv1.content_offset().y - 120.0).abs() < 1.0)

  // Light <-> Dark refresh exercises Perceus-safe separator border without UAF
  surface.set_appearance(Some(true))
  assert_true(sv1_view.clips_to_bounds())
  assert_eq(sv1_view.layer().border_width(), 1.0)
  surface.set_appearance(Some(false))
  assert_true(sv1_view.clips_to_bounds())

  // 2. Tailwind-styled scroll without rounded-* or overflow-hidden MUST stay clipsToBounds=true,
  //    and shrinking content clamps scroll offset & emits Scroll(0.0)
  let sv2_id = surface.node_by_testid("parity-scroll-styled").unwrap()
  let sv2_view = surface.view_of(sv2_id).unwrap()
  let sv2 = @UIKit.UIScrollView::cast(sv2_view).unwrap()
  assert_true(sv2_view.clips_to_bounds())
  assert_true(surface.scroll_testid("parity-scroll-styled", 0.0, 150.0))
  assert_true((root.model().last_scroll_y - 150.0).abs() < 1.0)
  root.send(SetTall(false))
  root.flush()
  assert_true(sv2.content_offset().y.abs() < 1.0)
  assert_true(root.model().last_scroll_y.abs() < 1.0)

  // 3. Styled RowButton touchDown -> touchCancel resets press state & preserves border-b-2 sublayer
  let row_id = surface.node_by_testid("parity-row-styled").unwrap()
  let row_view = surface.view_of(row_id).unwrap()
  let expected_sublayers = row_view.subview_list().length() + 1
  assert_eq(row_view.layer().sublayer_list().length(), expected_sublayers)
  // ui-host >= 0.1.53 raises the hit UIButton above non-interactive children,
  // so find it by class instead of assuming it is subview 0.
  let mut hit_btn_opt : @UIKit.UIButton? = None
  for sub in row_view.subview_list() {
    if hit_btn_opt is None {
      hit_btn_opt = @UIKit.UIButton::cast(sub)
    }
  }
  let hit_btn = hit_btn_opt.unwrap()
  hit_btn
  .as_uicontrol()
  .send_actions_for_control_events(@UIKit.UIControlEvents::touch_down())
  assert_eq(root.model().pressed_in, 1)
  assert_eq(row_view.layer().sublayer_list().length(), expected_sublayers)
  hit_btn
  .as_uicontrol()
  .send_actions_for_control_events(@UIKit.UIControlEvents::touch_cancel())
  assert_eq(root.model().pressed_out, 1)
  assert_eq(row_view.layer().sublayer_list().length(), expected_sublayers)

  root.dispose()
  surface.close()
}

///|
test "UIKit mount_window attaches Core Animation motion before host_ops (motion=true default)" {
  if !@UiUIKit.is_uikit_available() {
    return
  }
  let comp : @Ui.UiComp[Unit, Int32, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "UIKitMotionDefault",
    init=fn(ctx) { ctx.set(0) },
    update=fn(ctx, _msg) { ctx.set(ctx.model() + 1) },
    view=fn(_ctx, _m) { @UiNative.label("motion", testid="uk-motion-label") },
  )
  let win = @UiUIKit.make_uikit_window(width=320.0, height=240.0)
  win.make_key_and_visible()
  let (surface, root) = @UiUIKit.mount_window(win, comp, ())
  assert_true(surface.host_ops().motion is Some(_))
  root.dispose()
  surface.close()
  let win2 = @UiUIKit.make_uikit_window(width=320.0, height=240.0)
  let (surface2, root2) = @UiUIKit.mount_window(win2, comp, (), motion=false)
  assert_true(surface2.host_ops().motion is None)
  root2.dispose()
  surface2.close()
}

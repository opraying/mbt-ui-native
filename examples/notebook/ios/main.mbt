///|
/// Pure-native iOS / iPadOS / visionOS UIKit executable entry point for the
/// Kestrel Travel Notebook ("From Naples to the Alps").
/// Mounts `@app.notebook_app()` directly onto a `UIWindow` via `UiUIKit` +
/// `UiNativeReconciler` — ZERO JavaScript engine!

///|
fn assert_cond(cond : Bool, msg : String) -> Unit {
  if !cond {
    abort("IOS SMOKE TEST FAILED: " + msg)
  }
}

///|
fn pump_runloop(seconds : Double) -> Unit {
  let until = @Foundation.NSDate::date_with_time_interval_since_now(seconds)
  @Foundation.NSRunLoop::main_run_loop().run_until_date(until)
}

///|
fn run_smoke_test(
  surface : @UiUIKit.UIKitSurface,
  root : @UiNativeReconciler.MountedNativeRoot[
    Int32,
    @app.NotebookModel,
    @app.NotebookMsg,
  ],
  hub : @UiNative.DeviceHub,
  screenshot_path : String?,
  screenshot_dark_path : String?,
) -> Unit {
  pump_runloop(0.05)

  // 1. Verify initial 3-pane Kestrel Travel Notebook mount
  let m0 = root.model()
  assert_cond(
    m0.documents.length() == 9 &&
    m0.tasks.length() == 10 &&
    m0.done_task_count() == 3 &&
    m0.document_id == "alpine-trip",
    "initial model mismatch: " + m0.summary_json(),
  )
  assert_cond(
    surface.node_by_testid("sidebar-pane") is Some(_) &&
    surface.node_by_testid("queue-pane") is Some(_) &&
    surface.node_by_testid("reader-pane") is Some(_),
    "missing one of the 3 panes",
  )
  assert_cond(
    surface.text_by_testid("reader-title") == Some("From Naples to the Alps"),
    "unexpected initial reader title",
  )
  assert_cond(
    surface.window_title() ==
    "Kestrel Travel Notebook — From Naples to the Alps",
    "unexpected initial window title: " + surface.window_title(),
  )

  // 2. Tap a note row (Postcards from Naples) and verify Reader + title update
  assert_cond(
    surface.tap_testid("doc-row-naples"),
    "failed to tap doc-row-naples",
  )
  assert_cond(
    root.model().document_id == "naples" &&
    surface.text_by_testid("reader-title") == Some("Postcards from Naples"),
    "tapping doc-row-naples did not select Naples note",
  )

  // 3. Edit live search field and verify filtering, then clear search
  assert_cond(
    surface.edit_testid("search-notes", "Courmayeur"),
    "failed to edit search-notes",
  )
  assert_cond(
    root.model().query == "Courmayeur" &&
    surface.node_by_testid("doc-row-alpine-trip") is Some(_) &&
    surface.node_by_testid("doc-row-naples") is None,
    "search filter did not narrow notes to Courmayeur",
  )
  assert_cond(
    surface.edit_testid("search-notes", ""),
    "failed to clear search-notes",
  )

  // 4. Switch All | Today | Upcoming segmented control
  assert_cond(
    surface.select_testid("task-filter", "Today"),
    "failed to select Today filter",
  )
  assert_cond(
    root.model().filter == "Today" &&
    surface.node_by_testid("doc-row-naples") is Some(_) &&
    surface.node_by_testid("doc-row-alpine-trip") is None,
    "Today filter mismatch",
  )
  assert_cond(
    surface.select_testid("task-filter", "Upcoming"),
    "failed to select Upcoming filter",
  )
  assert_cond(
    root.model().filter == "Upcoming" &&
    surface.node_by_testid("doc-row-alpine-trip") is Some(_) &&
    surface.node_by_testid("doc-row-naples") is None,
    "Upcoming filter mismatch",
  )
  assert_cond(
    surface.select_testid("task-filter", "All"),
    "failed to reset filter to All",
  )

  // 5. Open Quick Note popover & submit a new note
  assert_cond(
    surface.tap_testid("new-note-popover"),
    "failed to open new-note-popover",
  )
  assert_cond(root.model().composing_note, "new-note-popover did not open")
  assert_cond(
    surface.edit_testid("note-title-input", "Morning in Bellagio"),
    "failed to edit note-title-input",
  )
  assert_cond(
    surface.edit_testid("note-body-input", "Early ferry across Lake Como."),
    "failed to edit note-body-input",
  )
  assert_cond(
    surface.tap_testid("save-note-btn"),
    "failed to tap save-note-btn",
  )
  assert_cond(
    !root.model().composing_note &&
    root.model().documents.length() == 10 &&
    surface.text_by_testid("reader-title") == Some("Morning in Bellagio"),
    "creating Quick Note failed: " + root.model().summary_json(),
  )

  // 6. Switch to Naples, complete last task -> Archive banner appears -> Archive!
  assert_cond(surface.tap_testid("sec-Naples"), "failed to tap sec-Naples")
  assert_cond(
    surface.toggle_testid("task-check-notebook", true),
    "failed to toggle task-check-notebook",
  )
  assert_cond(
    surface.node_by_testid("archive-doc-btn") is Some(_),
    "archive-doc-btn did not appear when Naples tasks completed",
  )
  assert_cond(
    surface.tap_testid("archive-doc-btn"),
    "failed to tap archive-doc-btn",
  )
  assert_cond(
    root.model().archived_doc_count() == 2 &&
    root.model().done_task_count() == 4,
    "archiving Naples failed: " + root.model().summary_json(),
  )

  // 7. Return to Tasks, toggle Courmayeur task, adjust Reader Aa size, and Copy Note
  assert_cond(surface.tap_testid("sec-Tasks"), "failed to tap sec-Tasks")
  assert_cond(
    surface.toggle_testid("task-check-hut", true),
    "failed to toggle task-check-hut",
  )
  assert_cond(
    surface.select_testid("text-size-menu", "15"),
    "failed to select text-size-menu",
  )
  assert_cond(
    surface.tap_testid("copy-note-btn"),
    "failed to tap copy-note-btn",
  )
  assert_cond(
    surface.text_by_testid("reader-toast") == Some("Copied note to clipboard"),
    "copy-note-btn did not show clipboard toast",
  )

  // 8. Pure-MoonBit JSON state snapshot export & in-place reload!
  let state_snap = root.export_state_json()
  assert_cond(
    surface.tap_testid("sec-Archive"),
    "failed to switch to Archive before reload",
  )
  assert_cond(
    root.model().section == "Archive",
    "expected Archive section before reload",
  )
  root.reload_state_json(state_snap)
  let m_reloaded = root.model()
  assert_cond(
    m_reloaded.section == "Tasks" &&
    m_reloaded.document_id == "alpine-trip" &&
    m_reloaded.documents.length() == 10 &&
    m_reloaded.done_task_count() == 5 &&
    m_reloaded.archived_doc_count() == 2,
    "reload_state_json did not preserve live state: " +
    m_reloaded.summary_json(),
  )
  assert_cond(
    surface.text_by_testid("reader-title") == Some("From Naples to the Alps"),
    "reloaded reader title mismatch",
  )

  // 9. Verify real UIKit LayoutTree geometry & live window resize
  match surface.frame_by_testid("reader-column") {
    Some(rc) =>
      assert_cond(
        rc.w > 0.0 && rc.w <= 680.0,
        "reader-column width out of range: " + rc.w.to_string(),
      )
    None => assert_cond(false, "missing frame for reader-column")
  }
  match
    (
      surface.frame_by_testid("stat-notes"),
      surface.frame_by_testid("stat-open"),
      surface.frame_by_testid("stat-completed"),
    ) {
    (Some(c0), Some(c1), Some(c2)) =>
      assert_cond(
        c0.w > 90.0 && (c0.w - c1.w).abs() <= 1.0 && (c1.w - c2.w).abs() <= 1.0,
        "trip-stats-grid 1fr cells are not equal width",
      )
    _ => assert_cond(false, "missing stat card frames in trip-stats-grid")
  }
  let win = surface.window()
  let root_before = surface.frame_by_testid("notebook-root").unwrap()
  win
  .as_uiview()
  .set_frame(@CoreFoundation.CGRect::new(0.0, 0.0, 1280.0, 840.0))
  root.relayout()
  let root_after = surface.frame_by_testid("notebook-root").unwrap()
  assert_cond(
    root_after.w > root_before.w && root_after.h > root_before.h,
    "live window resize did not grow notebook-root",
  )

  // 10. Optional full-window Retina PNG capture (Light + Dark UIUserInterfaceStyle)
  match screenshot_path {
    Some(png_path) => {
      surface.set_appearance(Some(false))
      assert_cond(
        hub.state().color_scheme == @UiNative.ColorScheme::Light,
        "DeviceHub did not sync Light scheme",
      )
      root.relayout()
      pump_runloop(0.05)
      assert_cond(
        surface.capture_window_png(png_path),
        "capture_window_png (light) failed for " + png_path,
      )
    }
    None => ()
  }
  match screenshot_dark_path {
    Some(dark_path) => {
      surface.set_appearance(Some(true))
      assert_cond(
        hub.state().color_scheme == @UiNative.ColorScheme::Dark,
        "DeviceHub did not sync Dark scheme",
      )
      root.relayout()
      pump_runloop(0.05)
      assert_cond(
        surface.capture_window_png(dark_path),
        "capture_window_png (dark) failed for " + dark_path,
      )
    }
    None => ()
  }
  surface.set_appearance(None)

  println("summary=" + m_reloaded.summary_json())
  println("ui-native ios smoke test: PASS")
}

///|
fn run_interactive_app() -> Unit {
  let win_slot : @ref.Ref[@UIKit.UIWindow?] = @ref.Ref(None)
  let surface_slot : @ref.Ref[@UiUIKit.UIKitSurface?] = @ref.Ref(None)
  let root_slot : @ref.Ref[
    @UiNativeReconciler.MountedNativeRoot[
      Int32,
      @app.NotebookModel,
      @app.NotebookMsg,
    ]?,
  ] = @ref.Ref(None)

  let scene_del_cls = @Objc2Runtime.ClassDecl::new("NotebookIOSSceneDelegate")
    .conform("UISceneDelegate")
    .conform("UIWindowSceneDelegate")
    |> @UIKit.UISceneDelegate::on_will_connect_to_session(fn(
      _me,
      scene,
      _session,
      _options,
    ) {
      guard @UIKit.UIWindowScene::cast(scene) is Some(ws) else { return }
      let bounds = ws.screen().bounds()
      let w = if bounds.size.width > 0.0 { bounds.size.width } else { 1024.0 }
      let h = if bounds.size.height > 0.0 { bounds.size.height } else { 768.0 }
      let win = @UiUIKit.make_uikit_window(width=w, height=h)
      win.set_window_scene(Some(ws))
      win.as_uiview().set_frame(bounds)
      let hub = @UiNative.DeviceHub::new()
      let (surface, root) = @UiUIKit.mount_window(
        win,
        @app.notebook_app(),
        (),
        device_hub=hub,
      )
      win_slot.val = Some(win)
      surface_slot.val = Some(surface)
      root_slot.val = Some(root)
      win.make_key_and_visible()
      root.relayout()
    })
    |> @UIKit.UIWindowSceneDelegate::on_window(fn(_me) { win_slot.val })
    |> @UIKit.UIWindowSceneDelegate::on_set_window(fn(_me, w) {
      win_slot.val = w
    })
    |> @UIKit.UIWindowSceneDelegate::on_did_update_coordinate_space(fn(
      _me,
      ws,
      _prev_coord,
      _prev_orient,
      _prev_traits,
    ) {
      match win_slot.val {
        Some(win) => {
          let b = ws.screen().bounds()
          if b.size.width > 0.0 && b.size.height > 0.0 {
            win.as_uiview().set_frame(b)
          }
        }
        None => ()
      }
      match root_slot.val {
        Some(root) => root.relayout()
        None => ()
      }
    })
    |> @UIKit.UISceneDelegate::on_scene_did_become_active(fn(_me, _scene) {
      match root_slot.val {
        Some(root) => root.relayout()
        None => ()
      }
    })
    |> @Objc2Runtime.ClassDecl::register_default()
  ignore(scene_del_cls)

  let app_del_cls = @Objc2Runtime.ClassDecl::new("NotebookIOSAppDelegate").conform(
      "UIApplicationDelegate",
    )
    |> @UIKit.UIApplicationDelegate::on_did_finish_launching_with_options(fn(
      _me,
      _app,
      _opts,
    ) {
      true
    })
    |> @Objc2Runtime.ClassDecl::register_default()
  ignore(app_del_cls)

  ignore(@UIKit.run_app(delegate_class=Some("NotebookIOSAppDelegate"))) catch {
    _ => ()
  }
  ignore(surface_slot)
}

///|
fn main {
  let args = @env.args()
  let mut smoke_test = false
  let mut screenshot_path : String? = None
  let mut screenshot_dark_path : String? = None
  let mut i = 1
  while i < args.length() {
    match args[i] {
      "--smoke-test" => smoke_test = true
      "--screenshot" =>
        if i + 1 < args.length() {
          i += 1
          screenshot_path = Some(args[i])
        } else {
          abort("--screenshot requires a PNG output path")
        }
      "--screenshot-dark" =>
        if i + 1 < args.length() {
          i += 1
          screenshot_dark_path = Some(args[i])
        } else {
          abort("--screenshot-dark requires a PNG output path")
        }
      _ => ()
    }
    i += 1
  }

  if !@UiUIKit.is_uikit_available() {
    println(
      "ui-native ios smoke test: SKIP (UIKit runtime unavailable on host)",
    )
    return
  }

  if smoke_test {
    let win = @UiUIKit.make_uikit_window(width=1160.0, height=780.0)
    let hub = @UiNative.DeviceHub::new()
    let (surface, root) = @UiUIKit.mount_window(
      win,
      @app.notebook_app(),
      (),
      device_hub=hub,
    )
    win.make_key_and_visible()
    run_smoke_test(surface, root, hub, screenshot_path, screenshot_dark_path)
    root.dispose()
    surface.close()
  } else {
    run_interactive_app()
  }
}

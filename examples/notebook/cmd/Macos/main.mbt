///|
/// Pure-native macOS executable entry point for the Kestrel Travel Notebook.
/// Mounts `@app.notebook_app()` directly onto a vibrant chromeless `NSWindow`
/// via `UiAppKit` + `UiNativeReconciler` — ZERO JavaScript engine!

///|
fn assert_cond(cond : Bool, msg : String) -> Unit {
  if !cond {
    abort("SMOKE TEST FAILED: " + msg)
  }
}

///|
fn schedule_smoke_test(
  app : @AppKit.NSApplication,
  surface : @UiAppKit.AppKitSurface,
  root : @UiNativeReconciler.MountedNativeRoot[
    Int32,
    @app.NotebookModel,
    @app.NotebookMsg,
  ],
  screenshot_path : String?,
  screenshot_dark_path : String?,
  keep_timers : Array[@Foundation.NSTimer],
) -> Unit {
  let timer = @Foundation.NSTimer::scheduled_timer_with_time_interval_repeats(
    0.1,
    false,
    block=fn(_t) {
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
        surface.text_by_testid("reader-title") ==
        Some("From Naples to the Alps"),
        "unexpected initial reader title",
      )
      assert_cond(
        surface.window().title() ==
        "Kestrel Travel Notebook — From Naples to the Alps",
        "unexpected initial window title: " + surface.window().title(),
      )

      // 2. Click a note row (Postcards from Naples) and verify Reader + window title update
      assert_cond(
        surface.click_testid("doc-row-naples"),
        "failed to click doc-row-naples",
      )
      assert_cond(
        root.model().document_id == "naples" &&
        surface.text_by_testid("reader-title") == Some("Postcards from Naples"),
        "clicking doc-row-naples did not select Naples note",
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
        surface.click_testid("task-filter-Today"),
        "failed to select Today filter",
      )
      assert_cond(
        root.model().filter == "Today" &&
        surface.node_by_testid("doc-row-naples") is Some(_) &&
        surface.node_by_testid("doc-row-alpine-trip") is None,
        "Today filter mismatch",
      )
      assert_cond(
        surface.click_testid("task-filter-Upcoming"),
        "failed to select Upcoming filter",
      )
      assert_cond(
        root.model().filter == "Upcoming" &&
        surface.node_by_testid("doc-row-alpine-trip") is Some(_) &&
        surface.node_by_testid("doc-row-naples") is None,
        "Upcoming filter mismatch",
      )
      assert_cond(
        surface.click_testid("task-filter-All"),
        "failed to reset filter to All",
      )

      // 5. Open Quick Note popover & submit a new note
      assert_cond(
        surface.click_testid("new-note-popover"),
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
        surface.click_testid("save-note-btn"),
        "failed to click save-note-btn",
      )
      assert_cond(
        !root.model().composing_note &&
        root.model().documents.length() == 10 &&
        surface.text_by_testid("reader-title") == Some("Morning in Bellagio"),
        "creating Quick Note failed: " + root.model().summary_json(),
      )

      // 6. Switch to Naples, complete last task -> Archive banner appears -> Archive!
      assert_cond(
        surface.click_testid("sec-Naples"),
        "failed to click sec-Naples",
      )
      assert_cond(
        surface.click_testid("task-check-notebook"),
        "failed to toggle task-check-notebook",
      )
      assert_cond(
        surface.node_by_testid("archive-doc-btn") is Some(_),
        "archive-doc-btn did not appear when Naples tasks completed",
      )
      assert_cond(
        surface.click_testid("archive-doc-btn"),
        "failed to click archive-doc-btn",
      )
      assert_cond(
        root.model().archived_doc_count() == 2 &&
        root.model().done_task_count() == 4,
        "archiving Naples failed: " + root.model().summary_json(),
      )

      // 7. Return to Tasks, toggle Courmayeur task, adjust Reader Aa size, and Copy Note
      assert_cond(
        surface.click_testid("sec-Tasks"),
        "failed to click sec-Tasks",
      )
      assert_cond(
        surface.click_testid("task-check-hut"),
        "failed to toggle task-check-hut",
      )
      assert_cond(
        surface.select_testid("text-size-menu", "15"),
        "failed to select text-size-menu",
      )
      assert_cond(
        surface.click_testid("copy-note-btn"),
        "failed to click copy-note-btn",
      )
      assert_cond(
        surface.text_by_testid("reader-toast") ==
        Some("Copied note to clipboard"),
        "copy-note-btn did not show clipboard toast",
      )

      // 8. Pure-MoonBit JSON state snapshot export & in-place reload!
      let state_snap = root.export_state_json()
      assert_cond(
        surface.click_testid("sec-Archive"),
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
        surface.text_by_testid("reader-title") ==
        Some("From Naples to the Alps"),
        "reloaded reader title mismatch",
      )

      // 9. Verify real AppKit LayoutTree geometry & live window resize
      match surface.frame_by_testid("reader-column") {
        Some(rc) =>
          assert_cond(
            rc.w > 0.0 && rc.w <= 680.0,
            "reader-column width out of range: " + rc.w.to_string(),
          )
        None => assert_cond(false, "missing frame for reader-column")
      }
      match surface.frame_by_testid("trip-stats-grid") {
        Some(tg) =>
          assert_cond(
            tg.w > 0.0 && tg.h > 0.0,
            "trip-stats-grid has zero bounds",
          )
        None => assert_cond(false, "missing frame for trip-stats-grid")
      }
      match
        (
          surface.frame_by_testid("stat-notes"),
          surface.frame_by_testid("stat-open"),
          surface.frame_by_testid("stat-completed"),
        ) {
        (Some(c0), Some(c1), Some(c2)) =>
          assert_cond(
            c0.w > 100.0 &&
            (c0.w - c1.w).abs() <= 1.0 &&
            (c1.w - c2.w).abs() <= 1.0,
            "trip-stats-grid 1fr cells are not equal width",
          )
        _ => assert_cond(false, "missing stat card frames in trip-stats-grid")
      }
      let win = surface.window()
      let root_before = surface.frame_by_testid("notebook-root").unwrap()
      win.set_frame(
        @CoreFoundation.CGRect::new(0.0, 0.0, 1440.0, 900.0),
        display=true,
      )
      root.relayout()
      let root_after = surface.frame_by_testid("notebook-root").unwrap()
      assert_cond(
        root_after.w > root_before.w && root_after.h > root_before.h,
        "live window resize did not grow notebook-root",
      )
      match surface.frame_by_testid("reader-column") {
        Some(rc_wide) =>
          assert_cond(
            rc_wide.w > 0.0 && rc_wide.w <= 680.0 && rc_wide.x > 40.0,
            "reader-column not bounded <= 680 & centered after 1440x900 resize",
          )
        None => assert_cond(false, "missing reader-column after resize")
      }

      let finish_smoke = fn() {
        // 10. Optional full-window Retina PNG capture (Light + Dark Aqua)
        match screenshot_path {
          Some(png_path) => {
            @UiAppKit.set_app_appearance(app, Some(false))
            root.relayout()
            assert_cond(
              surface.capture_window_png(png_path),
              "capture_window_png (light) failed for " + png_path,
            )
          }
          None => ()
        }
        match screenshot_dark_path {
          Some(dark_path) => {
            @UiAppKit.set_app_appearance(app, Some(true))
            root.relayout()
            assert_cond(
              surface.capture_window_png(dark_path),
              "capture_window_png (dark) failed for " + dark_path,
            )
          }
          None => ()
        }
        @UiAppKit.set_app_appearance(app, None)

        println("summary=" + m_reloaded.summary_json())
        println("ui-native macos smoke test: PASS")
        root.dispose()
        surface.close()
        app.stop_and_wake()
      }
      if screenshot_path is Some(_) || screenshot_dark_path is Some(_) {
        // Wait for AppKitMotion spring fade-out presence exits from steps 6-8 to detach exiting views
        let capture_timer = @Foundation.NSTimer::scheduled_timer_with_time_interval_repeats(
          1.2,
          false,
          block=fn(_t) { finish_smoke() },
        )
        keep_timers.push(capture_timer)
      } else {
        finish_smoke()
      }
    },
  )
  keep_timers.push(timer)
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

  let app = @AppKit.ns_app()
  ignore(
    app.set_activation_policy(@AppKit.NSApplicationActivationPolicy::regular()),
  )

  let window = @UiAppKit.make_vibrant_window(
    title="Kestrel Travel Notebook",
    width=1280.0,
    height=820.0,
    min_width=930.0,
    min_height=540.0,
    chromeless=true,
  )
  let (surface, root) = @UiAppKit.mount_window(window, @app.notebook_app(), ())
  let menu_subs = @UiAppKit.setup_standard_menus(
    app,
    app_name="Kestrel Travel Notebook",
    on_reload=fn() {
      let state = root.export_state_json()
      root.reload_state_json(state)
    },
  )

  let app_del = @AppKit.app_delegate(
    should_terminate_after_last_window_closed=fn(_) { true },
    on_will_terminate=fn(_) {
      root.dispose()
      surface.close()
    },
  )
  match app_del {
    Some(del) =>
      app.set_delegate(
        Some(@AppKit.NSApplicationDelegate::from_object(del.as_object())),
      )
    None => ()
  }

  window.make_key_and_order_front()
  if !smoke_test {
    app.activate()
  }

  let timers : Array[@Foundation.NSTimer] = []
  if smoke_test {
    schedule_smoke_test(
      app, surface, root, screenshot_path, screenshot_dark_path, timers,
    )
  }

  app.run()
  ignore(app_del)
  ignore(menu_subs)
  ignore(timers)
}

///|
/// Pure-native Windows Desktop (`HWND` / Common Controls) executable entry point
/// for the Kestrel Travel Notebook ("From Naples to the Alps").
///
/// Mounts the exact same `@app.notebook_app()` component onto `@UiWin32.Win32Surface`
/// with zero JavaScript engine. Pass `--smoke-test` (or `WIN32_SMOKE=1`) to run
/// the full interactive smoke test; gracefully exits 0 when `RequiresWindows` on
/// non-Windows hosts.

///|
fn assert_cond(cond : Bool, msg : String) -> Unit {
  if !cond {
    abort("WIN32 SMOKE TEST FAILED: " + msg)
  }
}

///|
fn run_smoke_assertions(
  surface : @UiWin32.Win32Surface,
  root : @UiNativeReconciler.MountedNativeRoot[
    Int32,
    @app.NotebookModel,
    @app.NotebookMsg,
  ],
) -> Unit {
  // 1. Initial 3-pane Kestrel Travel Notebook mount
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

  // 2. Click a note row (Postcards from Naples) and verify Reader updates
  assert_cond(
    surface.click_testid("doc-row-naples"),
    "failed to click doc-row-naples",
  )
  assert_cond(
    root.model().document_id == "naples" &&
    surface.text_by_testid("reader-title") == Some("Postcards from Naples"),
    "clicking doc-row-naples did not select Naples note",
  )

  // 3. Edit live search field and verify filtering, then clear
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
    surface.select_testid("task-filter", "All"),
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

  // 6. Toggle task, select text size, copy note, and verify JSON state reload
  assert_cond(
    surface.click_testid("sec-Tasks"),
    "failed to click sec-Tasks",
  )
  assert_cond(
    surface.toggle_testid("task-check-hut", true),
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
    surface.text_by_testid("reader-toast") == Some("Copied note to clipboard"),
    "copy-note-btn did not show clipboard toast",
  )
  let snap = root.export_state_json()
  assert_cond(
    surface.click_testid("sec-Archive"),
    "failed to switch to Archive before reload",
  )
  root.reload_state_json(snap)
  assert_cond(
    root.model().section == "Tasks" && root.model().documents.length() == 10,
    "reload_state_json did not preserve live state",
  )
  println("notebook-windows: smoke PASS (\{root.model().summary_json()})")
}

///|
fn main {
  let args = @env.args()
  let smoke = args.contains("--smoke-test") ||
    args.contains("--smoke") ||
    @env.get_env_var("WIN32_SMOKE") == Some("1")
  let hub = @UiNative.DeviceHub::new()
  let rect = @Win32Runtime.Rect::new(
    @Winuser.CW_USEDEFAULT,
    @Winuser.CW_USEDEFAULT,
    1280,
    820,
  )
  @Winuser.run_app("Kestrel Travel Notebook", rect~, on_create=win => {
    let (surface, root) = @UiWin32.mount_window(
      win,
      @app.notebook_app(),
      (),
      device_hub=hub,
    )
    let close_sub = win.on_close(fn() {
      root.dispose()
      surface.close()
      false
    })
    ignore(close_sub)
    if smoke {
      run_smoke_assertions(surface, root)
      root.dispose()
      surface.close()
      win.close()
    } else {
      ignore(win.show())
    }
  }) catch {
    e =>
      if e.is_unavailable() {
        println("notebook-windows: host skip (\{e})")
      } else {
        abort("notebook-windows failed: \{e}")
      }
  }
}

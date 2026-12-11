///|
test "Kestrel Travel Notebook mounts 3 panes with 9 notes, 10 tasks, and dynamic window title" {
  let (host, root) = @UiNativeTesting.mount_root(@app.notebook_app(), ())
  assert_eq(root.model().documents.length(), 9)
  assert_eq(root.model().tasks.length(), 10)
  assert_eq(root.model().done_task_count(), 3)
  assert_eq(root.model().archived_doc_count(), 1)
  assert_eq(root.model().document_id, "alpine-trip")
  assert_eq(
    host.window_title(),
    "Kestrel Travel Notebook — From Naples to the Alps",
  )

  // All 3 panes are mounted
  assert_true(host.node_by_testid("sidebar-pane") is Some(_))
  assert_true(host.node_by_testid("queue-pane") is Some(_))
  assert_true(host.node_by_testid("reader-pane") is Some(_))

  let title_id = host.node_by_testid("reader-title").unwrap()
  assert_eq(host.text_of(title_id), "From Naples to the Alps")

  // Sidebar toggle hides and restores sidebar pane cleanly
  let toggle_id = host.node_by_testid("sidebar-toggle").unwrap()
  host.click(toggle_id)
  assert_eq(root.model().show_sidebar, false)
  assert_eq(host.node_by_testid("sidebar-pane"), None)
  let reopen_id = host.node_by_testid("sidebar-toggle").unwrap()
  host.click(reopen_id)
  assert_eq(root.model().show_sidebar, true)
  assert_true(host.node_by_testid("sidebar-pane") is Some(_))

  root.dispose()
}

///|
test "Sidebar navigation, live search, and All|Today|Upcoming segmented filter" {
  let (host, root) = @UiNativeTesting.mount_root(@app.notebook_app(), ())

  // Segmented filter: Today shows only Postcards from Naples (due=Today)
  host.click(host.node_by_testid("task-filter-Today").unwrap())
  assert_eq(root.model().filter, "Today")
  assert_true(host.node_by_testid("doc-row-naples") is Some(_))
  assert_eq(host.node_by_testid("doc-row-alpine-trip"), None)
  assert_true(host.node_by_testid("task-check-notebook") is Some(_))

  // Segmented filter: Upcoming shows only From Naples to the Alps
  host.click(host.node_by_testid("task-filter-Upcoming").unwrap())
  assert_eq(root.model().filter, "Upcoming")
  assert_true(host.node_by_testid("doc-row-alpine-trip") is Some(_))
  assert_eq(host.node_by_testid("doc-row-naples"), None)
  assert_true(host.node_by_testid("task-check-trail-map") is Some(_))
  assert_eq(host.node_by_testid("task-check-levanto"), None)

  // Reset to All and switch to All Notes
  host.click(host.node_by_testid("task-filter-All").unwrap())
  let all_notes_row = host.node_by_testid("sec-All Notes").unwrap()
  host.click(all_notes_row)
  assert_eq(root.model().section, "All Notes")
  assert_true(host.node_by_testid("doc-row-turin") is Some(_))
  assert_true(host.node_by_testid("doc-row-zermatt") is Some(_))
  // Archived ferry ticket is excluded from All Notes
  assert_eq(host.node_by_testid("doc-row-ferry"), None)

  // Live search narrows notes in All Notes
  let search_id = host.node_by_testid("search-notes").unwrap()
  host.edit_text(search_id, "Zermatt")
  assert_eq(root.model().query, "Zermatt")
  assert_true(host.node_by_testid("doc-row-zermatt") is Some(_))
  assert_eq(host.node_by_testid("doc-row-turin"), None)

  // Clicking Archive shows archived note
  let archive_row = host.node_by_testid("sec-Archive").unwrap()
  host.click(archive_row)
  assert_eq(root.model().section, "Archive")
  assert_true(host.node_by_testid("doc-row-ferry") is Some(_))
  assert_eq(
    host.window_title(),
    "Kestrel Travel Notebook — The ferry ticket I kept",
  )

  // Clicking Pinned shows alpine-trip
  let pinned_row = host.node_by_testid("sec-Pinned").unwrap()
  host.click(pinned_row)
  assert_eq(root.model().section, "Pinned")
  assert_true(host.node_by_testid("doc-row-alpine-trip") is Some(_))
  assert_eq(host.node_by_testid("doc-row-naples"), None)

  root.dispose()
}

///|
test "Creating a note via popover, adding a task, toggling tasks, archiving, clipboard copy, and state reload" {
  let (host, root) = @UiNativeTesting.mount_root(
    @app.notebook_app(),
    (),
    echo_controlled=true,
  )

  // 1. Create a new note via New Note popover
  let note_pop = host.node_by_testid("new-note-popover").unwrap()
  host.click(note_pop)
  assert_eq(root.model().composing_note, true)
  let title_input = host.node_by_testid("note-title-input").unwrap()
  let body_input = host.node_by_testid("note-body-input").unwrap()
  host.edit_text(title_input, "Espresso in Como")
  host.edit_text(body_input, "Morning ferry across the lake.")
  let save_btn = host.node_by_testid("save-note-btn").unwrap()
  host.click(save_btn)
  assert_eq(root.model().composing_note, false)
  assert_eq(root.model().documents.length(), 10)
  assert_eq(root.model().section, "Inbox")
  assert_eq(
    host.text_of(host.node_by_testid("reader-title").unwrap()),
    "Espresso in Como",
  )
  assert_eq(host.window_title(), "Kestrel Travel Notebook — Espresso in Como")

  // 2. Add a task via New Task popover
  let task_pop = host.node_by_testid("new-task-popover").unwrap()
  host.click(task_pop)
  assert_eq(root.model().adding_task, true)
  let task_input = host.node_by_testid("new-task-input").unwrap()
  host.edit_text(task_input, "Buy lake ferry pass")
  let confirm_task = host.node_by_testid("confirm-task-btn").unwrap()
  host.click(confirm_task)
  assert_eq(root.model().adding_task, false)
  assert_eq(root.model().tasks.length(), 11)

  // 3. Switch to Naples, complete remaining task -> Archive banner appears -> Archive!
  let naples_sec = host.node_by_testid("sec-Naples").unwrap()
  host.click(naples_sec)
  assert_eq(root.model().document_id, "naples")
  assert_eq(host.node_by_testid("archive-doc-btn"), None)
  let nb_chk = host.node_by_testid("task-check-notebook").unwrap()
  host.toggle_bool(nb_chk, true)
  assert_eq(root.model().done_task_count(), 4)
  let archive_btn = host.node_by_testid("archive-doc-btn").unwrap()
  host.click(archive_btn)
  assert_eq(root.model().archived_doc_count(), 2)

  // 4. Switch back to Tasks, change Reader text size via Aa menu, and Copy Note
  host.click(host.node_by_testid("sec-Tasks").unwrap())
  assert_eq(root.model().document_id, "alpine-trip")
  let size_menu = host.node_by_testid("text-size-menu").unwrap()
  host.select_item(size_menu, "17")
  assert_eq(root.model().text_size, 17.0)
  let copy_btn = host.node_by_testid("copy-note-btn").unwrap()
  host.click(copy_btn)
  assert_true(host.clipboard_text().contains("From Naples to the Alps"))
  assert_true(host.clipboard_text().contains("Cinque Terre"))
  assert_eq(
    host.text_of(host.node_by_testid("reader-toast").unwrap()),
    "Copied note to clipboard",
  )

  // 5. Pure-MoonBit JSON state snapshot & in-place reload preserves all live edits!
  let exported = root.export_state_json()
  host.click(host.node_by_testid("sec-Archive").unwrap())
  assert_eq(root.model().section, "Archive")
  root.reload_state_json(exported)
  assert_eq(root.model().section, "Tasks")
  assert_eq(root.model().document_id, "alpine-trip")
  assert_eq(root.model().documents.length(), 10)
  assert_eq(root.model().tasks.length(), 11)
  assert_eq(root.model().done_task_count(), 4)
  assert_eq(root.model().archived_doc_count(), 2)
  assert_eq(root.model().text_size, 17.0)
  assert_eq(
    host.text_of(host.node_by_testid("reader-title").unwrap()),
    "From Naples to the Alps",
  )

  root.dispose()
}

///|
test "Tag filtering, Hide Completed menu, Pin/Close reader actions, and Enter submission" {
  let (host, root) = @UiNativeTesting.mount_root(
    @app.notebook_app(),
    (),
    echo_controlled=true,
  )

  // Tag filter: #rail shows rail-tagged notes
  host.click(host.node_by_testid("sec-#rail").unwrap())
  assert_eq(root.model().section, "#rail")
  assert_true(host.node_by_testid("doc-row-alpine-trip") is Some(_))
  assert_true(host.node_by_testid("doc-row-milan") is Some(_))
  assert_eq(host.node_by_testid("doc-row-naples"), None)

  // Switch to Tasks and hide completed tasks via queue-more-menu
  host.click(host.node_by_testid("sec-Tasks").unwrap())
  assert_true(host.node_by_testid("task-check-postcards") is Some(_))
  host.select_item(
    host.node_by_testid("queue-more-menu").unwrap(),
    "toggle_completed",
  )
  assert_eq(root.model().show_completed, false)
  assert_eq(host.node_by_testid("task-check-postcards"), None)
  assert_true(host.node_by_testid("task-check-notebook") is Some(_))

  // Toggle pin and close note via reader-more-menu
  host.click(host.node_by_testid("doc-row-alpine-trip").unwrap())
  assert_eq(root.model().selected_doc().unwrap().pinned, true)
  host.select_item(
    host.node_by_testid("reader-more-menu").unwrap(),
    "toggle_pin",
  )
  assert_eq(root.model().selected_doc().unwrap().pinned, false)
  host.select_item(
    host.node_by_testid("reader-more-menu").unwrap(),
    "close_doc",
  )
  assert_eq(root.model().document_id, "")
  assert_true(host.node_by_testid("reader-empty") is Some(_))
  assert_eq(host.window_title(), "Kestrel Travel Notebook — Tasks")

  // Popover dismiss and Enter-key submission
  let pop_id = host.node_by_testid("new-note-popover").unwrap()
  host.click(pop_id)
  assert_eq(root.model().composing_note, true)
  host.dismiss_popover(pop_id)
  assert_eq(root.model().composing_note, false)

  host.click(pop_id)
  host.edit_text(
    host.node_by_testid("note-title-input").unwrap(),
    "Gelato in Bellagio",
  )
  let body_input = host.node_by_testid("note-body-input").unwrap()
  host.edit_text(body_input, "Pistachio by the pier.")
  host.press_key(body_input, "Enter")
  assert_eq(root.model().composing_note, false)
  assert_eq(root.model().documents.length(), 10)
  assert_eq(
    host.text_of(host.node_by_testid("reader-title").unwrap()),
    "Gelato in Bellagio",
  )

  root.dispose()
}

///|
fn abs_x_of(host : @UiNativeTesting.MockNativeHost, target : Int32) -> Double? {
  fn walk(id : Int32, acc_x : Double) -> Double? {
    let cur_x = match host.frame_of(id) {
      Some(f) => acc_x + f.x
      None => acc_x
    }
    if id == target {
      return Some(cur_x)
    }
    for child in host.children_of(id) {
      match walk(child, cur_x) {
        Some(hit) => return Some(hit)
        None => ()
      }
    }
    None
  }
  walk(host.root_id(), 0.0)
}

///|
test "LayoutTree geometry: reader-column max_width=680 centered, 3-col 1fr trip-stats-grid, and titlebar_safe_area" {
  // 1. macOS-like chromeless window (1440x900, titlebar_safe_left=76.0)
  let (host, root) = @UiNativeTesting.mount_root(
    @app.notebook_app(),
    (),
    viewport_w=1440.0,
    viewport_h=900.0,
    titlebar_safe_left=76.0,
  )

  // Reader column is bounded to max_width=680.0 and centered inside the Reader scroll view
  let scroll_id = host.node_by_testid("reader-scroll").unwrap()
  let col_id = host.node_by_testid("reader-column").unwrap()
  let scroll_f = host.frame_of(scroll_id).unwrap()
  let col_f = host.frame_of(col_id).unwrap()
  assert_true(col_f.w <= 680.0)
  assert_eq(col_f.w, 680.0)
  let expected_rel_x = (scroll_f.w - col_f.w) / 2.0
  assert_true((col_f.x - expected_rel_x).abs() <= 1.5)
  // Window-absolute X is well past 300.0 on a 1440px display
  let col_abs_x = abs_x_of(host, col_id).unwrap()
  assert_true(col_abs_x > 300.0)

  // 3-column 1fr Trip Stats Grid renders 3 equal-width cards with live counts
  let grid_id = host.node_by_testid("trip-stats-grid").unwrap()
  let grid_f = host.frame_of(grid_id).unwrap()
  assert_eq(grid_f.w, 680.0)
  let c0 = host.frame_of(host.node_by_testid("stat-notes").unwrap()).unwrap()
  let c1 = host.frame_of(host.node_by_testid("stat-open").unwrap()).unwrap()
  let c2 = host
    .frame_of(host.node_by_testid("stat-completed").unwrap())
    .unwrap()
  assert_true(c0.w > 200.0 && c1.w > 200.0 && c2.w > 200.0)
  // Equal 1fr tracks (cumulative device-pixel rounding allows at most 1px diff)
  assert_true((c0.w - c1.w).abs() <= 1.0)
  assert_true((c1.w - c2.w).abs() <= 1.0)
  assert_eq(c0.w + c1.w + c2.w + 20.0, grid_f.w)
  assert_eq(c0.x, 0.0)
  assert_eq(c1.x, c0.w + 10.0)
  assert_eq(c2.x, c1.x + c1.w + 10.0)
  assert_eq(c0.h, 68.0)
  assert_eq(c1.h, 68.0)
  assert_eq(c2.h, 68.0)
  assert_eq(host.text_of(host.node_by_testid("stat-val-notes").unwrap()), "8")
  assert_eq(host.text_of(host.node_by_testid("stat-val-open").unwrap()), "7")
  assert_eq(
    host.text_of(host.node_by_testid("stat-val-completed").unwrap()),
    "3",
  )

  // macOS titlebar_safe_left=76.0 shifts sidebar toolbar toggle right (8 + 76 = 84)
  let sb_toggle_mac = host
    .frame_of(host.node_by_testid("sidebar-toggle").unwrap())
    .unwrap()
  assert_eq(sb_toggle_mac.x, 84.0)
  // While sidebar is visible, queue-toolbar does NOT apply titlebar_safe_area (left=18)
  let sec_title_open = host
    .frame_of(host.node_by_testid("section-title").unwrap())
    .unwrap()
  assert_eq(sec_title_open.x, 18.0)

  // Collapse sidebar -> smooth LayoutAnimation + queue-toolbar now carries titlebar_safe_area (10 + 76 = 86)!
  host.click(host.node_by_testid("sidebar-toggle").unwrap())
  assert_eq(root.model().show_sidebar, false)
  assert_true(root.has_active_animations())
  ignore(root.advance_frame_ms(200.0))
  let q_toggle_mac = host
    .frame_of(host.node_by_testid("sidebar-toggle").unwrap())
    .unwrap()
  assert_eq(q_toggle_mac.x, 86.0)

  // Wide monitor resize: reader-column stays bounded at 680 and even relative x > 300!
  host.set_viewport(1920.0, 1080.0)
  root.relayout()
  let col_wide = host.frame_of(col_id).unwrap()
  assert_eq(col_wide.w, 680.0)
  assert_true(col_wide.x > 300.0)

  root.dispose()

  // 2. Linux / Web host (titlebar_safe_left=0.0): zero wasted left padding in both states!
  let (host_lin, root_lin) = @UiNativeTesting.mount_root(
    @app.notebook_app(),
    (),
    viewport_w=1440.0,
    viewport_h=900.0,
    titlebar_safe_left=0.0,
  )
  let sb_toggle_lin = host_lin
    .frame_of(host_lin.node_by_testid("sidebar-toggle").unwrap())
    .unwrap()
  assert_eq(sb_toggle_lin.x, 8.0)
  host_lin.click(host_lin.node_by_testid("sidebar-toggle").unwrap())
  let q_toggle_lin = host_lin
    .frame_of(host_lin.node_by_testid("sidebar-toggle").unwrap())
    .unwrap()
  assert_eq(q_toggle_lin.x, 10.0)
  root_lin.dispose()
}

///|
test "Loom motion delegation: matched_geometry, view motion, and presence retire with zero main-thread ticks" {
  let host = @UiNativeTesting.MockNativeHost::new(
    viewport_w=1440.0,
    viewport_h=900.0,
  )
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
    presentation_frame=fn(id) {
      match frames_map.get(id) {
        Some(r) => Some(r)
        None => host.frame_of(id)
      }
    },
  )
  host.set_motion_ops(Some(motion))

  let root = @UiNativeReconciler.mount_root(
    host.host_ops(),
    @app.notebook_app(),
    (),
  )
  // Initial mount renders pinned badge with_presence; 0 main-thread animation ticks
  assert_true(enters.val >= 1)
  assert_false(root.has_active_animations())

  // Selecting another document card triggers view-level with_motion visual diff & pinned badge retire
  let visuals_before = anim_visuals.val
  let retires_before_select = retires.val
  host.click(host.node_by_testid("doc-row-naples").unwrap())
  assert_eq(root.model().document_id, "naples")
  assert_true(anim_visuals.val > visuals_before)
  assert_true(retires.val > retires_before_select)
  assert_false(root.has_active_animations())

  // Switching sidebar section slides matched_geometry("notebook-filter-pill") via animate_frame
  let frames_before_sec = anim_frames.val
  host.click(host.node_by_testid("sec-All Notes").unwrap())
  assert_eq(root.model().section, "All Notes")
  assert_true(host.node_by_testid("sec-pill-All Notes") is Some(_))
  assert_true(anim_frames.val > frames_before_sec)
  assert_false(root.has_active_animations())

  // Copying note enters reader-toast via with_presence; switching section retires it asynchronously
  let enters_before_toast = enters.val
  host.click(host.node_by_testid("copy-note-btn").unwrap())
  assert_true(host.node_by_testid("reader-toast") is Some(_))
  assert_true(enters.val > enters_before_toast)
  assert_false(root.has_active_animations())

  let retires_before_toast_exit = retires.val
  host.click(host.node_by_testid("sec-Tasks").unwrap())
  assert_true(retires.val > retires_before_toast_exit)
  assert_false(root.has_active_animations())

  // Sidebar collapse delegates layout animation to MotionOps with zero main-thread ticks
  let frames_before_sidebar = anim_frames.val
  host.click(host.node_by_testid("sidebar-toggle").unwrap())
  assert_eq(root.model().show_sidebar, false)
  assert_true(anim_frames.val > frames_before_sidebar)
  assert_false(root.has_active_animations())

  // Draining retired callbacks finalizes physical host node destruction
  let destroys_before_drain = host.destroyed_count()
  assert_true(!retire_cbs.is_empty())
  for cb in retire_cbs {
    cb()
  }
  assert_true(host.destroyed_count() > destroys_before_drain)
  root.dispose()
}

///|
test "Archive banner with_presence enters on task completion and retires cleanly after archive" {
  let host = @UiNativeTesting.MockNativeHost::new(
    viewport_w=1440.0,
    viewport_h=900.0,
  )
  let enters : Ref[Int32] = { val: 0, }
  let retires : Ref[Int32] = { val: 0, }
  let retire_cbs : Array[() -> Unit] = []

  let motion : @UiNativeReconciler.MotionOps[Int32] = @UiNativeReconciler.MotionOps::make(
    animate_frame=fn(_id, _from, _to, _tr) { () },
    animate_visuals=fn(_id, _prev, _next, _patch, _tr) { () },
    animate_presence_enter=fn(_id, _fx, _tr) { enters.val += 1 },
    retire_node=fn(_id, _fx, _tr, done) {
      retires.val += 1
      retire_cbs.push(done)
      true
    },
    presentation_frame=fn(id) { host.frame_of(id) },
  )
  host.set_motion_ops(Some(motion))

  let root = @UiNativeReconciler.mount_root(
    host.host_ops(),
    @app.notebook_app(),
    (),
  )
  host.click(host.node_by_testid("sec-Naples").unwrap())
  assert_eq(host.node_by_testid("archive-banner"), None)

  let enters_before = enters.val
  host.toggle_bool(host.node_by_testid("task-check-notebook").unwrap(), true)
  assert_true(host.node_by_testid("archive-banner") is Some(_))
  assert_true(enters.val > enters_before)
  assert_false(root.has_active_animations())

  let retires_before = retires.val
  host.click(host.node_by_testid("archive-doc-btn").unwrap())
  assert_eq(root.model().archived_doc_count(), 2)
  assert_true(retires.val > retires_before)
  assert_false(root.has_active_animations())

  let destroys_before = host.destroyed_count()
  for cb in retire_cbs {
    cb()
  }
  assert_true(host.destroyed_count() > destroys_before)
  root.dispose()
}

///|
test "Segmented filter and Hide Completed animate task rows via FLIP and presence retire with zero ticks" {
  let host = @UiNativeTesting.MockNativeHost::new(
    viewport_w=1440.0,
    viewport_h=900.0,
  )
  let anim_frames : Ref[Int32] = { val: 0, }
  let enters : Ref[Int32] = { val: 0, }
  let retires : Ref[Int32] = { val: 0, }
  let retire_cbs : Array[() -> Unit] = []

  let motion : @UiNativeReconciler.MotionOps[Int32] = @UiNativeReconciler.MotionOps::make(
    animate_frame=fn(_id, _from, _to, _tr) { anim_frames.val += 1 },
    animate_visuals=fn(_id, _prev, _next, _patch, _tr) { () },
    animate_presence_enter=fn(_id, _fx, _tr) { enters.val += 1 },
    retire_node=fn(_id, _fx, _tr, done) {
      retires.val += 1
      retire_cbs.push(done)
      true
    },
    presentation_frame=fn(id) { host.frame_of(id) },
  )
  host.set_motion_ops(Some(motion))

  let root = @UiNativeReconciler.mount_root(
    host.host_ops(),
    @app.notebook_app(),
    (),
  )
  assert_false(root.has_active_animations())

  // Hide Completed retires completed task rows and FLIP-reflows remaining rows
  let frames_before_hide = anim_frames.val
  let retires_before_hide = retires.val
  host.select_item(
    host.node_by_testid("queue-more-menu").unwrap(),
    "toggle_completed",
  )
  assert_eq(root.model().show_completed, false)
  assert_true(retires.val > retires_before_hide)
  assert_true(anim_frames.val > frames_before_hide)
  assert_false(root.has_active_animations())

  // Switch segmented filter All -> Today -> All triggers retire + enter with 0 main-thread ticks
  let retires_before_today = retires.val
  host.click(host.node_by_testid("task-filter-Today").unwrap())
  assert_eq(root.model().filter, "Today")
  assert_true(retires.val > retires_before_today)
  assert_false(root.has_active_animations())

  let enters_before_all = enters.val
  host.click(host.node_by_testid("task-filter-All").unwrap())
  assert_eq(root.model().filter, "All")
  assert_true(enters.val > enters_before_all)
  assert_false(root.has_active_animations())

  let destroys_before = host.destroyed_count()
  assert_true(!retire_cbs.is_empty())
  for cb in retire_cbs {
    cb()
  }
  assert_true(host.destroyed_count() > destroys_before)
  root.dispose()
}

///|
test "filter switch shrinks group height (no stale blank gap from taffy 0.3.13 regression)" {
  let (host, root) = @UiNativeTesting.mount_root(
    @app.notebook_app(),
    (),
    viewport_w=1440.0,
    viewport_h=900.0,
  )
  let grp0 = host
    .frame_of(host.node_by_testid("grp-alpine-trip").unwrap())
    .unwrap()
  host.click(host.node_by_testid("task-filter-Upcoming").unwrap())
  assert_eq(root.model().filter, "Upcoming")
  ignore(root.advance_frame_ms(1000.0))
  let grp1 = host
    .frame_of(host.node_by_testid("grp-alpine-trip").unwrap())
    .unwrap()
  // Three of six rows filtered out: group height must shrink by their
  // 26px rows (78px), not retain the pre-filter height (blank gap bug
  // from taffy 0.3.13's skipped cross probe, fixed in 0.3.14).
  assert_true(grp1.h < grp0.h - 60.0)
  root.dispose()
}

///|
test "selected segment carries primary fill class after click" {
  let (host, root) = @UiNativeTesting.mount_root(
    @app.notebook_app(),
    (),
    viewport_w=1440.0,
    viewport_h=900.0,
  )
  host.click(host.node_by_testid("task-filter-Upcoming").unwrap())
  assert_eq(root.model().filter, "Upcoming")
  let node = host.node_by_testid("task-filter-Upcoming").unwrap()
  let cls = host.prop_of(node, "class")
  let cls_str = match cls {
    Some(p) => "\{p}"
    None => "NONE"
  }
  assert_true(cls_str.contains("selected:bg-primary"))
  root.dispose()
}

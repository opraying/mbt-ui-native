///|
/// Kestrel Travel Notebook ("From Naples to the Alps") rendered 100%
/// declaratively via pure MoonBit `@Ui` + `@UiNative` (zero JS engine!).

///|
let motion_pill : @UiNative.AnimTransition = @UiNative.anim_spring(
  stiffness=260.0,
  damping=27.0,
)

///|
let motion_layout : @UiNative.AnimTransition = @UiNative.anim_spring(
  stiffness=240.0,
  damping=26.0,
)

///|
let motion_visual : @UiNative.AnimTransition = @UiNative.anim_timing(
  duration_ms=220.0,
  easing=EaseOut,
)

///|
let motion_presence_enter : @UiNative.AnimTransition = @UiNative.anim_spring(
  stiffness=300.0,
  damping=26.0,
)

///|
fn dispatch_msg(
  dispatch_ref : Ref[(NotebookMsg) -> Unit],
  msg : NotebookMsg,
) -> Unit {
  (dispatch_ref.val)(msg)
}

///|
fn completion_symbol(
  done : Int32,
  total : Int32,
) -> (String, @UiNative.ColorToken) {
  if total > 0 && done == total {
    ("checkmark.circle.fill", Blue)
  } else if done > 0 {
    ("circle.lefthalf.filled", Blue)
  } else {
    ("circle.dotted", Secondary)
  }
}

///|
fn render_sidebar_row(
  m : NotebookModel,
  name : String,
  symbol : String,
  color : @UiNative.ColorToken,
) -> @Ui.ViewNode[NotebookMsg, @Ui.NoEnv] {
  let selected = m.section == name
  let badge = section_badge_count(m, name)
  let children : Array[@Ui.ViewNode[NotebookMsg, @Ui.NoEnv]] = []
  if selected {
    children.push(
      @UiNative.with_matched_geometry(
        @UiNative.box(
          class="w-[4px] h-[18px] rounded-full bg-blue-500",
          key="sec-pill-\{name}",
          testid="sec-pill-\{name}",
          [],
        ),
        "notebook-filter-pill",
        transition=motion_pill,
      ),
    )
  }
  children.push(@UiNative.icon(symbol, size=14.0, color~))
  children.push(
    @UiNative.label(
      name,
      font_size=13.0,
      weight=if selected { Semibold } else { Regular },
      color=Primary,
    ),
  )
  children.push(@UiNative.spacer())
  if badge > 0 {
    children.push(
      @UiNative.label(badge.to_string(), font_size=11.5, color=Secondary),
    )
  }
  @UiNative.row_button(
    on_press=SetSection(name),
    selected~,
    spacing=7.0,
    padding=@UiNative.Insets::xy(8.0, 0.0),
    height=28.0,
    corner_radius=7.0,
    key="sec-\{name}",
    testid="sec-\{name}",
    children,
  )
}

///|
fn render_sidebar(
  ctx : @Ui.ViewCtx[Unit],
  dispatch_ref : Ref[(NotebookMsg) -> Unit],
  m : NotebookModel,
) -> @Ui.ViewNode[NotebookMsg, @Ui.NoEnv] {
  let nav_items : Array[@Ui.ViewNode[NotebookMsg, @Ui.NoEnv]] = [
    @UiNative.popover(
      open=m.composing_note,
      on_toggle=ToggleQuickNotePopover,
      on_dismiss=DismissQuickNotePopover,
      title="New Note",
      symbol="square.and.pencil",
      variant="plain",
      width=310.0,
      key="new-note-popover",
      testid="new-note-popover",
      [
        @UiNative.vstack(spacing=10.0, padding=@UiNative.Insets::all(14.0), [
          @UiNative.label("New Note", font_size=14.0, weight=Semibold),
          @UiKitComponents.input(
            ctx,
            value=m.note_title_draft,
            placeholder="Note title",
            on_input=fn(s) { dispatch_msg(dispatch_ref, EditNoteTitle(s)) },
            testid="note-title-input",
            key="note-title-input",
          ),
          @UiNative.text_field(
            value=m.note_body_draft,
            placeholder="Write a short note…",
            on_edit=fn(s) { EditNoteBody(s) },
            on_submit=fn(_) { SubmitQuickNote },
            key="note-body-input",
            testid="note-body-input",
          ),
          @UiNative.hstack(spacing=8.0, align=Center, [
            @UiNative.spacer(),
            @UiKitComponents.button(
              ctx,
              "Cancel",
              variant="secondary",
              on_press=fn(_) {
                dispatch_msg(dispatch_ref, DismissQuickNotePopover)
              },
              testid="cancel-note-btn",
              key="cancel-note-btn",
            ),
            @UiKitComponents.button(
              ctx,
              "Add to Inbox",
              variant="primary",
              disabled=m.note_title_draft.trim().is_empty(),
              on_press=fn(_) { dispatch_msg(dispatch_ref, SubmitQuickNote) },
              testid="save-note-btn",
              key="save-note-btn",
            ),
          ]),
        ]),
      ],
    ),
    render_sidebar_row(m, "All Notes", "doc.text", Secondary),
    render_sidebar_row(m, "Inbox", "tray", Secondary),
    render_sidebar_row(m, "Tasks", "checklist", Primary),
    render_sidebar_row(m, "Pinned", "pin", Secondary),
    render_sidebar_row(m, "Archive", "archivebox", Secondary),
    @UiNative.vstack(
      padding=@UiNative.Insets::make(top=12.0, bottom=2.0, left=8.0),
      [
        @UiNative.label(
          "Travel notebook",
          role=SectionHeader,
          font_size=11.0,
          weight=Semibold,
          color=Secondary,
        ),
      ],
    ),
  ]
  for item in space_items() {
    let (name, sym, color) = item
    nav_items.push(render_sidebar_row(m, name, sym, color))
  }
  nav_items.push(
    @UiNative.vstack(
      padding=@UiNative.Insets::make(top=12.0, bottom=2.0, left=8.0),
      [
        @UiNative.label(
          "Tags",
          role=SectionHeader,
          font_size=11.0,
          weight=Semibold,
          color=Secondary,
        ),
      ],
    ),
  )
  for tag in sorted_unique_tags(m.documents) {
    nav_items.push(render_sidebar_row(m, tag, "tag", Secondary))
  }

  @UiNative.vstack(
    spacing=8.0,
    width=224.0,
    fill_cross=true,
    surface=Sidebar,
    key="sidebar-pane",
    testid="sidebar-pane",
    [
      @UiNative.hstack(
        spacing=6.0,
        padding=@UiNative.Insets::make(
          top=10.0,
          bottom=4.0,
          left=8.0,
          right=10.0,
        ),
        align=Center,
        height=38.0,
        titlebar_safe_area=true,
        key="sidebar-toolbar",
        testid="sidebar-toolbar",
        [
          @UiNative.button(
            "",
            on_press=ToggleSidebar,
            symbol="sidebar.left",
            variant="toolbar",
            color=Secondary,
            width=28.0,
            height=24.0,
            key="sidebar-toggle",
            testid="sidebar-toggle",
            tooltip="Hide Sidebar",
          ),
          @UiNative.spacer(),
          @UiNative.label(
            "Kestrel",
            font_size=11.5,
            weight=Semibold,
            color=Secondary,
          ),
        ],
      ),
      @UiNative.vstack(padding=@UiNative.Insets::xy(10.0, 0.0), [
        @UiKitComponents.input(
          ctx,
          value=m.query,
          placeholder="Search trip notes…",
          on_input=fn(q) { dispatch_msg(dispatch_ref, SetQuery(q)) },
          testid="search-notes",
          key="search-notes",
        ),
      ]),
      @UiNative.scroll(
        spacing=2.0,
        padding=@UiNative.Insets::make(
          top=2.0,
          bottom=14.0,
          left=8.0,
          right=8.0,
        ),
        grow=true,
        nav_items,
      ),
    ],
  )
}

///|
fn render_due_badge(
  due : String,
  checked : Bool,
  in_queue : Bool,
) -> @Ui.ViewNode[NotebookMsg, @Ui.NoEnv] {
  let is_accent = !checked && in_queue && due == "Today"
  @UiNative.hstack(
    padding=@UiNative.Insets::xy(7.0, 2.0),
    align=Center,
    surface=if is_accent { Banner } else { SubtleCard },
    corner_radius=8.0,
    [
      @UiNative.label(
        due,
        font_size=11.0,
        weight=Medium,
        color=if is_accent {
          Accent
        } else if checked {
          Tertiary
        } else {
          Secondary
        },
      ),
    ],
  )
}

///|
fn render_stat_card(
  title : String,
  value : String,
  symbol : String,
  color : @UiNative.ColorToken,
  id : String,
) -> @Ui.ViewNode[NotebookMsg, @Ui.NoEnv] {
  @UiNative.vstack(
    spacing=4.0,
    padding=@UiNative.Insets::make(top=10.0, bottom=10.0, left=12.0, right=12.0),
    surface=SubtleCard,
    corner_radius=10.0,
    border=true,
    key="stat-\{id}",
    testid="stat-\{id}",
    [
      @UiNative.hstack(spacing=5.0, align=Center, [
        @UiNative.icon(symbol, size=12.0, color~),
        @UiNative.label(title, font_size=11.0, weight=Medium, color=Secondary),
      ]),
      @UiNative.label(
        value,
        font_size=20.0,
        weight=Bold,
        color=Primary,
        key="stat-val-\{id}",
        testid="stat-val-\{id}",
      ),
    ],
  )
}

///|
fn render_queue_pane(
  ctx : @Ui.ViewCtx[Unit],
  dispatch_ref : Ref[(NotebookMsg) -> Unit],
  seg_sig : @Reactive.Signal[String],
  m : NotebookModel,
  selected_doc : TravelDoc?,
) -> @Ui.ViewNode[NotebookMsg, @Ui.NoEnv] {
  // Keep the facade-owned filter signal in step with the TEA model
  // (covers reload_state_json, which bypasses update).
  if seg_sig.peek() != m.filter {
    ignore(seg_sig.set(m.filter))
  }
  let docs = visible_documents(m)
  let header_children : Array[@Ui.ViewNode[NotebookMsg, @Ui.NoEnv]] = []
  if !m.show_sidebar {
    header_children.push(
      @UiNative.button(
        "",
        on_press=ToggleSidebar,
        symbol="sidebar.left",
        variant="toolbar",
        color=Secondary,
        width=28.0,
        height=24.0,
        key="sidebar-toggle",
        testid="sidebar-toggle",
        tooltip="Show Sidebar",
      ),
    )
  }
  header_children.push(
    @UiNative.label(
      m.section,
      role=Title,
      font_size=16.0,
      weight=Semibold,
      color=Primary,
      key="section-title",
      testid="section-title",
    ),
  )
  header_children.push(@UiNative.spacer())
  header_children.push(
    @UiKitComponents.segmented_control(
      ctx,
      [("All", "All"), ("Today", "Today"), ("Upcoming", "Upcoming")],
      seg_sig,
      on_change=fn(f) { dispatch_msg(dispatch_ref, SetFilter(f)) },
      id="task-filter",
      testid="task-filter",
    ),
  )
  header_children.push(
    @UiNative.menu_button(
      "",
      [
        (
          "toggle_completed",
          if m.show_completed {
            "Hide Completed"
          } else {
            "Show Completed"
          },
        ),
      ],
      on_select=fn(a) { QueueMenuAction(a) },
      symbol="ellipsis.circle",
      variant="toolbar",
      width=30.0,
      height=26.0,
      key="queue-more-menu",
      testid="queue-more-menu",
      tooltip="Task Options",
    ),
  )

  let list_nodes : Array[@Ui.ViewNode[NotebookMsg, @Ui.NoEnv]] = []
  if docs.is_empty() {
    list_nodes.push(
      @UiNative.with_presence(
        @UiNative.vstack(
          spacing=6.0,
          padding=@UiNative.Insets::make(top=60.0, left=20.0, right=20.0),
          align=Center,
          key="queue-empty",
          testid="queue-empty",
          [
            @UiNative.icon("checklist", size=28.0, color=Secondary),
            @UiNative.label(
              "No matching notes",
              font_size=15.0,
              weight=Semibold,
            ),
            @UiNative.label(
              "Try another section, filter, or search query.",
              font_size=12.5,
              color=Secondary,
            ),
          ],
        ),
        enter=Fade,
        exit=Fade,
        transition=motion_presence_enter,
      ),
    )
  } else {
    for doc in docs {
      let group_tasks = visible_tasks_for(m, doc.id)
      let (done_cnt, total_cnt) = doc_completion(m.tasks, doc.id)
      let (ring_sym, ring_color) = completion_symbol(done_cnt, total_cnt)
      let is_selected = doc.id == m.document_id
      let group_children : Array[@Ui.ViewNode[NotebookMsg, @Ui.NoEnv]] = [
        @UiNative.with_presence(
          @UiNative.with_motion(
            @UiNative.row_button(
              on_press=SelectDoc(doc.id),
              selected=is_selected,
              spacing=8.0,
              padding=@UiNative.Insets::xy(6.0, 0.0),
              height=30.0,
              corner_radius=7.0,
              class=if is_selected { "opacity-100" } else { "opacity-90" },
              key="doc-row-\{doc.id}",
              testid="doc-row-\{doc.id}",
              [
                @UiNative.icon(ring_sym, size=15.0, color=ring_color),
                @UiNative.label(
                  doc.title,
                  font_size=14.0,
                  weight=Semibold,
                  color=Primary,
                ),
                @UiNative.spacer(),
                if total_cnt > 0 {
                  @UiNative.label(
                    "\{done_cnt}/\{total_cnt}",
                    font_size=11.0,
                    color=Secondary,
                  )
                } else {
                  @UiNative.label(doc.space, font_size=11.0, color=Secondary)
                },
              ],
            ),
            motion_layout,
            layout=true,
          ),
          enter=Fade,
          exit=Fade,
          transition=motion_visual,
        ),
      ]
      for task in group_tasks {
        let tid = task.id
        let row_children : Array[@Ui.ViewNode[NotebookMsg, @Ui.NoEnv]] = [
          @UiNative.checkbox(
            task.title,
            checked=task.done,
            on_change=fn(c) { SetTaskDone(tid, c) },
            font_size=13.0,
            color=if task.done { Tertiary } else { Primary },
            key="task-check-\{tid}",
            testid="task-check-\{tid}",
          ),
          @UiNative.spacer(),
        ]
        if !task.due.is_empty() {
          row_children.push(render_due_badge(task.due, task.done, true))
        }
        group_children.push(
          @UiNative.with_presence(
            @UiNative.with_motion(
              @UiNative.hstack(
                spacing=6.0,
                padding=@UiNative.Insets::make(
                  top=3.0,
                  bottom=3.0,
                  left=8.0,
                  right=4.0,
                ),
                align=Center,
                key="qrow-\{tid}",
                row_children,
              ),
              motion_layout,
              layout=true,
            ),
            enter=Fade,
            exit=Fade,
            transition=motion_visual,
          ),
        )
      }
      list_nodes.push(
        @UiNative.with_motion(
          @UiNative.vstack(
            spacing=2.0,
            padding=@UiNative.Insets::make(bottom=14.0),
            key="grp-\{doc.id}",
              testid="grp-\{doc.id}",
            group_children,
          ),
          motion_layout,
          layout=true,
        ),
      )
    }
  }

  let queue_scroll_nodes : Array[@Ui.ViewNode[NotebookMsg, @Ui.NoEnv]] = []
  if !docs.is_empty() {
    queue_scroll_nodes.push(
      @UiNative.with_sticky(
        @UiNative.hstack(
          spacing=6.0,
          padding=@UiNative.Insets::xy(8.0, 4.0),
          align=Center,
          surface=Window,
          key="queue-sticky-hdr",
          testid="queue-sticky-hdr",
          [
            @UiNative.label(
              "\{m.section} · \{docs.length()} notes",
              role=SectionHeader,
              font_size=11.0,
              weight=Semibold,
              color=Secondary,
            ),
            @UiNative.spacer(),
            @UiNative.label(
              m.filter,
              font_size=10.5,
              weight=Medium,
              color=Tertiary,
            ),
          ],
        ),
      ),
    )
  }
  for node in list_nodes {
    queue_scroll_nodes.push(node)
  }

  let pane_children : Array[@Ui.ViewNode[NotebookMsg, @Ui.NoEnv]] = [
    @UiNative.hstack(
      spacing=6.0,
      padding=@UiNative.Insets::make(
        top=10.0,
        bottom=6.0,
        left=if m.show_sidebar { 18.0 } else { 10.0 },
        right=12.0,
      ),
      align=Center,
      height=50.0,
      titlebar_safe_area=!m.show_sidebar,
      key="queue-toolbar",
      testid="queue-toolbar",
      header_children,
    ),
    @UiNative.scroll(
      spacing=4.0,
      padding=@UiNative.Insets::make(
        top=6.0,
        bottom=14.0,
        left=14.0,
        right=14.0,
      ),
      grow=true,
      key="queue-scroll",
      testid="queue-scroll",
      queue_scroll_nodes,
    ),
  ]

  match selected_doc {
    Some(doc) => {
      let (done_cnt, total_cnt) = doc_completion(m.tasks, doc.id)
      if !doc.archived && total_cnt > 0 && done_cnt == total_cnt {
        pane_children.push(
          @UiNative.with_presence(
            @UiNative.vstack(
              padding=@UiNative.Insets::make(bottom=4.0, left=16.0, right=16.0),
              key="archive-banner-wrap",
              [
                @UiNative.hstack(
                  spacing=8.0,
                  padding=@UiNative.Insets::make(
                    top=6.0,
                    bottom=6.0,
                    left=12.0,
                    right=10.0,
                  ),
                  align=Center,
                  surface=Banner,
                  corner_radius=14.0,
                  key="archive-banner",
                  testid="archive-banner",
                  [
                    @UiNative.label(
                      "\{doc.title} is done",
                      font_size=12.0,
                      color=Secondary,
                    ),
                    @UiNative.spacer(),
                    @UiKitComponents.button(
                      ctx,
                      "Archive",
                      variant="primary",
                      size="sm",
                      on_press=fn(_) {
                        dispatch_msg(dispatch_ref, ArchiveDoc(doc.id))
                      },
                      testid="archive-doc-btn",
                      key="archive-doc-btn",
                    ),
                  ],
                ),
              ],
            ),
            enter=Pop(scale=0.96),
            exit=Fade,
            transition=motion_presence_enter,
          ),
        )
      }
    }
    None => ()
  }

  let selected_title = match selected_doc {
    Some(d) => d.title
    None => "No note selected"
  }
  pane_children.push(
    @UiNative.hstack(
      padding=@UiNative.Insets::make(
        top=6.0,
        bottom=14.0,
        left=16.0,
        right=16.0,
      ),
      align=Center,
      [
        @UiNative.spacer(),
        @UiNative.popover(
          open=m.adding_task,
          on_toggle=ToggleAddTaskPopover,
          on_dismiss=DismissAddTaskPopover,
          title="New Task",
          symbol="plus",
          variant="toolbar",
          anchor_width=166.0,
          width=290.0,
          disabled=selected_doc is None,
          key="new-task-popover",
          testid="new-task-popover",
          [
            @UiNative.vstack(
              spacing=10.0,
              padding=@UiNative.Insets::all(14.0),
              [
                @UiNative.label("New Task", font_size=14.0, weight=Semibold),
                @UiNative.label(selected_title, font_size=12.0, color=Secondary),
                @UiKitComponents.input(
                  ctx,
                  value=m.task_draft,
                  placeholder="Task title",
                  on_input=fn(s) {
                    dispatch_msg(dispatch_ref, EditTaskDraft(s))
                  },
                  testid="new-task-input",
                  key="new-task-input",
                ),
                @UiNative.hstack(spacing=8.0, align=Center, [
                  @UiNative.spacer(),
                  @UiKitComponents.button(
                    ctx,
                    "Cancel",
                    variant="secondary",
                    on_press=fn(_) {
                      dispatch_msg(dispatch_ref, DismissAddTaskPopover)
                    },
                    testid="cancel-task-btn",
                    key="cancel-task-btn",
                  ),
                  @UiKitComponents.button(
                    ctx,
                    "Add Task",
                    variant="primary",
                    disabled=m.task_draft.trim().is_empty(),
                    on_press=fn(_) { dispatch_msg(dispatch_ref, SubmitNewTask) },
                    testid="confirm-task-btn",
                    key="confirm-task-btn",
                  ),
                ]),
              ],
            ),
          ],
        ),
        @UiNative.spacer(),
      ],
    ),
  )

  @UiNative.with_motion(
    @UiNative.vstack(
      spacing=0.0,
      width=364.0,
      fill_cross=true,
      key="queue-pane",
      testid="queue-pane",
      pane_children,
    ),
    motion_layout,
    layout=true,
  )
}

///|
fn render_reader_pane(
  ctx : @Ui.ViewCtx[Unit],
  dispatch_ref : Ref[(NotebookMsg) -> Unit],
  m : NotebookModel,
  selected_doc : TravelDoc?,
) -> @Ui.ViewNode[NotebookMsg, @Ui.NoEnv] {
  let card_children : Array[@Ui.ViewNode[NotebookMsg, @Ui.NoEnv]] = []

  match selected_doc {
    None =>
      card_children.push(
        @UiNative.with_presence(
          @UiNative.vstack(
            spacing=8.0,
            padding=@UiNative.Insets::make(top=140.0, left=40.0, right=40.0),
            align=Center,
            grow=true,
            key="reader-empty",
            testid="reader-empty",
            [
              @UiNative.icon("doc.text", size=34.0, color=Secondary),
              @UiNative.label(
                "No document selected",
                role=Title,
                font_size=18.0,
                weight=Semibold,
              ),
              @UiNative.label(
                "Choose a note in the list to read it here.",
                font_size=13.5,
                color=Secondary,
              ),
            ],
          ),
          enter=Fade,
          exit=Fade,
          transition=motion_presence_enter,
        ),
      )
    Some(doc) => {
      let doc_tasks = doc_tasks_all(m.tasks, doc.id)
      let (done_cnt, total_cnt) = doc_completion(m.tasks, doc.id)
      let (ring_sym, ring_color) = completion_symbol(done_cnt, total_cnt)

      let toolbar_items : Array[@Ui.ViewNode[NotebookMsg, @Ui.NoEnv]] = [
        @UiNative.button(
          "",
          on_press=SelectDoc(""),
          symbol="xmark",
          variant="toolbar",
          color=Secondary,
          width=28.0,
          height=26.0,
          key="close-doc-btn",
          testid="close-doc-btn",
          tooltip="Close Note",
        ),
        @UiNative.spacer(),
      ]
      if !m.status_toast.is_empty() {
        toolbar_items.push(
          @UiNative.with_presence(
            @UiNative.label(
              m.status_toast,
              font_size=11.5,
              weight=Medium,
              color=Accent,
              key="reader-toast",
              testid="reader-toast",
            ),
            enter=Slide(dx=0.0, dy=-10.0),
            exit=Fade,
            transition=motion_presence_enter,
          ),
        )
      }
      toolbar_items.push(
        @UiKitComponents.button(
          ctx,
          "Copy Note",
          variant="secondary",
          size="sm",
          on_press=fn(_) { dispatch_msg(dispatch_ref, CopySelectedNote) },
          testid="copy-note-btn",
          key="copy-note-btn",
        ),
      )
      toolbar_items.push(
        @UiNative.menu_button(
          "Aa",
          [
            ("13", "Small (13pt)"),
            ("15", "Standard (15pt)"),
            ("17", "Large (17pt)"),
          ],
          on_select=fn(a) { SetTextSize(a) },
          variant="toolbar",
          width=38.0,
          height=26.0,
          key="text-size-menu",
          testid="text-size-menu",
          tooltip="Text Size",
        ),
      )
      toolbar_items.push(
        @UiNative.menu_button(
          "",
          [
            ("toggle_pin", if doc.pinned { "Unpin Note" } else { "Pin Note" }),
            ("close_doc", "Close Note"),
          ],
          on_select=fn(a) { ReaderMenuAction(a) },
          symbol="ellipsis",
          variant="toolbar",
          width=30.0,
          height=26.0,
          key="reader-more-menu",
          testid="reader-more-menu",
          tooltip="Note Actions",
        ),
      )
      card_children.push(
        @UiNative.hstack(
          spacing=8.0,
          padding=@UiNative.Insets::make(
            top=10.0,
            bottom=8.0,
            left=14.0,
            right=14.0,
          ),
          align=Center,
          height=48.0,
          surface=Toolbar,
          key="reader-toolbar",
          testid="reader-toolbar",
          toolbar_items,
        ),
      )

      let article : Array[@Ui.ViewNode[NotebookMsg, @Ui.NoEnv]] = []

      let meta_nodes : Array[@Ui.ViewNode[NotebookMsg, @Ui.NoEnv]] = [
        @UiNative.hstack(
          spacing=5.0,
          padding=@UiNative.Insets::xy(8.0, 2.0),
          align=Center,
          surface=SubtleCard,
          corner_radius=8.0,
          [
            @UiNative.image(
              Symbol("mountain.2.fill"),
              fit=Contain,
              tint=Teal,
              width=14.0,
              height=14.0,
              key="reader-hero-badge",
              testid="reader-hero-badge",
            ),
            @UiNative.label(
              doc.space,
              font_size=11.5,
              weight=Medium,
              color=Secondary,
            ),
          ],
        ),
      ]
      if doc.pinned {
        meta_nodes.push(
          @UiNative.with_presence(
            @UiNative.hstack(
              spacing=4.0,
              padding=@UiNative.Insets::xy(7.0, 2.0),
              align=Center,
              surface=Banner,
              corner_radius=8.0,
              key="reader-pinned-badge",
              testid="reader-pinned-badge",
              [
                @UiNative.icon("pin.fill", size=10.0, color=Accent),
                @UiNative.label(
                  "Pinned",
                  font_size=11.0,
                  weight=Medium,
                  color=Accent,
                ),
              ],
            ),
            enter=Pop(scale=0.92),
            exit=Fade,
            transition=motion_presence_enter,
          ),
        )
      }
      for tag in doc.tags {
        meta_nodes.push(@UiNative.label(tag, font_size=11.5, color=Secondary))
      }
      article.push(
        @UiNative.with_motion(
          @UiNative.hstack(spacing=8.0, align=Center, meta_nodes),
          motion_visual,
        ),
      )

      article.push(
        @UiNative.hstack(spacing=10.0, align=Center, [
          @UiNative.icon(ring_sym, size=22.0, color=ring_color),
          @UiNative.paragraph(
            doc.title,
            role=HeroTitle,
            font_size=m.text_size + 11.0,
            weight=Bold,
            selectable=true,
            grow=true,
            flex_shrink=1.0,
            key="reader-title",
            testid="reader-title",
          ),
        ]),
      )

      article.push(
        @UiNative.grid(
          columns=[Fr(1.0), Fr(1.0), Fr(1.0)],
          rows=[Px(68.0)],
          column_gap=10.0,
          key="trip-stats-grid",
          testid="trip-stats-grid",
          [
            render_stat_card(
              "Notes",
              m.active_doc_count().to_string(),
              "doc.text",
              Blue,
              "notes",
            ),
            render_stat_card(
              "Open Stops",
              m.open_task_count().to_string(),
              "map",
              Orange,
              "open",
            ),
            render_stat_card(
              "Completed",
              m.done_task_count().to_string(),
              "checkmark.circle.fill",
              Green,
              "completed",
            ),
          ],
        ),
      )

      if total_cnt > 0 {
        article.push(
          @UiNative.hstack(spacing=10.0, align=Center, [
            @UiKitComponents.progress(
              ctx,
              value=done_cnt.to_double() * 100.0 / total_cnt.to_double(),
              testid="reader-progress",
              key="reader-progress",
            ),
            @UiNative.label(
              "\{done_cnt} of \{total_cnt} done",
              font_size=11.5,
              color=Secondary,
              key="reader-progress-label",
              testid="reader-progress-label",
            ),
          ]),
        )
      }

      if !doc_tasks.is_empty() {
        let checklist_nodes : Array[@Ui.ViewNode[NotebookMsg, @Ui.NoEnv]] = [
          @UiNative.label(
            if doc.next_stop.is_empty() {
              "Checklist"
            } else {
              "Before we go"
            },
            font_size=m.text_size + 3.0,
            weight=Semibold,
          ),
        ]
        for task in doc_tasks {
          let tid = task.id
          let r_row : Array[@Ui.ViewNode[NotebookMsg, @Ui.NoEnv]] = [
            @UiNative.checkbox(
              task.title,
              checked=task.done,
              on_change=fn(c) { SetTaskDone(tid, c) },
              font_size=m.text_size,
              color=if task.done { Tertiary } else { Primary },
              key="reader-task-check-\{tid}",
              testid="reader-task-check-\{tid}",
            ),
            @UiNative.spacer(),
          ]
          if !task.due.is_empty() {
            r_row.push(render_due_badge(task.due, task.done, false))
          }
          checklist_nodes.push(
            @UiNative.with_presence(
              @UiNative.with_motion(
                @UiNative.hstack(
                  spacing=8.0,
                  padding=@UiNative.Insets::xy(0.0, 3.0),
                  align=Center,
                  key="rrow-\{tid}",
                  r_row,
                ),
                motion_layout,
                layout=true,
              ),
              enter=Fade,
              exit=Fade,
              transition=motion_visual,
            ),
          )
        }
        article.push(
          @UiNative.vstack(
            spacing=4.0,
            padding=@UiNative.Insets::make(top=10.0),
            checklist_nodes,
          ),
        )
      }

      if !doc.lead.is_empty() || !doc.body.is_empty() {
        let story : Array[@Ui.ViewNode[NotebookMsg, @Ui.NoEnv]] = []
        if !doc.next_stop.is_empty() {
          story.push(
            @UiNative.label(
              "The route",
              font_size=m.text_size + 5.0,
              weight=Bold,
            ),
          )
        }
        if !doc.lead.is_empty() {
          story.push(
            @UiNative.paragraph(
              doc.lead,
              font_size=m.text_size + 0.5,
              weight=Bold,
              selectable=true,
            ),
          )
        }
        if !doc.body.is_empty() {
          story.push(
            @UiNative.paragraph(
              doc.body,
              font_size=m.text_size,
              weight=Regular,
              selectable=true,
              key="reader-body",
              testid="reader-body",
            ),
          )
        }
        article.push(
          @UiNative.vstack(
            spacing=12.0,
            padding=@UiNative.Insets::make(top=14.0),
            story,
          ),
        )
      }

      if !doc.next_stop.is_empty() {
        article.push(
          @UiNative.with_motion(
            @UiNative.vstack(
              spacing=8.0,
              padding=@UiNative.Insets::make(
                top=16.0,
                bottom=24.0,
                left=16.0,
                right=16.0,
              ),
              surface=SubtleCard,
              corner_radius=12.0,
              border=true,
              key="reader-next-stop",
              [
                @UiNative.label(
                  "First stop",
                  font_size=m.text_size + 3.0,
                  weight=Bold,
                ),
                @UiNative.paragraph(
                  doc.next_stop,
                  font_size=m.text_size,
                  weight=Regular,
                  selectable=true,
                ),
              ],
            ),
            motion_visual,
          ),
        )
      }

      card_children.push(
        @UiNative.scroll(
          spacing=0.0,
          padding=@UiNative.Insets::make(
            top=18.0,
            bottom=44.0,
            left=28.0,
            right=28.0,
          ),
          align=Center,
          grow=true,
          key="reader-scroll-\{doc.id}",
          testid="reader-scroll",
          [
            @UiNative.vstack(
              spacing=14.0,
              max_width=680.0,
              fill_cross=true,
              key="reader-column",
              testid="reader-column",
              article,
            ),
          ],
        ),
      )
    }
  }

  @UiNative.with_motion(
    @UiNative.vstack(
      padding=@UiNative.Insets::make(top=8.0, bottom=8.0, left=4.0, right=8.0),
      min_width=400.0,
      grow=true,
      fill_cross=true,
      key="reader-pane",
      testid="reader-pane",
      [
        @UiNative.vstack(
          spacing=0.0,
          grow=true,
          fill_cross=true,
          surface=Card,
          corner_radius=16.0,
          border=true,
          card_children,
        ),
      ],
    ),
    motion_layout,
    layout=true,
  )
}

///|
/// Build the cross-platform pure-MoonBit Kestrel Travel Notebook `@Ui.UiComp`.
/// Runs unchanged on macOS (`UiAppKit`), Linux (`UiGtk`), Web (`UiNativeDom`), and headless tests (`UiNativeTesting`).
pub fn notebook_app() -> @Ui.UiComp[Unit, NotebookModel, NotebookMsg, @Ui.NoEnv] {
  // Effect UI form: the root binds the app `KitEnv` (Default skin,
  // catalog registry) for descendants via `kit_env_share`, captures the
  // Msg dispatch function through a sync subscription for facade
  // callbacks (which are Unit closures, not typed Msg values), and owns
  // the segmented filter's Signal (synced from `model.filter`).
  let env_ref = @UiKitAuthoring.KitEnvRef::new(
    @UiKitComponents.catalog_env(@UiKitSkinCore.default_skin()),
  )
  let dispatch_ref : Ref[(NotebookMsg) -> Unit] = Ref(fn(_) { () })
  let seg_sig = @Reactive.Signal::new("All")
  @Ui.UiComp::make(
    "KestrelTravelNotebook",
    model_codec=@Ui.Codec::json(),
    shares=[
      @UiKitAuthoring.kit_env_share(fn(_m : NotebookModel) { Some(env_ref) }),
    ],
    subscriptions=fn(_m, _p) {
      [
        @Ui.SubItem::make_sync("notebook-dispatch", fn(emit) {
          dispatch_ref.val = emit
          fn() { dispatch_ref.val = fn(_) { () } }
        }),
      ]
    },
    init=fn(ctx) {
      let m = initial_notebook()
      ctx.set(m).run_one(@UiNative.set_window_title(window_title_for(m)))
    },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        ToggleSidebar =>
          ctx
          .set({ ..m, show_sidebar: !m.show_sidebar, })
          .run_one(
            @UiNative.configure_next_layout_animation(
              @UiNative.LayoutAnimationConfig::ease_in_ease_out(
                duration_ms=180.0,
              ),
            ),
          )
        SetSection(sec) => {
          let mut first_doc = ""
          for d in m.documents {
            if belongs_to(sec, d, m.tasks) {
              first_doc = d.id
              break
            }
          }
          let next = {
            ..m,
            section: sec,
            filter: "All",
            query: "",
            document_id: first_doc,
            status_toast: "",
          }
          ctx
          .set(next)
          .run_one(@UiNative.set_window_title(window_title_for(next)))
        }
        SetFilter(f) => ctx.set({ ..m, filter: f, })
        SetQuery(q) => ctx.set({ ..m, query: q, })
        SelectDoc(id) => {
          let next = { ..m, document_id: id, status_toast: "", }
          ctx
          .set(next)
          .run_one(@UiNative.set_window_title(window_title_for(next)))
        }
        SetTaskDone(tid, checked) => {
          let next_tasks : Array[TravelTask] = []
          for t in m.tasks {
            if t.id == tid {
              next_tasks.push({ ..t, done: checked, })
            } else {
              next_tasks.push(t)
            }
          }
          ctx.set({ ..m, tasks: next_tasks, })
        }
        ArchiveDoc(target_id) => {
          let (done_cnt, total_cnt) = doc_completion(m.tasks, target_id)
          if total_cnt == 0 || done_cnt != total_cnt {
            ctx.set(m)
          } else {
            let next_docs : Array[TravelDoc] = []
            for d in m.documents {
              if d.id == target_id {
                next_docs.push({ ..d, archived: true, })
              } else {
                next_docs.push(d)
              }
            }
            let mut next_doc_id = ""
            for d in next_docs {
              if belongs_to(m.section, d, m.tasks) {
                next_doc_id = d.id
                break
              }
            }
            let next = {
              ..m,
              documents: next_docs,
              document_id: next_doc_id,
              status_toast: "Archived note",
            }
            ctx
            .set(next)
            .run_one(@UiNative.set_window_title(window_title_for(next)))
          }
        }
        ToggleAddTaskPopover =>
          ctx.set({ ..m, adding_task: !m.adding_task, task_draft: "", })
        DismissAddTaskPopover => ctx.set({ ..m, adding_task: false, })
        EditTaskDraft(s) => ctx.set({ ..m, task_draft: s, })
        SubmitNewTask => {
          let title = m.task_draft.trim().to_owned()
          if title.is_empty() || m.document_id.is_empty() {
            ctx.set(m)
          } else {
            let next_tasks = m.tasks.copy()
            next_tasks.push(
              make_task("new-\{m.tasks.length() + 1}", m.document_id, title),
            )
            ctx.set({
              ..m,
              tasks: next_tasks,
              task_draft: "",
              adding_task: false,
            })
          }
        }
        ToggleQuickNotePopover =>
          ctx.set({
            ..m,
            composing_note: !m.composing_note,
            note_title_draft: "",
            note_body_draft: "",
          })
        DismissQuickNotePopover => ctx.set({ ..m, composing_note: false, })
        EditNoteTitle(s) => ctx.set({ ..m, note_title_draft: s, })
        EditNoteBody(s) => ctx.set({ ..m, note_body_draft: s, })
        SubmitQuickNote => {
          let title = m.note_title_draft.trim().to_owned()
          if title.is_empty() {
            ctx.set(m)
          } else {
            let new_id = "note-\{m.documents.length() + 1}"
            let next_docs = m.documents.copy()
            next_docs.push(
              make_note(
                new_id,
                title,
                "Inbox",
                [],
                "",
                m.note_body_draft.trim().to_owned(),
              ),
            )
            let next = {
              ..m,
              documents: next_docs,
              document_id: new_id,
              section: "Inbox",
              filter: "All",
              query: "",
              composing_note: false,
              note_title_draft: "",
              note_body_draft: "",
              status_toast: "Added to Inbox",
            }
            ctx
            .set(next)
            .run_one(@UiNative.set_window_title(window_title_for(next)))
          }
        }
        QueueMenuAction(act) =>
          if act == "toggle_completed" {
            ctx.set({ ..m, show_completed: !m.show_completed, })
          } else {
            ctx.set(m)
          }
        SetTextSize(sz) => {
          let next_size = match sz {
            "13" => 13.0
            "17" => 17.0
            _ => 15.0
          }
          ctx.set({ ..m, text_size: next_size, })
        }
        CopySelectedNote =>
          match find_document(m.documents, m.document_id) {
            Some(doc) =>
              ctx
              .set(m)
              .run([
                @UiNative.copy_clipboard(format_note_for_clipboard(doc), on_done=fn(
                  res,
                ) {
                  ClipboardCopied(res)
                }),
                @UiNative.vibrate(style=Generic),
              ])
            None => ctx.set(m)
          }
        ClipboardCopied(_) =>
          ctx.set({ ..m, status_toast: "Copied note to clipboard", })
        ReaderMenuAction(act) =>
          match act {
            "toggle_pin" => {
              let next_docs : Array[TravelDoc] = []
              for d in m.documents {
                if d.id == m.document_id {
                  next_docs.push({ ..d, pinned: !d.pinned, })
                } else {
                  next_docs.push(d)
                }
              }
              ctx.set({ ..m, documents: next_docs, })
            }
            "close_doc" => {
              let next = { ..m, document_id: "", }
              ctx
              .set(next)
              .run_one(@UiNative.set_window_title(window_title_for(next)))
            }
            _ => ctx.set(m)
          }
      }
    },
    view=fn(ctx, m) {
      let selected_doc = find_document(m.documents, m.document_id)
      let panes : Array[@Ui.ViewNode[NotebookMsg, @Ui.NoEnv]] = []
      if m.show_sidebar {
        panes.push(render_sidebar(ctx, dispatch_ref, m))
        panes.push(@UiNative.divider(vertical=true, key="sidebar-divider"))
      }
      panes.push(render_queue_pane(ctx, dispatch_ref, seg_sig, m, selected_doc))
      panes.push(render_reader_pane(ctx, dispatch_ref, m, selected_doc))
      @UiNative.hstack(
        spacing=0.0,
        fill_cross=true,
        grow=true,
        surface=Window,
        key="notebook-root",
        testid="notebook-root",
        panes,
      )
    },
  )
}

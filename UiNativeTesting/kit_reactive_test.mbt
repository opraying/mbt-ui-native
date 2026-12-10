///|
/// Mounted `UiKitReactive` widget tests ported from Holt onto `UiNativeTesting`.

///|
fn kit_view_root(
  render : () -> @Ui.ViewNode[Unit, @Ui.NoEnv],
) -> @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "kit-root",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _ : Unit) { ctx.set(()) },
    view=fn(_, _) { render() },
  )
}

///|
fn kit_walk_texts(
  host : @UiNativeTesting.MockNativeHost,
  nid : Int32,
  out : Array[String],
) -> Unit {
  let t = host.text_of(nid)
  if !t.is_empty() {
    out.push(t)
  }
  for child in host.children_of(nid) {
    kit_walk_texts(host, child, out)
  }
}

///|
fn kit_host_has_text(
  host : @UiNativeTesting.MockNativeHost,
  target : String,
) -> Bool {
  let texts : Array[String] = []
  kit_walk_texts(host, host.root_id(), texts)
  texts.contains(target)
}

///|
test "lazy_grid component mounts only windowed cells for 500 items" {
  let items : Array[Int32] = []
  for i in 0..<500 {
    items.push(i)
  }
  let scroll_sig = @Reactive.Signal::new(0.0)
  let cfg = @UiKitReactive.LazyGridConfig::new(
    columns=4,
    col_spacing=8.0,
    row_spacing=8.0,
    cell_height=60.0,
    overscan=60.0,
  )
  let comp = kit_view_root(fn() {
    @UiKitReactive.lazy_grid(
      fn() { items },
      render=fn(n, _idx) { @UiNative.label("Item \{n}") },
      config=cfg,
      viewport_width=fn() { 440.0 },
      viewport_height=fn() { 200.0 },
      scroll_offset=Some(scroll_sig),
      id="test-lg",
    )
  })
  let (host, root) = @UiNativeTesting.mount_root(comp, ())
  assert_true(host.created_count() > 10 && host.created_count() < 120)
  root.dispose()
}

///|
test "number_roller mounts keyed digit reels and updates translate-y on value change" {
  let sig = @Reactive.Signal::new(128)
  let comp = kit_view_root(fn() {
    @UiKitReactive.number_roller(sig, prefix="$", id="demo-roller")
  })
  let (host, root) = @UiNativeTesting.mount_root(comp, ())
  let _ = host
  let mut saw_translate_224 = false
  for cls in root.class_lists() {
    if cls.contains("-translate-y-[224px]") {
      saw_translate_224 = true
    }
  }
  assert_true(saw_translate_224)
  ignore(sig.set(129))
  let mut saw_translate_252 = false
  for cls in root.class_lists() {
    if cls.contains("-translate-y-[252px]") {
      saw_translate_252 = true
    }
  }
  assert_true(saw_translate_252)
  root.dispose()
}

///|
test "emoji_picker & terminal_view mount, react, and dispose cleanly" {
  let picked : Ref[String] = { val: "", }
  let ran_cmd : Ref[String] = { val: "", }
  let cleared : Ref[Bool] = { val: false, }
  let selected_emoji = @Reactive.Signal::new("")
  let term_lines = @Reactive.Signal::new([
    @UiKitReactive.TerminalLine::new(
      "boot: ready",
      tone=@UiKitReactive.TerminalTone::Info,
    ),
    @UiKitReactive.TerminalLine::new(
      "tests: 12/12 passed",
      tone=@UiKitReactive.TerminalTone::Success,
    ),
    @UiKitReactive.TerminalLine::new(
      "cache: cold",
      tone=@UiKitReactive.TerminalTone::Warn,
    ),
    @UiKitReactive.TerminalLine::new(
      "stderr: sample",
      tone=@UiKitReactive.TerminalTone::Error,
    ),
    @UiKitReactive.TerminalLine::new(
      "pid: 4096",
      tone=@UiKitReactive.TerminalTone::Dim,
    ),
  ])

  let comp = kit_view_root(fn() {
    @UiNative.vstack([
      @UiKitReactive.emoji_picker(
        selected=Some(selected_emoji),
        on_select=Some(fn(g) { picked.val = g }),
        id="t-emoji",
      ),
      @UiKitReactive.terminal_view(
        term_lines,
        title="Holt Shell",
        on_command=Some(fn(c) { ran_cmd.val = c }),
        on_clear=Some(fn() { cleared.val = true }),
        id="t-term",
      ),
    ])
  })
  let (host, root) = @UiNativeTesting.mount_root(comp, ())

  assert_true(kit_host_has_text(host, "Smileys"))
  assert_true(kit_host_has_text(host, "Gestures"))
  assert_true(kit_host_has_text(host, "Objects"))
  assert_true(kit_host_has_text(host, "Symbols"))
  assert_true(kit_host_has_text(host, "Recent"))
  assert_true(kit_host_has_text(host, "Holt Shell"))
  assert_true(kit_host_has_text(host, "5 lines"))
  assert_true(kit_host_has_text(host, "boot: ready"))
  assert_true(kit_host_has_text(host, "tests: 12/12 passed"))
  assert_true(kit_host_has_text(host, "Clear"))
  assert_true(kit_host_has_text(host, "Run"))

  ignore(
    term_lines.set(
      @UiKitReactive.append_terminal_line(
        term_lines.peek(),
        @UiKitReactive.TerminalLine::new(
          "$ status",
          tone=@UiKitReactive.TerminalTone::Info,
        ),
      ),
    ),
  )
  assert_true(kit_host_has_text(host, "6 lines"))
  assert_true(kit_host_has_text(host, "$ status"))

  ignore(term_lines.set([]))
  assert_true(kit_host_has_text(host, "0 lines"))
  assert_true(kit_host_has_text(host, "Buffer cleared. Enter a command below."))

  root.dispose()
}

///|
test "10 styled core components mount, react, and dispose cleanly on native+js" {
  let sheet_open = @Reactive.Signal::new(false)
  let alert_open = @Reactive.Signal::new(false)
  let pw = @Reactive.Signal::new("hunter2")
  let num = @Reactive.Signal::new(10.0)
  let col_open = @Reactive.Signal::new(false)
  let slide_idx = @Reactive.Signal::new(0)
  let menu_active = @Reactive.Signal::new("")
  let stack = @UiKitReactive.OverlayStackController::new()

  let comp = kit_view_root(fn() {
    @UiNative.vstack([
      @UiKitReactive.sheet_panel(
        sheet_open,
        title="Inspector Sheet",
        side=@UiKitReactive.SheetSide::Right,
        stack=Some(stack),
        body=fn() { @UiNative.label("sheet-body-marker") },
        id="t-sheet",
      ),
      @UiKitReactive.alert_dialog(
        alert_open,
        title="Delete workspace?",
        description="This action cannot be undone.",
        confirm_label="Delete",
        cancel_label="Keep",
        destructive=true,
        stack=Some(stack),
        id="t-alert",
      ),
      @UiKitReactive.secure_field(pw, label="Password", id="t-sec"),
      @UiKitReactive.number_input(
        num,
        min=Some(0.0),
        max=Some(100.0),
        step=5.0,
        label="Concurrency",
        id="t-num",
      ),
      @UiKitReactive.collapsible(
        "Advanced Options",
        col_open,
        fn() { @UiNative.label("collapsible-body-marker") },
        subtitle="3 settings",
        id="t-col",
      ),
      @UiKitReactive.carousel(
        [
          fn() { @UiNative.label("slide-zero-marker") },
          fn() { @UiNative.label("slide-one-marker") },
          fn() { @UiNative.label("slide-two-marker") },
        ],
        slide_idx,
        looping=true,
        show_dots=true,
        id="t-car",
      ),
      @UiKitReactive.avatar_group(
        [
          @UiKitReactive.AvatarItem::new("AL"),
          @UiKitReactive.AvatarItem::new("BK"),
          @UiKitReactive.AvatarItem::new("CM"),
          @UiKitReactive.AvatarItem::new("DN"),
          @UiKitReactive.AvatarItem::new("EV"),
        ],
        max_visible=3,
        id="t-avg",
      ),
      @UiKitReactive.link_view(
        "Documentation",
        href="https://holt.dev",
        kind=@UiKitReactive.LinkKind::External,
        id="t-link-ext",
      ),
      @UiKitReactive.link_view("Disabled Link", disabled=true, id="t-link-dis"),
      @UiKitReactive.aspect_ratio_box(
        ratio=@UiKitReactive.AspectRatio::Ratio16x9,
        width=160.0,
        children=[@UiNative.label("16:9 media")],
        id="t-ar",
      ),
      @UiKitReactive.menubar(
        [
          @UiKitReactive.MenubarMenu::new("file", "File", [
            @UiKitReactive.menu_item("new", "New Window", shortcut="Cmd+N"),
            @UiKitReactive.menu_separator(),
            @UiKitReactive.menu_item("quit", "Quit", shortcut="Cmd+Q"),
          ]),
          @UiKitReactive.MenubarMenu::new("edit", "Edit", [
            @UiKitReactive.menu_item("copy", "Copy", shortcut="Cmd+C"),
          ]),
        ],
        active_menu=Some(menu_active),
        id="t-mb",
      ),
    ])
  })
  let (host, root) = @UiNativeTesting.mount_root(comp, ())

  assert_true(kit_host_has_text(host, "Password"))
  assert_true(kit_host_has_text(host, "Show"))
  assert_true(kit_host_has_text(host, "Concurrency"))
  assert_true(kit_host_has_text(host, "Advanced Options"))
  assert_false(kit_host_has_text(host, "collapsible-body-marker"))
  assert_true(kit_host_has_text(host, "slide-zero-marker"))
  assert_false(kit_host_has_text(host, "slide-one-marker"))
  assert_true(kit_host_has_text(host, "+2"))
  assert_true(kit_host_has_text(host, "Documentation ↗"))
  assert_true(kit_host_has_text(host, "16:9 media"))
  assert_true(kit_host_has_text(host, "File"))
  assert_true(kit_host_has_text(host, "Edit"))
  assert_false(kit_host_has_text(host, "sheet-body-marker"))
  assert_false(kit_host_has_text(host, "Delete workspace?"))

  ignore(col_open.set(true))
  assert_true(kit_host_has_text(host, "collapsible-body-marker"))
  ignore(col_open.set(false))
  assert_false(kit_host_has_text(host, "collapsible-body-marker"))

  ignore(slide_idx.set(1))
  assert_true(kit_host_has_text(host, "slide-one-marker"))
  assert_false(kit_host_has_text(host, "slide-zero-marker"))

  ignore(sheet_open.set(true))
  assert_true(kit_host_has_text(host, "sheet-body-marker"))
  assert_true(stack.is_top("t-sheet"))
  assert_true(stack.handle_escape())
  assert_false(sheet_open.peek())
  assert_false(kit_host_has_text(host, "sheet-body-marker"))

  ignore(alert_open.set(true))
  assert_true(kit_host_has_text(host, "Delete workspace?"))
  assert_true(stack.is_top("t-alert"))
  assert_true(stack.handle_escape())
  assert_false(alert_open.peek())
  assert_false(kit_host_has_text(host, "Delete workspace?"))

  ignore(menu_active.set("file"))
  assert_true(kit_host_has_text(host, "New Window"))
  ignore(menu_active.set(""))

  root.dispose()
}

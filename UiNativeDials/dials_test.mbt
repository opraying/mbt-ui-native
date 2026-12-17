///|
fn fixture() -> (@dials.DialStore, @dials.DialHandle) {
  let store = @dials.DialStore::new()
  let h = store.register(
    @dials.panel("scene", "Scene", [
      @dials.toggle("paused", false),
      @dials.slider("speed", 1.0, min=0.0, max=4.0, step=0.05),
      @dials.select("ink", "amber", [("amber", "Amber"), ("mono", "Mono")]),
      @dials.choice("matrix", "bayer4", [
        "bayer2", "bayer4", "bayer8", "blue-noise", "halftone",
      ]),
      @dials.color("tint", "#ffcc00"),
      @dials.text("copy", "Hello"),
      @dials.folder("flock", [
        @dials.slider("separation", 0.05, min=0.0, max=0.4, step=0.001),
      ]),
      @dials.action("respawn"),
    ]),
  )
  (store, h)
}

///|
fn node(host : @HostTesting.MockNativeHost, id : String) -> Int32 {
  match host.node_by_testid(id) {
    Some(n) => n
    None => abort("missing node \{id}")
  }
}

///|
test "rows render and native controls write through to the store" {
  let (store, h) = fixture()
  let (host, root) = @UiNativeTesting.mount_root(
    @UiNativeDials.dials_panel(),
    @UiNativeDials.DialsProps::new(
      @UiNativeDials.DialsSource::from_store(store),
    ),
  )
  root.flush()
  assert_true(host.node_by_testid("dials-root") is Some(_))
  assert_eq(host.text_of(node(host, "dial:scene/speed:value")), "1.00")
  // slider
  host.change_num(node(host, "dial:scene/speed"), 2.5)
  root.flush()
  assert_eq(h.num("speed"), 2.5)
  assert_eq(host.text_of(node(host, "dial:scene/speed:value")), "2.50")
  assert_true(host.node_by_testid("dial:scene/speed:reset") is Some(_))
  // switch
  host.toggle_bool(node(host, "dial:scene/paused"), true)
  root.flush()
  assert_true(h.bool("paused"))
  // segmented (2 short options) and menu (5 options)
  host.select_item(node(host, "dial:scene/ink"), "mono")
  host.select_item(node(host, "dial:scene/matrix"), "halftone")
  root.flush()
  assert_eq(h.str("ink"), "mono")
  assert_eq(h.str("matrix"), "halftone")
  assert_eq(host.text_of(node(host, "dials-panel:scene:changed")), "4 changed")
  // per-control reset
  host.click(node(host, "dial:scene/speed:reset"))
  root.flush()
  assert_eq(h.num("speed"), 1.0)
  // action
  let mut fired = 0
  let _ = h.on_action("respawn", fn() { fired += 1 })
  host.click(node(host, "dial:scene/respawn"))
  root.flush()
  assert_eq(fired, 1)
  root.dispose()
}

///|
test "click-to-edit value cell commits typed numbers and steps with arrows" {
  let (store, h) = fixture()
  let (host, root) = @UiNativeTesting.mount_root(
    @UiNativeDials.dials_panel(),
    @UiNativeDials.DialsProps::new(
      @UiNativeDials.DialsSource::from_store(store),
    ),
  )
  root.flush()
  host.click(node(host, "dial:scene/speed:value"))
  root.flush()
  let field = node(host, "dial:scene/speed:edit")
  host.edit_text(field, "3.333")
  root.flush()
  root.send(CommitEdit)
  root.flush()
  assert_eq(h.num("speed"), 3.35)
  assert_true(host.node_by_testid("dial:scene/speed:edit") is None)
  // arrows step by one slider step while editing
  host.click(node(host, "dial:scene/speed:value"))
  root.flush()
  root.send(EditKey("ArrowUp"))
  root.flush()
  assert_eq(h.num("speed"), 3.4)
  root.send(EditKey("PageDown"))
  root.flush()
  assert_eq(h.num("speed"), 2.9)
  root.send(EditKey("Escape"))
  root.flush()
  assert_true(host.node_by_testid("dial:scene/speed:edit") is None)
  // invalid input surfaces a notice instead of writing
  host.click(node(host, "dial:scene/speed:value"))
  root.flush()
  host.edit_text(node(host, "dial:scene/speed:edit"), "fast")
  root.send(CommitEdit)
  root.flush()
  assert_eq(h.num("speed"), 2.9)
  assert_true(host.node_by_testid("dials-notice") is Some(_))
  root.dispose()
}

///|
test "external store changes, search, folders, and remote badge re-render" {
  let (store, h) = fixture()
  let (host, root) = @UiNativeTesting.mount_root(
    @UiNativeDials.dials_panel(),
    @UiNativeDials.DialsProps::new(
      @UiNativeDials.DialsSource::from_store(store),
    ),
  )
  root.flush()
  // remote/app writes flow back into the view
  ignore(store.set_value("scene", "speed", Num(0.5), source=Remote("studio")))
  root.flush()
  assert_eq(host.text_of(node(host, "dial:scene/speed:value")), "0.50")
  assert_true(host.node_by_testid("dials-remote") is None)
  let release = store.add_remote_watcher()
  root.flush()
  assert_true(host.node_by_testid("dials-remote") is Some(_))
  release()
  // folders collapse
  assert_true(host.node_by_testid("dial:scene/flock.separation") is Some(_))
  host.click(node(host, "dial:scene/flock:fold"))
  root.flush()
  assert_true(host.node_by_testid("dial:scene/flock.separation") is None)
  // search force-opens folders and filters rows
  host.edit_text(node(host, "dials-search"), "separ")
  root.flush()
  assert_true(host.node_by_testid("dial:scene/flock.separation") is Some(_))
  assert_true(host.node_by_testid("dial:scene/speed") is None)
  host.edit_text(node(host, "dials-search"), "")
  root.flush()
  assert_true(host.node_by_testid("dial:scene/speed") is Some(_))
  // panels can be collapsed as a whole
  host.click(node(host, "dials-panel:scene:fold"))
  root.flush()
  assert_true(host.node_by_testid("dial:scene/speed") is None)
  ignore(h)
  root.dispose()
}

///|
test "panel menu: undo, presets, and copy as MoonBit" {
  let (store, h) = fixture()
  let (host, root) = @UiNativeTesting.mount_root(
    @UiNativeDials.dials_panel(),
    @UiNativeDials.DialsProps::new(
      @UiNativeDials.DialsSource::from_store(store),
    ),
  )
  root.flush()
  let menu = node(host, "dials-panel:scene:menu")
  host.change_num(node(host, "dial:scene/speed"), 2.0)
  root.flush()
  host.select_item(menu, "save-preset")
  root.flush()
  assert_eq(store.preset_names("scene"), ["Preset 1"])
  host.select_item(node(host, "dials-panel:scene:menu"), "reset")
  root.flush()
  assert_eq(h.num("speed"), 1.0)
  host.select_item(node(host, "dials-panel:scene:menu"), "apply:Preset 1")
  root.flush()
  assert_eq(h.num("speed"), 2.0)
  host.select_item(node(host, "dials-panel:scene:menu"), "undo")
  root.flush()
  assert_eq(h.num("speed"), 1.0)
  host.select_item(node(host, "dials-panel:scene:menu"), "copy-mbt")
  root.flush()
  assert_true(
    host.clipboard_text().contains("@dials.panel(\"scene\", \"Scene\""),
  )
  root.dispose()
}

///|
test "panel_ids filters and orders panels; empty state" {
  let store = @dials.DialStore::new()
  let (host, root) = @UiNativeTesting.mount_root(
    @UiNativeDials.dials_panel(),
    @UiNativeDials.DialsProps::new(
      @UiNativeDials.DialsSource::from_store(store),
    ),
  )
  root.flush()
  assert_true(host.node_by_testid("dials-empty") is Some(_))
  let _ = store.register(@dials.panel("a", "A", [@dials.toggle("x", true)]))
  let _ = store.register(@dials.panel("b", "B", [@dials.toggle("y", true)]))
  root.flush()
  assert_true(host.node_by_testid("dials-empty") is None)
  assert_true(host.node_by_testid("dial:a/x") is Some(_))
  root.dispose()
  let (host2, root2) = @UiNativeTesting.mount_root(
    @UiNativeDials.dials_panel(),
    @UiNativeDials.DialsProps::new(
      @UiNativeDials.DialsSource::from_store(store),
      panel_ids=["b"],
    ),
  )
  root2.flush()
  assert_true(host2.node_by_testid("dial:a/x") is None)
  assert_true(host2.node_by_testid("dial:b/y") is Some(_))
  root2.dispose()
}

///|
test "parse_dial_input and use_segmented" {
  let s = @dials.slider("v", 1.0, min=0.0, max=2.0, step=0.1)
  assert_eq(@UiNativeDials.parse_dial_input(s, " 1.5 "), Ok(Num(1.5)))
  assert_true(@UiNativeDials.parse_dial_input(s, "abc") is Err(_))
  let c = @dials.color("c", "#000000")
  assert_eq(@UiNativeDials.parse_dial_input(c, "ff00ff"), Ok(StrVal("#ff00ff")))
  let few = @dials.choice("a", "x", ["x", "y"])
  let long = @dials.choice("b", "x", ["x", "y", "z", "w", "v"])
  guard (few.kind, long.kind) is (Select(fo), Select(lo)) else { fail("kinds") }
  assert_true(@UiNativeDials.use_segmented(few, fo))
  assert_false(@UiNativeDials.use_segmented(long, lo))
}

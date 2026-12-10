///|
test "UiKitHostRegistry mounts kit:Button and kit:Switch onto UiHostSession and emits events" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=480.0,
    viewport_h=320.0,
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  let reg = @UiKitHost.UiKitHostRegistry::new(session)

  assert_true(@UiKitHost.UiKitHostRegistry::supported_tags().contains("kit:Button"))
  assert_true(
    reg.create("kit:NonExistent") is Err(@UiKitHost.KitHostError::UnknownTag(_)),
  )

  let btn_id = reg.create("kit:Button").unwrap()
  assert_true(reg.is_component(btn_id))
  ignore(reg.set_prop(btn_id, "label", Str("Save")))
  ignore(reg.set_prop(btn_id, "testid", Str("kh-btn")))
  session.insert_before(session.root_id(), btn_id)

  let sw_id = reg.create("kit:Switch").unwrap()
  ignore(reg.set_prop(sw_id, "label", Str("Auto Save")))
  ignore(reg.set_prop(sw_id, "checked", Bool(false)))
  ignore(reg.set_prop(sw_id, "testid", Str("kh-sw")))
  session.insert_before(session.root_id(), sw_id)
  session.flush()

  let btn_nid = mock.node_by_testid("kh-btn").unwrap()
  mock.click(btn_nid)
  let ev1 = reg.drain_events()
  assert_eq(ev1, [{ node: btn_id, name: "press", args: [], }])

  let sw_nid = mock.node_by_testid("kh-sw").unwrap()
  mock.click(sw_nid)
  let ev2 = reg.drain_events()
  assert_eq(ev2, [{ node: sw_id, name: "change", args: [Bool(true)], }])

  reg.dispose()
  session.dispose()
}

///|
test "UiKitHostRegistry handles commands, component_specs, and slot child persistence" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=640.0,
    viewport_h=480.0,
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  let reg = @UiKitHost.UiKitHostRegistry::new(session)

  let sel_id = reg.create("kit:Select").unwrap()
  ignore(
    reg.set_prop(
      sel_id,
      "options",
      Str("[[\"a\",\"Alpha\"],[\"b\",\"Beta\"]]"),
    ),
  )
  ignore(reg.set_prop(sel_id, "value", Str("a")))
  session.insert_before(session.root_id(), sel_id)
  ignore(reg.command(sel_id, "open", ""))
  assert_eq(reg.command(sel_id, "select", "b"), Ok("b"))
  let specs_json = reg.command(sel_id, "component_specs", "").unwrap()
  assert_true(specs_json.contains("\"Button\""))

  let card_id = reg.create("kit:Card").unwrap()
  ignore(reg.set_prop(card_id, "title", Str("Profile")))
  session.insert_before(session.root_id(), card_id)

  let guest_lbl = session.create_node(Label)
  session.set_prop(guest_lbl, Text("Nested Child"))
  session.set_prop(guest_lbl, TestId("kh-slot-child"))
  ignore(reg.insert_child(card_id, guest_lbl, Some("body"), None))

  // Subsequent prop updates re-render kit:Card without detaching guest slot child.
  ignore(reg.set_prop(card_id, "title", Str("Updated Profile")))
  session.flush()
  assert_eq(session.node_testid_of(guest_lbl), Some("kh-slot-child"))
  let slot_parent = session.parent_of(guest_lbl).unwrap()
  assert_eq(session.parent_of(slot_parent), Some(card_id))

  ignore(reg.remove_child(card_id, guest_lbl))
  assert_eq(session.parent_of(guest_lbl), None)
  reg.destroy(card_id)
  assert_false(reg.is_component(card_id))

  reg.dispose()
  session.dispose()
}

///|
test "UiKitHostRegistry matches all 37 UiKitSpec catalog tags and Textarea alias" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=640.0,
    viewport_h=480.0,
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  let reg = @UiKitHost.UiKitHostRegistry::new(session)

  let specs = @UiKitSpec.all_component_specs()
  let supported = @UiKitHost.UiKitHostRegistry::supported_tags()
  assert_eq(specs.length(), 37)
  assert_eq(supported.length(), specs.length())
  for spec in specs {
    assert_true(supported.contains(spec.host_tag()))
    assert_true(reg.create(spec.host_tag()) is Ok(_))
  }
  // Legacy alias and Field smoke check
  assert_true(reg.create("kit:Textarea") is Ok(_))
  assert_true(reg.create("kit:Field") is Ok(_))
  session.flush()

  reg.dispose()
  session.dispose()
}

///|
test "UiKitHostRegistry bottom-up mount preserves parent class layout" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=720.0,
    viewport_h=480.0,
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  let reg = @UiKitHost.UiKitHostRegistry::new(session)

  let col = session.create_node(VStack)
  session.set_class(col, "p-4 gap-2")
  let lbl = session.create_node(Label)
  session.set_prop(lbl, Text("Hello"))
  let card = reg.create("kit:Card").unwrap()
  ignore(reg.set_prop(card, "title", Str("Card Title")))

  session.insert_before(col, lbl)
  session.insert_before(col, card)
  session.insert_before(session.root_id(), col)
  session.flush()

  let lbl_rect = session.frame_of_id(lbl).unwrap()
  let card_rect = session.frame_of_id(card).unwrap()
  assert_eq(lbl_rect.x, 16.0)
  assert_eq(lbl_rect.y, 16.0)
  assert_true(lbl_rect.w < 720.0)
  assert_eq(card_rect.x, 16.0)
  assert_true(card_rect.y >= lbl_rect.y + lbl_rect.h + 7.5)

  reg.dispose()
  session.dispose()
}

///|
test "UiKitHostRegistry kit:NavStack and kit:NavScreen manage screen stack, header chrome, and back events" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=720.0,
    viewport_h=480.0,
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  let reg = @UiKitHost.UiKitHostRegistry::new(session)

  let stack = reg.create("kit:NavStack").unwrap()
  ignore(reg.set_prop(stack, "testid", Str("ns")))
  session.insert_before(session.root_id(), stack)

  let s1 = reg.create("kit:NavScreen").unwrap()
  ignore(reg.set_prop(s1, "screen_key", Str("home")))
  ignore(reg.set_prop(s1, "title", Str("Library")))
  let l1 = session.create_node(Label)
  session.set_prop(l1, Text("Home Body"))
  ignore(reg.insert_child(s1, l1, None, None))
  ignore(reg.insert_child(stack, s1, None, None))

  let s2 = reg.create("kit:NavScreen").unwrap()
  ignore(reg.set_prop(s2, "screen_key", Str("detail")))
  ignore(reg.set_prop(s2, "title", Str("Inspector")))
  let l2 = session.create_node(Label)
  session.set_prop(l2, Text("Detail Body"))
  ignore(reg.insert_child(s2, l2, None, None))
  ignore(reg.insert_child(stack, s2, None, None))
  session.flush()

  let report1 = session.audit_layout_tree()
  assert_eq(report1.issue_count(), 0)
  assert_eq(mock.visuals_of(s1).unwrap().view.hidden, true)
  assert_eq(mock.visuals_of(s2).unwrap().view.hidden, false)
  let r2 = session.frame_of_id(l2).unwrap()
  assert_true(r2.w > 100.0 && r2.h > 0.0)

  let back_btn = mock.node_by_testid("ns-back").unwrap()
  mock.click(back_btn)
  assert_eq(reg.drain_events(), [{ node: stack, name: "back", args: [], }])

  assert_eq(reg.command(stack, "pop", ""), Ok(""))
  assert_eq(reg.command(stack, "pop_to_root", ""), Ok(""))
  let evs = reg.drain_events()
  assert_eq(
    evs,
    [
      { node: stack, name: "back", args: [], },
      { node: stack, name: "pop_to_root", args: [], },
    ],
  )

  ignore(reg.remove_child(stack, s2))
  session.flush()
  assert_true(mock.node_by_testid("ns-back") is None)
  assert_eq(mock.visuals_of(s1).unwrap().view.hidden, false)
  let report2 = session.audit_layout_tree()
  assert_eq(report2.issue_count(), 0)

  reg.dispose()
  session.dispose()
}

///|
test "UiKitHostRegistry kit:NavTabs switches panels on click/select and supports bottom bar placement" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=640.0,
    viewport_h=400.0,
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  let reg = @UiKitHost.UiKitHostRegistry::new(session)

  let tabs = reg.create("kit:NavTabs").unwrap()
  ignore(reg.set_prop(tabs, "testid", Str("nt")))
  ignore(
    reg.set_prop(
      tabs,
      "items",
      Str("[{\"value\":\"home\",\"label\":\"Home\"},{\"value\":\"settings\",\"label\":\"Settings\"}]"),
    ),
  )
  ignore(reg.set_prop(tabs, "active", Str("home")))
  ignore(reg.set_prop(tabs, "placement", Str("bottom")))
  session.insert_before(session.root_id(), tabs)

  let p_home = reg.create("kit:NavScreen").unwrap()
  ignore(reg.set_prop(p_home, "screen_key", Str("home")))
  let p_set = reg.create("kit:NavScreen").unwrap()
  ignore(reg.set_prop(p_set, "screen_key", Str("settings")))
  let l_set = session.create_node(Label)
  session.set_prop(l_set, Text("Settings Content"))
  ignore(reg.insert_child(p_set, l_set, None, None))
  ignore(reg.insert_child(tabs, p_home, None, None))
  ignore(reg.insert_child(tabs, p_set, None, None))
  session.flush()

  let bar_id = mock.node_by_testid("nt-bar").unwrap()
  let bar_host_id = session.parent_of(bar_id).unwrap()
  let bar_y = session.frame_of_id(bar_host_id).unwrap().y
  assert_true(bar_y > 200.0)

  let tab_set_btn = mock.node_by_testid("tabs-settings").unwrap()
  mock.click(tab_set_btn)
  session.flush()
  assert_eq(
    reg.drain_events(),
    [{ node: tabs, name: "change", args: [Str("settings")], }],
  )
  let l_set_r = session.frame_of_id(l_set).unwrap()
  assert_true(l_set_r.h > 0.0)

  assert_eq(reg.command(tabs, "select", "home"), Ok("home"))
  session.flush()
  assert_eq(session.audit_layout_tree().issue_count(), 0)

  reg.dispose()
  session.dispose()
}

///|
test "UiKitHostRegistry kit:NavSplit manages sidebar, main, trailing widths and toggle commands" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=960.0,
    viewport_h=540.0,
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  let reg = @UiKitHost.UiKitHostRegistry::new(session)

  let split = reg.create("kit:NavSplit").unwrap()
  ignore(reg.set_prop(split, "testid", Str("nsplit")))
  ignore(reg.set_prop(split, "sidebar_width", Num(240.0)))
  ignore(reg.set_prop(split, "trailing_width", Num(280.0)))
  session.insert_before(session.root_id(), split)

  let sb = session.create_node(Label)
  session.set_prop(sb, Text("Sidebar"))
  let main_lbl = session.create_node(Label)
  session.set_prop(main_lbl, Text("Main Content"))
  let tr_lbl = session.create_node(Label)
  session.set_prop(tr_lbl, Text("Inspector"))
  ignore(reg.insert_child(split, tr_lbl, Some("trailing"), None))
  ignore(reg.insert_child(split, main_lbl, None, None))
  ignore(reg.insert_child(split, sb, Some("sidebar"), None))
  session.flush()

  let sb_rect = session.frame_of_id(session.parent_of(sb).unwrap()).unwrap()
  let main_rect = session.frame_of_id(session.parent_of(main_lbl).unwrap()).unwrap()
  assert_eq(sb_rect.w, 240.0)
  assert_eq(main_rect.w, 720.0)
  assert_eq(session.audit_layout_tree().issue_count(), 0)

  assert_eq(reg.command(split, "toggle_trailing", ""), Ok("true"))
  session.flush()
  assert_eq(
    reg.drain_events(),
    [{ node: split, name: "trailing_open_change", args: [Bool(true)], }],
  )
  let tr_rect = session.frame_of_id(session.parent_of(tr_lbl).unwrap()).unwrap()
  let main_rect2 = session.frame_of_id(session.parent_of(main_lbl).unwrap()).unwrap()
  assert_eq(tr_rect.w, 280.0)
  assert_eq(main_rect2.w, 440.0)
  assert_eq(session.audit_layout_tree().issue_count(), 0)

  reg.dispose()
  session.dispose()
}

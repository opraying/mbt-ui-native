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
test "UiKitHostRegistry matches all 33 UiKitSpec catalog tags and Textarea alias" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=640.0,
    viewport_h=480.0,
  )
  let session = @UiHost.UiHostSession::new(mock.host_ops())
  let reg = @UiKitHost.UiKitHostRegistry::new(session)

  let specs = @UiKitSpec.all_component_specs()
  let supported = @UiKitHost.UiKitHostRegistry::supported_tags()
  assert_eq(specs.length(), 33)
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

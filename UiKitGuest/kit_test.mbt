///|
test "bare-name components mount through GuestUi onto the shared kernel" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=480.0,
    viewport_h=320.0,
  )
  let ui = @UiGuest.HostGuestUi::new(
    @UiHost.UiHostSession::new(mock.host_ops()),
  )
  let kit = @UiKitGuest.install(ui)
  let g : &@UiGuest.GuestUi = ui
  assert_true(@UiKitGuest.supported_tags().contains("Button"))
  assert_true(g.create("Nope") is Err({ code: BadArgs, .. }))
  // The retired kit: prefix has no alias.
  assert_true(g.create("kit:Button") is Err({ code: BadArgs, .. }))
  // Button: props, press event lifted to GuestEvent.
  let btn = g.create("Button").unwrap()
  ignore(g.set_prop(btn, "label", Str("Save")))
  ignore(g.set_prop(btn, "testid", Str("kit-btn")))
  ignore(g.insert_before(g.root(), btn, None))
  // Card: a guest label placed into the "body" slot survives prop re-renders.
  let card = g.create("Card").unwrap()
  ignore(g.set_prop(card, "title", Str("Profile")))
  ignore(g.insert_before(g.root(), card, None))
  let lbl = g.create("ui:label").unwrap()
  ignore(g.set_prop(lbl, "testid", Str("slot-child")))
  ignore(g.set_prop(lbl, "slot", Str("body")))
  ignore(g.insert_before(card, lbl, None))
  ignore(g.set_prop(card, "title", Str("Updated")))
  g.flush()
  let s = ui.session()
  assert_eq(s.parent_of(s.parent_of(lbl).unwrap()), Some(card))
  mock.click(mock.node_by_testid("kit-btn").unwrap())
  let evs = g.drain_events()
  assert_true(evs.length() == 1 && evs[0].node == btn && evs[0].name == "press")
  // Select: component command.
  let sel = g.create("Select").unwrap()
  ignore(
    g.set_prop(sel, "options", Str("[[\"a\",\"Alpha\"],[\"b\",\"Beta\"]]")),
  )
  ignore(g.insert_before(g.root(), sel, None))
  assert_true(g.command("select", Some(sel), "b") is Ok("b"))
  assert_true(g.destroy(card) is Ok(_))
  kit.dispose()
}

///|
test "kit command passes scalars as strings and rejects bytes" {
  let mock = @HostTesting.MockNativeHost::new(
    viewport_w=480.0,
    viewport_h=320.0,
  )
  let ui = @UiGuest.HostGuestUi::new(
    @UiHost.UiHostSession::new(mock.host_ops()),
  )
  let kit = @UiKitGuest.install(ui)
  let g : &@UiGuest.GuestUi = ui
  let sel = g.create("Select").unwrap()
  ignore(
    g.set_prop(sel, "options", Str("[[\"a\",\"Alpha\"],[\"b\",\"Beta\"]]")),
  )
  ignore(g.insert_before(g.root(), sel, None))
  assert_true(g.run_op("select", Some(sel), Str("a")) is Ok(Str("a")))
  assert_true(
    g.run_op("select", Some(sel), Bytes(b"\x01\x02"))
    is Err({ code: BadArgs, .. }),
  )
  kit.dispose()
}

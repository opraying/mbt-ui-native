///|
/// Press, drag through `points`, and release on the node with `tid`
/// (unified input stream, node-local coordinates).
fn drag_input(
  find : (String) -> Int32?,
  emit : (Int32, @UiHostCore.HostEvent) -> Unit,
  tid : String,
  points : Array[(Double, Double)],
) -> Unit {
  guard find(tid) is Some(id) else { abort("missing node \{tid}") }
  let mods : @UiHostCore.InputModifiers = {
    shift: false,
    control: false,
    alt: false,
    meta: false,
  }
  for i, p in points {
    let phase : @UiHostCore.PointerPhase = if i == 0 {
      Down
    } else if i == points.length() - 1 {
      Up
    } else {
      Move
    }
    emit(
      id,
      @UiHostCore.HostEvent::input(
        Pointer({
          phase,
          x: p.0,
          y: p.1,
          button: 0,
          pressed: phase != Up,
          clicks: 1,
          mods,
          time_ms: i.to_double() * 16.0,
        }),
      ),
    )
  }
}

///|
fn rich_fixture() -> (@dials.DialStore, @dials.DialHandle) {
  let store = @dials.DialStore::new()
  let h = store.register(
    @dials.panel("fx", "FX", [
      @dials.pad(
        "light",
        0.0,
        0.0,
        x_min=-1.0,
        x_max=1.0,
        y_min=-1.0,
        y_max=1.0,
      ),
      @dials.angle("rot", 90.0),
      @dials.seed("seed", value=7),
      @dials.progress("t", value=0.25, duration=2.0),
      @dials.range("band", 0.2, 0.8, min=0.0, max=1.0, step=0.01),
      @dials.vector(
        "scale",
        [1.0, 2.0, 3.0],
        min=0.0,
        max=10.0,
        step=0.01,
        linked=true,
      ),
      @dials.anchor("origin"),
      @dials.easing("ease"),
      @dials.spring("bounce", duration=0.5),
      @dials.monitor("fps", unit=" fps", decimals=0),
      @dials.image("tex", options=[("a.png", "A"), ("b.png", "B")]),
      @dials.path("curve", "M 0 100 C 30 0 70 0 100 100"),
      @dials.color(
        "fill",
        "linear-gradient(90deg, #ff0000 0%, #0000ff 100%)",
        gradient=true,
      ),
      @dials.color("p3", "oklch(0.7 0.1 200)"),
    ]),
  )
  (store, h)
}

///|
test "rich widgets render their editors" {
  let (store, _) = rich_fixture()
  let (host, root) = @UiNativeTesting.mount_root(
    @UiNativeDials.dials_panel(),
    @UiNativeDials.DialsProps::new(
      @UiNativeDials.DialsSource::from_store(store),
      max_height=4000.0,
    ),
  )
  root.flush()
  for
    id in [
      "dial:fx/light:pad", "dial:fx/rot:knob", "dial:fx/seed:roll", "dial:fx/t:play",
      "dial:fx/band:track", "dial:fx/scale:link", "dial:fx/origin:center", "dial:fx/ease:curve",
      "dial:fx/ease:preset", "dial:fx/bounce:curve", "dial:fx/fps:spark", "dial:fx/fps:readout",
      "dial:fx/tex:A", "dial:fx/tex:url", "dial:fx/curve:path", "dial:fx/curve:add",
      "dial:fx/fill:ramp", "dial:fx/fill:kind", "dial:fx/fill:stop-add", "dial:fx/fill:angle",
      "dial:fx/p3:format", "dials-panel:fx:speed",
    ] {
    assert_true(host.node_by_testid(id) is Some(_), msg="missing \{id}")
  }
  root.dispose()
}

///|
test "pad, knob and range drags write values with one undo step" {
  let (store, h) = rich_fixture()
  let (_, root) = @UiNativeTesting.mount_root(
    @UiNativeDials.dials_panel(),
    @UiNativeDials.DialsProps::new(
      @UiNativeDials.DialsSource::from_store(store),
      max_height=4000.0,
    ),
  )
  root.flush()
  // atomic pad write (drag update, then commit)
  root.send(DragStart("fx", "light", 0, []))
  root.send(SetNums("fx", [("light.x", 0.5), ("light.y", -0.5)], false))
  root.send(SetNums("fx", [("light.x", 0.6), ("light.y", -0.25)], true))
  root.flush()
  assert_eq(h.num("light.x"), 0.6)
  assert_eq(h.num("light.y"), -0.25)
  assert_true(store.undo("fx"))
  assert_eq(h.num("light.x"), 0.0)
  assert_eq(h.num("light.y"), 0.0)
  // pointer drag on the pad canvas (pan gesture)
  drag_input(
    fn(t) { root.session().find_node_by_testid(t) },
    fn(id, ev) { root.session().emit_node_event(id, ev) },
    "dial:fx/light:pad",
    [(10.0, 10.0), (40.0, 30.0), (40.0, 30.0)],
  )
  root.flush()
  // a drag near the top-left corner lands left of and above center (y up)
  assert_true(h.num("light.x") < 0.0, msg="x=\{h.num("light.x")}")
  assert_true(h.num("light.y") > 0.0, msg="y=\{h.num("light.y")}")
  assert_true(store.undo("fx"))
  assert_eq(h.num("light.x"), 0.0)
  root.dispose()
}

///|
test "angle knob wraps into signed and radian ranges" {
  let store = @dials.DialStore::new()
  let h = store.register(
    @dials.panel("a", "A", [
      @dials.slider("deg", 0.0, min=-180.0, max=180.0, step=1.0, widget="angle"),
      @dials.slider("rad", 0.0, min=-3.14, max=3.14, step=0.01, widget="angle"),
    ]),
  )
  let (host, root) = @UiNativeTesting.mount_root(
    @UiNativeDials.dials_panel(),
    @UiNativeDials.DialsProps::new(
      @UiNativeDials.DialsSource::from_store(store),
    ),
  )
  root.flush()
  // knob is 28px: a press left of center is 270° on the dial
  let find = fn(t) { root.session().find_node_by_testid(t) }
  let emit = fn(id, ev) { root.session().emit_node_event(id, ev) }
  drag_input(find, emit, "dial:a/deg:knob", [(2.0, 14.0), (2.0, 14.0)])
  root.flush()
  assert_eq(h.num("deg"), -90.0)
  drag_input(find, emit, "dial:a/rad:knob", [(26.0, 14.0), (26.0, 14.0)])
  root.flush()
  assert_eq(h.num("rad"), 1.57)
  assert_eq(host.text_of(node(host, "dial:a/rad:value")), "1.57 rad")
  root.dispose()
}

///|
test "seed, anchor, progress and linked vector controls" {
  let (store, h) = rich_fixture()
  let (host, root) = @UiNativeTesting.mount_root(
    @UiNativeDials.dials_panel(),
    @UiNativeDials.DialsProps::new(
      @UiNativeDials.DialsSource::from_store(store),
      max_height=4000.0,
    ),
  )
  root.flush()
  host.click(node(host, "dial:fx/seed:roll"))
  root.flush()
  assert_true(h.num("seed") != 7.0)
  host.click(node(host, "dial:fx/origin:top-left"))
  root.flush()
  assert_eq(h.str("origin"), "top-left")
  host.click(node(host, "dial:fx/t:play"))
  root.flush()
  assert_true(store.is_playing("fx", "t"))
  ignore(store.tick(0.5))
  root.flush()
  assert_eq(h.num("t"), 0.5)
  host.click(node(host, "dials-panel:fx:speed"))
  root.flush()
  assert_eq(store.time_scale(), 0.25)
  // linked vector: moving one axis scales the others
  host.change_num(node(host, "dial:fx/scale.x"), 2.0)
  root.flush()
  assert_eq(h.num("scale.y"), 4.0)
  assert_eq(h.num("scale.z"), 6.0)
  host.click(node(host, "dial:fx/scale:link"))
  root.flush()
  host.change_num(node(host, "dial:fx/scale.x"), 1.0)
  root.flush()
  assert_eq(h.num("scale.y"), 4.0)
  root.dispose()
}

///|
test "monitor sparkline follows samples and gradient stops edit the fill" {
  let (store, h) = rich_fixture()
  let (host, root) = @UiNativeTesting.mount_root(
    @UiNativeDials.dials_panel(),
    @UiNativeDials.DialsProps::new(
      @UiNativeDials.DialsSource::from_store(store),
      max_height=4000.0,
    ),
  )
  root.flush()
  ignore(store.push_sample("fx", "fps", 59.6))
  ignore(store.push_sample("fx", "fps", 61.2))
  root.flush()
  assert_eq(host.text_of(node(host, "dial:fx/fps:readout")), "61 fps")
  host.click(node(host, "dial:fx/fill:stop-add"))
  root.flush()
  match @dials.parse_css_gradient(h.str("fill")) {
    Some(g) => assert_eq(g.stops.length(), 3)
    None => fail("fill is no longer a gradient")
  }
  host.select_item(node(host, "dial:fx/fill:kind"), "radial")
  root.flush()
  assert_true(h.str("fill").has_prefix("radial-gradient("))
  host.select_item(node(host, "dial:fx/p3:format"), "hex")
  root.flush()
  assert_true(h.str("p3").has_prefix("#"))
  host.click(node(host, "dial:fx/curve:add"))
  root.flush()
  match @dials.parse_svg_path(h.str("curve")) {
    Some(p) => assert_eq(p.nodes.length(), 3)
    None => fail("bad path")
  }
  root.dispose()
}

///|
test "copy as MoonBit keeps monitors and widget attrs" {
  let (store, _) = rich_fixture()
  let panel = store.panels()[0]
  let src = panel.to_mbt()
  assert_true(src.contains("@dials.monitor(\"fps\""), msg=src)
  assert_true(src.contains(".with_attrs([(\"duration\", "), msg=src)
  assert_true(src.contains("gradient=true"), msg=src)
}

///|
extern "js" fn make_fake_dom_js() -> @JsRuntime.Any =
  #|() => {
  #|  function makeEl(tag) {
  #|    const attrs = new Map();
  #|    const listeners = new Map();
  #|    const classes = new Set();
  #|    const el = {
  #|      tagName: tag.toUpperCase(),
  #|      children: [],
  #|      parentNode: null,
  #|      textContent: "",
  #|      value: "",
  #|      valueAsNumber: 0,
  #|      checked: false,
  #|      disabled: false,
  #|      focused: false,
  #|      scrollLeft: 0,
  #|      scrollTop: 0,
  #|      style: {},
  #|      classList: {
  #|        add(c) { classes.add(c); el.className = [...classes].join(" "); },
  #|        remove(c) { classes.delete(c); el.className = [...classes].join(" "); },
  #|        contains(c) { return classes.has(c); },
  #|      },
  #|      className: "",
  #|      setAttribute(k, v) { attrs.set(k, String(v)); },
  #|      getAttribute(k) { return attrs.has(k) ? attrs.get(k) : null; },
  #|      removeAttribute(k) { attrs.delete(k); },
  #|      appendChild(child) {
  #|        if (child.parentNode) child.parentNode.removeChild(child);
  #|        child.parentNode = el;
  #|        el.children.push(child);
  #|        return child;
  #|      },
  #|      insertBefore(child, ref) {
  #|        if (child.parentNode) child.parentNode.removeChild(child);
  #|        const idx = el.children.indexOf(ref);
  #|        child.parentNode = el;
  #|        if (idx < 0) el.children.push(child);
  #|        else el.children.splice(idx, 0, child);
  #|        return child;
  #|      },
  #|      removeChild(child) {
  #|        const idx = el.children.indexOf(child);
  #|        if (idx >= 0) el.children.splice(idx, 1);
  #|        child.parentNode = null;
  #|        return child;
  #|      },
  #|      remove() {
  #|        if (el.parentNode) el.parentNode.removeChild(el);
  #|      },
  #|      contains(node) {
  #|        if (node === el) return true;
  #|        return el.children.some((c) => c.contains(node));
  #|      },
  #|      addEventListener(type, fn) {
  #|        if (!listeners.has(type)) listeners.set(type, new Set());
  #|        listeners.get(type).add(fn);
  #|      },
  #|      removeEventListener(type, fn) {
  #|        const s = listeners.get(type);
  #|        if (s) s.delete(fn);
  #|      },
  #|      dispatchEvent(ev) {
  #|        const s = listeners.get(ev.type);
  #|        if (s) { for (const fn of [...s]) fn(ev); }
  #|        return true;
  #|      },
  #|      focus() { el.focused = true; },
  #|      blur() { el.focused = false; },
  #|    };
  #|    return el;
  #|  }
  #|  const head = makeEl("head");
  #|  const body = makeEl("body");
  #|  const root = makeEl("div");
  #|  body.appendChild(root);
  #|  const docListeners = new Map();
  #|  const doc = {
  #|    head,
  #|    body,
  #|    documentElement: makeEl("html"),
  #|    title: "",
  #|    createElement(tag) { return makeEl(tag); },
  #|    getElementById(id) {
  #|      function find(node) {
  #|        if (node.getAttribute("id") === id) return node;
  #|        for (const c of node.children) {
  #|          const r = find(c);
  #|          if (r) return r;
  #|        }
  #|        return null;
  #|      }
  #|      return find(head) || find(body);
  #|    },
  #|    addEventListener(type, fn) {
  #|      if (!docListeners.has(type)) docListeners.set(type, new Set());
  #|      docListeners.get(type).add(fn);
  #|    },
  #|    removeEventListener(type, fn) {
  #|      const s = docListeners.get(type);
  #|      if (s) s.delete(fn);
  #|    },
  #|    dispatchEvent(ev) {
  #|      const s = docListeners.get(ev.type);
  #|      if (s) { for (const fn of [...s]) fn(ev); }
  #|      return true;
  #|    },
  #|  };
  #|  return { doc, root };
  #|}

///|
priv struct DemoModel {
  count : Int32
  query : String
  checked : Bool
  tab : String
  volume : Double
  pop_open : Bool
}

///|
priv enum DemoMsg {
  Inc
  SetQuery(String)
  SetChecked(Bool)
  SetTab(String)
  SetVolume(Double)
  TogglePop
  DismissPop
  SelectMenu(String)
  FocusSearch
  BlurSearch
}

///|
test "sf_symbol_to_glyph maps common symbols" {
  assert_eq(@UiNativeDom.sf_symbol_to_glyph("plus"), "+")
  assert_eq(@UiNativeDom.sf_symbol_to_glyph("magnifyingglass"), "⌕")
  assert_eq(@UiNativeDom.sf_symbol_to_glyph("checkmark"), "✓")
  assert_eq(@UiNativeDom.sf_symbol_to_glyph(""), "")
}

///|
test "DomNativeSurface mounts and interacts with UiNative widgets" {
  let env = make_fake_dom_js()
  let doc : @Dom.Document = @JsRuntime.from_any(env.get_prop("doc"))
  let container : @Dom.Element = @JsRuntime.from_any(env.get_prop("root"))
  let input_ref : @Ui.ElemRef[Unit] = @Ui.elem_ref("search_input")
  let comp : @Ui.UiComp[Unit, DemoModel, DemoMsg, @Ui.NoEnv] = @Ui.UiComp::make(
    "DemoWebApp",
    init=fn(ctx) {
      ctx
      .set({
        count: 0,
        query: "",
        checked: false,
        tab: "all",
        volume: 0.5,
        pop_open: false,
      })
      .run_one(@UiNative.set_window_title("Demo Web Title"))
    },
    update=fn(ctx, msg) {
      let model = ctx.model()
      match msg {
        Inc => ctx.set({ ..model, count: model.count + 1, })
        SetQuery(q) => ctx.set({ ..model, query: q, })
        SetChecked(b) => ctx.set({ ..model, checked: b, })
        SetTab(t) => ctx.set({ ..model, tab: t, })
        SetVolume(v) => ctx.set({ ..model, volume: v, })
        TogglePop => ctx.set({ ..model, pop_open: !model.pop_open, })
        DismissPop => ctx.set({ ..model, pop_open: false, })
        SelectMenu(id) => ctx.set({ ..model, tab: id, })
        FocusSearch => ctx.set(model).run_one(@UiNative.focus(input_ref))
        BlurSearch => ctx.set(model).run_one(@UiNative.blur(input_ref))
      }
    },
    view=fn(_ctx, model) {
      @UiNative.vstack(
        spacing=8.0,
        padding=@UiNative.Insets::all(12.0),
        surface=@UiNative.SurfaceToken::Window,
        [
          @UiNative.hstack(spacing=6.0, [
            @UiNative.icon("sparkles", testid="ic"),
            @UiNative.label("Count: \{model.count}", testid="lbl"),
            @UiNative.spacer(),
            @UiNative.button(
              "Increment",
              on_press=Inc,
              variant="accent",
              testid="btn",
            ),
          ]),
          @UiNative.divider(),
          @UiNative.search_field(
            value=model.query,
            on_edit=fn(s) { SetQuery(s) },
            placeholder="Filter...",
            ref_=input_ref,
            testid="search",
          ),
          @UiNative.checkbox(
            "Enabled",
            checked=model.checked,
            on_change=fn(b) { SetChecked(b) },
            testid="chk",
          ),
          @UiNative.switch(
            checked=model.checked,
            on_change=fn(b) { SetChecked(b) },
            title="Live",
            testid="sw",
          ),
          @UiNative.segmented(
            [("all", "All"), ("open", "Open")],
            selected=model.tab,
            on_change=fn(t) { SetTab(t) },
            testid="seg",
          ),
          @UiNative.menu_button(
            "Actions",
            [("a", "Alpha"), ("b", "Beta")],
            on_select=fn(id) { SelectMenu(id) },
            testid="menu",
          ),
          @UiNative.slider(
            value=model.volume,
            on_change=fn(v) { SetVolume(v) },
            min=0.0,
            max=1.0,
            testid="slider",
          ),
          @UiNative.progress(value=model.volume, testid="prog"),
          @UiNative.popover(
            open=model.pop_open,
            on_toggle=TogglePop,
            on_dismiss=DismissPop,
            title="Info",
            testid="pop",
            [@UiNative.paragraph("Hello popover")],
          ),
          @UiNative.zstack([
            @UiNative.scroll([
              @UiNative.row_button(on_press=Inc, selected=model.checked, [
                @UiNative.label("Row item"),
              ]),
            ]),
          ]),
        ],
      )
    },
  )
  let (surface, mounted) = @UiNativeDom.mount(doc, container, comp, ())
  assert_eq(doc.title(), "Demo Web Title")
  // Verify button click increments count and updates label text.
  let btn_id = surface.node_by_testid("btn").unwrap()
  let btn_el = surface.element_of(btn_id).unwrap()
  let ev_click = @JsRuntime.from_entries([("type", @JsRuntime.any("click"))])
  ignore(btn_el.as_any().call("dispatchEvent", [ev_click]))
  assert_eq(mounted.model().count, 1)
  let lbl_id = surface.node_by_testid("lbl").unwrap()
  let lbl_el = surface.element_of(lbl_id).unwrap()
  assert_eq(lbl_el.as_any().get_prop("textContent").to_string(), "Count: 1")
  // Verify search field edit updates model & focus/blur host effects work.
  let search_id = surface.node_by_testid("search").unwrap()
  let search_el = surface.element_of(search_id).unwrap()
  search_el.as_any().set_prop("value", @JsRuntime.any("gtk4"))
  let ev_input = @JsRuntime.from_entries([("type", @JsRuntime.any("input"))])
  ignore(search_el.as_any().call("dispatchEvent", [ev_input]))
  assert_eq(mounted.model().query, "gtk4")
  mounted.send(FocusSearch)
  assert_eq(@JsRuntime.from_any(search_el.as_any().get_prop("focused")), true)
  mounted.send(BlurSearch)
  assert_eq(@JsRuntime.from_any(search_el.as_any().get_prop("focused")), false)
  // Verify checkbox change updates model.
  let chk_id = surface.node_by_testid("chk").unwrap()
  let chk_lbl = surface.element_of(chk_id).unwrap()
  let chk_inp = chk_lbl.as_any().get_prop("children").get_index(0)
  chk_inp.set_prop("checked", @JsRuntime.any(true))
  let ev_change = @JsRuntime.from_entries([("type", @JsRuntime.any("change"))])
  ignore(chk_inp.call("dispatchEvent", [ev_change]))
  assert_eq(mounted.model().checked, true)
  // Verify slider input updates volume.
  let slider_id = surface.node_by_testid("slider").unwrap()
  let slider_el = surface.element_of(slider_id).unwrap()
  slider_el.as_any().set_prop("valueAsNumber", @JsRuntime.any(0.75))
  ignore(slider_el.as_any().call("dispatchEvent", [ev_input]))
  assert_eq(mounted.model().volume, 0.75)
  // Verify segmented click updates tab.
  let seg_id = surface.node_by_testid("seg").unwrap()
  let seg_el = surface.element_of(seg_id).unwrap()
  let open_btn = seg_el.as_any().get_prop("children").get_index(1)
  ignore(open_btn.call("dispatchEvent", [ev_click]))
  assert_eq(mounted.model().tab, "open")
  // Verify popover toggle & Escape dismiss.
  let pop_id = surface.node_by_testid("pop").unwrap()
  let pop_wrap = surface.element_of(pop_id).unwrap()
  let pop_trigger = pop_wrap.as_any().get_prop("children").get_index(0)
  ignore(pop_trigger.call("dispatchEvent", [ev_click]))
  assert_eq(mounted.model().pop_open, true)
  let ev_esc = @JsRuntime.from_entries([
    ("type", @JsRuntime.any("keydown")),
    ("key", @JsRuntime.any("Escape")),
  ])
  ignore(doc.as_any().call("dispatchEvent", [ev_esc]))
  assert_eq(mounted.model().pop_open, false)
  // Clean teardown.
  mounted.dispose()
  surface.close()
  assert_eq(surface.node_by_testid("btn"), None)
}

///|
priv struct V2Model {
  scroll_x : Double
  scroll_y : Double
}

///|
priv enum V2Msg {
  Scrolled(Double, Double)
}

///|
test "DomNativeSurface supports Grid tracks, MaxWidth/Justify/Wrap, and Scroll events" {
  let env = make_fake_dom_js()
  let doc : @Dom.Document = @JsRuntime.from_any(env.get_prop("doc"))
  let container : @Dom.Element = @JsRuntime.from_any(env.get_prop("root"))
  let comp : @Ui.UiComp[Unit, V2Model, V2Msg, @Ui.NoEnv] = @Ui.UiComp::make(
    "V2LayoutWebApp",
    init=fn(ctx) { ctx.set({ scroll_x: 0.0, scroll_y: 0.0, }) },
    update=fn(ctx, msg) {
      match msg {
        Scrolled(x, y) => ctx.set({ scroll_x: x, scroll_y: y, })
      }
    },
    view=fn(_ctx, _model) {
      @UiNative.vstack(
        padding=@UiNative.Insets::all(10.0),
        max_width=960.0,
        max_height=720.0,
        justify=@UiNative.Justify::SpaceBetween,
        titlebar_safe_area=true,
        testid="outer",
        [
          @UiNative.hstack(
            justify=@UiNative.Justify::SpaceEvenly,
            wrap=@UiNative.WrapMode::Wrap,
            flex_grow=2.0,
            flex_shrink=0.5,
            testid="toolbar",
            [@UiNative.label("One"), @UiNative.label("Two")],
          ),
          @UiNative.grid(
            columns=[
              @UiNative.GridTrack::Px(120.0),
              @UiNative.GridTrack::Fr(1.0),
              @UiNative.GridTrack::Percent(25.0),
              @UiNative.GridTrack::Auto,
              @UiNative.GridTrack::MinMaxPxFr(180.0, 1.0),
            ],
            rows=[@UiNative.GridTrack::Auto, @UiNative.GridTrack::Fr(2.0)],
            row_gap=12.0,
            column_gap=16.0,
            testid="cards",
            [@UiNative.label("A"), @UiNative.label("B")],
          ),
          @UiNative.scroll(
            on_scroll=fn(x, y) { Scrolled(x, y) },
            testid="scroller",
            [@UiNative.label("Row 1"), @UiNative.label("Row 2")],
          ),
        ],
      )
    },
  )
  let (surface, mounted) = @UiNativeDom.mount(doc, container, comp, ())
  // Verify MaxWidth / MaxHeight / Justify / TitlebarSafeArea (0px on web).
  let outer_el = surface
    .element_of(surface.node_by_testid("outer").unwrap())
    .unwrap()
  let outer_style = outer_el.as_any().get_prop("style")
  assert_eq(outer_style.get_prop("maxWidth").to_string(), "960px")
  assert_eq(outer_style.get_prop("maxHeight").to_string(), "720px")
  assert_eq(outer_style.get_prop("justifyContent").to_string(), "space-between")
  assert_eq(outer_style.get_prop("padding").to_string(), "10px 10px 10px 10px")
  // Verify Justify / Wrap / FlexGrow / FlexShrink on HStack.
  let tb_el = surface
    .element_of(surface.node_by_testid("toolbar").unwrap())
    .unwrap()
  let tb_style = tb_el.as_any().get_prop("style")
  assert_eq(tb_style.get_prop("justifyContent").to_string(), "space-evenly")
  assert_eq(tb_style.get_prop("flexWrap").to_string(), "wrap")
  assert_eq(tb_style.get_prop("flexGrow").to_string(), "2")
  assert_eq(tb_style.get_prop("flexShrink").to_string(), "0.5")
  // Verify Grid display, template tracks, and row/column gaps.
  let grid_el = surface
    .element_of(surface.node_by_testid("cards").unwrap())
    .unwrap()
  let grid_style = grid_el.as_any().get_prop("style")
  assert_eq(grid_style.get_prop("display").to_string(), "grid")
  assert_eq(
    grid_style.get_prop("gridTemplateColumns").to_string(),
    "120px 1fr 25% auto minmax(180px, 1fr)",
  )
  assert_eq(grid_style.get_prop("gridTemplateRows").to_string(), "auto 2fr")
  assert_eq(grid_style.get_prop("rowGap").to_string(), "12px")
  assert_eq(grid_style.get_prop("columnGap").to_string(), "16px")
  // Verify Scroll event dispatches NativeEvent::Scroll(scrollLeft, scrollTop).
  let scroller_el = surface
    .element_of(surface.node_by_testid("scroller").unwrap())
    .unwrap()
  scroller_el.as_any().set_prop("scrollLeft", @JsRuntime.any(24.0))
  scroller_el.as_any().set_prop("scrollTop", @JsRuntime.any(180.0))
  let ev_scroll = @JsRuntime.from_entries([("type", @JsRuntime.any("scroll"))])
  ignore(scroller_el.as_any().call("dispatchEvent", [ev_scroll]))
  assert_eq(mounted.model().scroll_x, 24.0)
  assert_eq(mounted.model().scroll_y, 180.0)
  mounted.dispose()
  surface.close()
}

///|
test "DomNativeSurface apply_visuals renders per-side borders, shadow, typography, system chrome, and resets on blur" {
  let env = make_fake_dom_js()
  let doc : @Dom.Document = @JsRuntime.from_any(env.get_prop("doc"))
  let container : @Dom.Element = @JsRuntime.from_any(env.get_prop("root"))
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "DomVisualsReset",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _msg) { ctx.set(()) },
    view=fn(_ctx, _) {
      @UiNative.vstack(class="p-2 gap-2", testid="vroot", [
        @UiNative.box(
          class="border-b-2 border-red-500 shadow-md overflow-hidden italic underline bg-white",
          testid="vcard",
          [@UiNative.label("styled")],
        ),
        @UiNative.text_field(
          value="",
          on_edit=fn(_) { () },
          class="bg-white border border-slate-300 focus:text-blue-600 focus:border-green-500",
          testid="vinput",
        ),
        @UiKitSystem.button(
          "Native",
          on_press=fn() { () },
          tint=@UiNative.ColorToken::Blue,
          testid="vsys",
        ),
      ])
    },
  )
  let (surface, mounted) = @UiNativeDom.mount(doc, container, comp, ())

  // Verify single-side border-b uses real non-transparent red color, shadow, clips, italic, underline.
  let card_el = surface
    .element_of(surface.node_by_testid("vcard").unwrap())
    .unwrap()
  let card_style = card_el.as_any().get_prop("style")
  let bb = card_style.get_prop("borderBottom").to_string()
  assert_true(bb.contains("2px solid rgba(") && !bb.contains("transparent"))
  assert_eq(card_style.get_prop("borderTop").to_string(), "none")
  assert_true(!card_style.get_prop("boxShadow").to_string().is_empty())
  assert_eq(card_style.get_prop("overflow").to_string(), "hidden")
  assert_eq(card_style.get_prop("fontStyle").to_string(), "italic")
  assert_eq(card_style.get_prop("textDecoration").to_string(), "underline")

  // Focus input -> dynamic focus: color & border activate; blur -> cleanly reset.
  let inp_el = surface
    .element_of(surface.node_by_testid("vinput").unwrap())
    .unwrap()
  let inp_style = inp_el.as_any().get_prop("style")
  let base_color = inp_style.get_prop("color").to_string()
  let base_bt = inp_style.get_prop("borderTop").to_string()
  let ev_focus = @JsRuntime.from_entries([("type", @JsRuntime.any("focus"))])
  ignore(inp_el.as_any().call("dispatchEvent", [ev_focus]))
  assert_true(inp_style.get_prop("color").to_string() != base_color)
  assert_true(inp_style.get_prop("borderTop").to_string() != base_bt)
  let ev_blur = @JsRuntime.from_entries([("type", @JsRuntime.any("blur"))])
  ignore(inp_el.as_any().call("dispatchEvent", [ev_blur]))
  assert_eq(inp_style.get_prop("color").to_string(), base_color)
  assert_eq(inp_style.get_prop("borderTop").to_string(), base_bt)

  // System control suppresses styled background/border/radius/boxShadow and keeps OS chrome.
  let sys_el = surface
    .element_of(surface.node_by_testid("vsys").unwrap())
    .unwrap()
  let sys_style = sys_el.as_any().get_prop("style")
  assert_eq(sys_style.get_prop("appearance").to_string(), "auto")
  assert_eq(sys_style.get_prop("backgroundColor").to_string(), "")
  assert_eq(sys_style.get_prop("borderBottom").to_string(), "")
  assert_eq(sys_style.get_prop("borderRadius").to_string(), "")
  assert_eq(sys_style.get_prop("boxShadow").to_string(), "")

  mounted.dispose()
  surface.close()
}

///|
test "P0-3: DomNativeSurface applies Tailwind layout, resets on class removal, and wires hover via set_tracked_states" {
  let env = make_fake_dom_js()
  let doc : @Dom.Document = @JsRuntime.from_any(env.get_prop("doc"))
  let container : @Dom.Element = @JsRuntime.from_any(env.get_prop("root"))
  let comp : @Ui.UiComp[Unit, Bool, Bool, @Ui.NoEnv] = @Ui.UiComp::make(
    "DomTwLayoutHover",
    init=fn(ctx) { ctx.set(true) },
    update=fn(ctx, next) { ctx.set(next) },
    view=fn(_ctx, active) {
      @UiNative.vstack(
        width=120.0,
        class=if active { "flex flex-row p-4 gap-3" } else { "" },
        testid="tw-row",
        [
          @UiNative.box(
            class=if active { "grow bg-blue-500 hover:bg-red-500" } else { "" },
            testid="tw-item",
            [],
          ),
        ],
      )
    },
  )
  let (surface, mounted) = @UiNativeDom.mount(doc, container, comp, ())
  let row_el = surface
    .element_of(surface.node_by_testid("tw-row").unwrap())
    .unwrap()
  let row_style = row_el.as_any().get_prop("style")
  assert_eq(row_style.get_prop("display").to_string(), "flex")
  assert_eq(row_style.get_prop("flexDirection").to_string(), "row")
  assert_eq(row_style.get_prop("paddingTop").to_string(), "16px")
  assert_eq(row_style.get_prop("columnGap").to_string(), "12px")

  let item_el = surface
    .element_of(surface.node_by_testid("tw-item").unwrap())
    .unwrap()
  let item_style = item_el.as_any().get_prop("style")
  assert_eq(item_style.get_prop("flexGrow").to_string(), "1")
  let base_bg = item_style.get_prop("backgroundColor").to_string()
  let ev_enter = @JsRuntime.from_entries([
    ("type", @JsRuntime.any("pointerenter")),
  ])
  ignore(item_el.as_any().call("dispatchEvent", [ev_enter]))
  assert_true(item_style.get_prop("backgroundColor").to_string() != base_bg)
  let ev_leave = @JsRuntime.from_entries([
    ("type", @JsRuntime.any("pointerleave")),
  ])
  ignore(item_el.as_any().call("dispatchEvent", [ev_leave]))
  assert_eq(item_style.get_prop("backgroundColor").to_string(), base_bg)

  // Removing class resets layout styles cleanly while preserving explicit legacy props.
  mounted.send(false)
  mounted.flush()
  assert_eq(row_style.get_prop("paddingTop").to_string(), "")
  assert_eq(row_style.get_prop("width").to_string(), "120px")
  assert_eq(item_style.get_prop("flexGrow").to_string(), "")
  mounted.dispose()
  surface.close()
}

///|
test "DomNativeSurface preserves Scroll clipping, wires DeviceHub safe-area, and suppresses click on pointercancel/pan" {
  let env = make_fake_dom_js()
  let doc : @Dom.Document = @JsRuntime.from_any(env.get_prop("doc"))
  let container : @Dom.Element = @JsRuntime.from_any(env.get_prop("root"))
  let hub = @UiNative.DeviceHub::new()
  let presses = Ref(0)
  let cancel_vels : Array[(Double, Double)] = []
  let comp : @Ui.UiComp[Unit, Unit, String, @Ui.NoEnv] = @Ui.UiComp::make(
    "DomSprint1Invariants",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, msg) {
      if msg == "press" {
        presses.val += 1
      }
      ctx.set(())
    },
    view=fn(_ctx, _m) {
      @UiNative.vstack(class="pt-safe px-safe pb-safe", testid="dom-safe-box", [
        @UiNative.scroll(class="bg-white", testid="dom-scroll-styled", [
          @UiNative.pan(
            @UiNative.row_button(
              on_press="press",
              class="bg-gray-100 active:bg-blue-500",
              testid="dom-pan-row",
              [@UiNative.label("Row")],
            ),
            threshold=8.0,
            on_cancel=fn(g) {
              cancel_vels.push((g.vx, g.vy))
              "cancel"
            },
          ),
        ]),
        @UiNative.scroll(class="appearance-auto", testid="dom-scroll-sys", [
          @UiNative.label("System Scroll"),
        ]),
      ])
    },
  )
  let (surface, mounted) = @UiNativeDom.mount(
    doc,
    container,
    comp,
    (),
    device_hub=hub,
  )
  // 1. Scroll retains .uin-scroll clipping and never writes overflow: visible
  let styled_scroll = surface
    .element_of(surface.node_by_testid("dom-scroll-styled").unwrap())
    .unwrap()
  let sys_scroll = surface
    .element_of(surface.node_by_testid("dom-scroll-sys").unwrap())
    .unwrap()
  assert_true(
    styled_scroll
    .as_any()
    .get_prop("className")
    .to_string()
    .contains("uin-scroll"),
  )
  assert_true(
    sys_scroll.as_any().get_prop("className").to_string().contains("uin-scroll"),
  )
  assert_true(
    styled_scroll.as_any().get_prop("style").get_prop("overflow").to_string() !=
    "visible",
  )
  assert_true(
    sys_scroll.as_any().get_prop("style").get_prop("overflow").to_string() !=
    "visible",
  )

  // 2. DeviceHub safe-area updates CSS padding on pt-safe / px-safe / pb-safe
  let safe_el = surface
    .element_of(surface.node_by_testid("dom-safe-box").unwrap())
    .unwrap()
  let safe_style = safe_el.as_any().get_prop("style")
  hub.set_safe_area(
    @UiNative.Insets::make(top=47.0, right=12.0, bottom=34.0, left=16.0),
  )
  assert_eq(safe_style.get_prop("paddingTop").to_string(), "47px")
  assert_eq(safe_style.get_prop("paddingRight").to_string(), "12px")
  assert_eq(safe_style.get_prop("paddingBottom").to_string(), "34px")
  assert_eq(safe_style.get_prop("paddingLeft").to_string(), "16px")

  // 3. Pan + pointercancel zeroes velocity and suppresses trailing click
  let row_el = surface
    .element_of(surface.node_by_testid("dom-pan-row").unwrap())
    .unwrap()
  let ev_down = @JsRuntime.from_entries([
    ("type", @JsRuntime.any("pointerdown")),
    ("clientX", @JsRuntime.any(10.0)),
    ("clientY", @JsRuntime.any(10.0)),
    ("timeStamp", @JsRuntime.any(0.0)),
  ])
  let ev_move = @JsRuntime.from_entries([
    ("type", @JsRuntime.any("pointermove")),
    ("clientX", @JsRuntime.any(10.0)),
    ("clientY", @JsRuntime.any(40.0)),
    ("timeStamp", @JsRuntime.any(10.0)),
  ])
  let ev_cancel = @JsRuntime.from_entries([
    ("type", @JsRuntime.any("pointercancel")),
  ])
  let ev_click = @JsRuntime.from_entries([("type", @JsRuntime.any("click"))])
  ignore(row_el.as_any().call("dispatchEvent", [ev_down]))
  ignore(row_el.as_any().call("dispatchEvent", [ev_move]))
  ignore(row_el.as_any().call("dispatchEvent", [ev_cancel]))
  ignore(row_el.as_any().call("dispatchEvent", [ev_click]))
  assert_eq(presses.val, 0)
  assert_eq(cancel_vels.length(), 1)
  assert_eq(cancel_vels[0], (0.0, 0.0))

  // Subsequent clean click still works
  ignore(row_el.as_any().call("dispatchEvent", [ev_click]))
  assert_eq(presses.val, 1)

  mounted.dispose()
  surface.close()
}

///|
test "DomNativeSurface applies builder style attribute" {
  let env = make_fake_dom_js()
  let doc : @Dom.Document = @JsRuntime.from_any(env.get_prop("doc"))
  let container : @Dom.Element = @JsRuntime.from_any(env.get_prop("root"))
  let comp : @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] = @Ui.UiComp::make(
    "StyleProbeApp",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _) { ctx.set(()) },
    view=fn(_, _) {
      @Ui.ViewBuilder::make("ui:vstack")
      .attr("style", "--probe-inline: 1; color: rgb(1, 2, 3)")
      .attr("data-testid", "style-probe")
      .children([@UiNative.label("styled")])
    },
  )
  let (surface, mounted) = @UiNativeDom.mount(doc, container, comp, ())
  let el = surface
    .element_of(surface.node_by_testid("style-probe").unwrap())
    .unwrap()
  let style = el.get_attribute("style") catch { _ => None }
  assert_eq(style, Some("--probe-inline: 1; color: rgb(1, 2, 3)"))
  mounted.dispose()
  surface.close()
}

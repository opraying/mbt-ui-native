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
      .run_one(@UiNative.set_window_title_cmd("Demo Web Title"))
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
        FocusSearch => ctx.set(model).run_one(@UiNative.focus_cmd(input_ref))
        BlurSearch => ctx.set(model).run_one(@UiNative.blur_cmd(input_ref))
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
          @UiNative.switch_(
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
  let (surface, mounted) = @UiNativeDom.mount_in_dom(doc, container, comp, ())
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

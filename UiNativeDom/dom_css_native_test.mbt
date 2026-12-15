///|
extern "js" fn make_css_native_dom_with_html_js(
  ssr_html : String,
  state_json_str : String,
) -> @JsRuntime.Any =
  #|(ssrHtml, stateJsonStr) => {
  #|  function makeText(txt) {
  #|    return { nodeType: 3, textContent: txt, data: txt, parentNode: null };
  #|  }
  #|  function makeEl(tag) {
  #|    const attrs = new Map();
  #|    const listeners = new Map();
  #|    const classes = new Set();
  #|    const el = {
  #|      nodeType: 1,
  #|      tagName: tag.toUpperCase(),
  #|      children: [],
  #|      childNodes: [],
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
  #|        add(...cs) {
  #|          for (const c of cs) if (c) classes.add(c);
  #|          el.className = [...classes].join(" ");
  #|        },
  #|        remove(...cs) {
  #|          for (const c of cs) classes.delete(c);
  #|          el.className = [...classes].join(" ");
  #|        },
  #|        contains(c) { return classes.has(c); },
  #|      },
  #|      className: "",
  #|      setAttribute(k, v) {
  #|        const sv = String(v);
  #|        attrs.set(k, sv);
  #|        if (k === "class") {
  #|          classes.clear();
  #|          for (const tok of sv.split(/\s+/)) if (tok) classes.add(tok);
  #|          el.className = sv;
  #|        }
  #|      },
  #|      getAttribute(k) { return attrs.has(k) ? attrs.get(k) : null; },
  #|      hasAttribute(k) { return attrs.has(k); },
  #|      removeAttribute(k) { attrs.delete(k); },
  #|      appendChild(child) {
  #|        if (child.parentNode) child.parentNode.removeChild(child);
  #|        child.parentNode = el;
  #|        el.childNodes.push(child);
  #|        if (child.nodeType === 1) el.children.push(child);
  #|        return child;
  #|      },
  #|      insertBefore(child, ref) {
  #|        if (child.parentNode) child.parentNode.removeChild(child);
  #|        child.parentNode = el;
  #|        const ci = el.childNodes.indexOf(ref);
  #|        if (ci < 0) el.childNodes.push(child);
  #|        else el.childNodes.splice(ci, 0, child);
  #|        if (child.nodeType === 1) {
  #|          const ei = el.children.indexOf(ref);
  #|          if (ei < 0) el.children.push(child);
  #|          else el.children.splice(ei, 0, child);
  #|        }
  #|        return child;
  #|      },
  #|      removeChild(child) {
  #|        const ci = el.childNodes.indexOf(child);
  #|        if (ci >= 0) el.childNodes.splice(ci, 1);
  #|        const ei = el.children.indexOf(child);
  #|        if (ei >= 0) el.children.splice(ei, 1);
  #|        child.parentNode = null;
  #|        return child;
  #|      },
  #|      remove() {
  #|        if (el.parentNode) el.parentNode.removeChild(el);
  #|      },
  #|      get firstChild() { return el.childNodes.length ? el.childNodes[0] : null; },
  #|      get firstElementChild() { return el.children.length ? el.children[0] : null; },
  #|      contains(node) {
  #|        if (node === el) return true;
  #|        return el.children.some((c) => c.contains(node));
  #|      },
  #|      closest(sel) {
  #|        if (sel === "a[href]") {
  #|          let cur = el;
  #|          while (cur) {
  #|            if (cur.tagName === "A" && cur.hasAttribute("href")) return cur;
  #|            cur = cur.parentNode;
  #|          }
  #|        }
  #|        return null;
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
  #|        ev.target = ev.target || el;
  #|        ev.preventDefault = ev.preventDefault || (() => { ev.defaultPrevented = true; });
  #|        let cur = el;
  #|        while (cur) {
  #|          const s = cur === el ? listeners.get(ev.type) : null;
  #|          if (s) { for (const fn of [...s]) fn(ev); }
  #|          if (cur !== el && cur._listeners) {
  #|            const cs = cur._listeners.get(ev.type);
  #|            if (cs) { for (const fn of [...cs]) fn(ev); }
  #|          }
  #|          cur = cur.parentNode;
  #|        }
  #|        return true;
  #|      },
  #|      _listeners: listeners,
  #|      focus() { el.focused = true; },
  #|      blur() { el.focused = false; },
  #|    };
  #|    return el;
  #|  }
  #|  const head = makeEl("head");
  #|  const body = makeEl("body");
  #|  const container = makeEl("div");
  #|  container.setAttribute("id", "app");
  #|  body.appendChild(container);
  #|  if (stateJsonStr) {
  #|    const st = makeEl("script");
  #|    st.setAttribute("id", "opraying-ui-state");
  #|    st.textContent = stateJsonStr;
  #|    body.appendChild(st);
  #|  }
  #|  function decodeHtmlText(s) {
  #|    return s.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, '"').replace(/&#39;/g, "'").replace(/&amp;/g, "&");
  #|  }
  #|  const stack = [container];
  #|  const tokRe = /<(\/?)([a-zA-Z0-9]+)([^>]*)>|([^<]+)/g;
  #|  let m;
  #|  while ((m = tokRe.exec(ssrHtml)) !== null) {
  #|    const parent = stack[stack.length - 1];
  #|    if (m[4] !== undefined) {
  #|      const txt = decodeHtmlText(m[4]);
  #|      if (parent && parent.children.length === 0) parent.textContent = (parent.textContent || "") + txt;
  #|      else if (parent) parent.appendChild(makeText(txt));
  #|    } else if (m[1] === "/") {
  #|      if (stack.length > 1) stack.pop();
  #|    } else {
  #|      const tag = m[2].toLowerCase();
  #|      const rawAttrs = m[3] || "";
  #|      const selfClose = rawAttrs.trim().endsWith("/") || tag === "input";
  #|      const el = makeEl(tag);
  #|      const attrRe = /([a-zA-Z0-9_:-]+)(?:="([^"]*)")?/g;
  #|      let am;
  #|      while ((am = attrRe.exec(rawAttrs)) !== null) {
  #|        if (am[1] === "/") continue;
  #|        el.setAttribute(am[1], am[2] !== undefined ? decodeHtmlText(am[2]) : "");
  #|      }
  #|      parent.appendChild(el);
  #|      if (!selfClose) stack.push(el);
  #|    }
  #|  }
  #|  const docListeners = new Map();
  #|  const doc = {
  #|    head,
  #|    body,
  #|    documentElement: makeEl("html"),
  #|    title: "",
  #|    createElement(tag) { return makeEl(tag); },
  #|    getElementById(id) {
  #|      function find(node) {
  #|        if (node.getAttribute && node.getAttribute("id") === id) return node;
  #|        for (const c of node.children || []) {
  #|          const r = find(c);
  #|          if (r) return r;
  #|        }
  #|        return null;
  #|      }
  #|      return find(head) || find(body);
  #|    },
  #|    querySelector(sel) {
  #|      if (sel === "head") return head;
  #|      return null;
  #|    },
  #|    querySelectorAll(sel) {
  #|      if (sel === "head [data-mbt-head]") {
  #|        const xs = head.children.filter((c) => c.hasAttribute("data-mbt-head"));
  #|        return { length: xs.length, item(i) { return xs[i] || null; } };
  #|      }
  #|      return { length: 0, item() { return null; } };
  #|    },
  #|    addEventListener(type, fn) {
  #|      if (!docListeners.has(type)) docListeners.set(type, new Set());
  #|      docListeners.get(type).add(fn);
  #|    },
  #|    removeEventListener(type, fn) {
  #|      const s = docListeners.get(type);
  #|      if (s) s.delete(fn);
  #|    },
  #|    documentURI: "http://localhost/",
  #|  };
  #|  return { doc, container, head };
  #|}

///|
extern "js" fn obj_prop_any(
  obj : @JsRuntime.Any,
  key : String,
) -> @JsRuntime.Any =
  #|(o, k) => o[k]

///|
extern "js" fn ref_eq_js(a : @JsRuntime.Any, b : @JsRuntime.Any) -> Bool =
  #|(a, b) => a === b

///|
extern "js" fn click_element_js(el : @Dom.Element) -> Unit =
  #|(el) => { el.dispatchEvent({ type: "click", button: 0, bubbles: true }); }

///|
#derive(Eq, ToJson, @json.FromJson)
struct CounterStateModel {
  count : Int32
  label : String
}

///|
enum CssTestMsg {
  Inc
}

///|
test "UiNativeDom::mount_css_native auto-attaches HostDeviceHub and syncs head + semantic DOM" {
  let env = make_css_native_dom_with_html_js("", "")
  let doc : @Dom.Document = @JsRuntime.from_any(obj_prop_any(env, "doc"))
  let container : @Dom.Element = @JsRuntime.from_any(
    obj_prop_any(env, "container"),
  )
  let comp : @Ui.UiComp[Unit, Int32, CssTestMsg, @Ui.NoEnv] = @Ui.UiComp::make(
    "CssNativeTest",
    init=fn(ctx) { ctx.set(1) },
    update=fn(ctx, msg) {
      match msg {
        Inc => ctx.set(ctx.model() + 1)
      }
    },
    head=fn(m, _p) { [@Ui.head_title("Count " + m.to_string())] },
    view=fn(_ctx, m) {
      @UiNative.landmark(@UiNative.LandmarkKind::Main, testid="main-box", [
        @UiNative.heading("Items " + m.to_string(), level=2, testid="hdr"),
        @UiNative.link("Next", href="/next", on_press=Inc, testid="lnk"),
      ])
    },
  )
  let (surface, root) = @UiNativeDom.mount_css_native(
    doc,
    container,
    comp,
    (),
    css=".p-4 { padding: 16px; }",
  )
  assert_true(root.session().device_hub() is Some(_))
  assert_eq(doc.title(), "Count 1")
  let lnk_id = surface.node_by_testid("lnk").unwrap()
  let lnk_el = surface.element_of(lnk_id).unwrap()
  assert_eq(lnk_el.get_attribute("href") catch { _ => None }, Some("/next"))
  click_element_js(lnk_el)
  root.flush()
  assert_eq(root.model(), 2)
  assert_eq(doc.title(), "Count 2")
  root.dispose()
}

///|
test "UiNativeSsr -> UiNativeDom::hydrate_or_mount reuses SSR DOM node identity and restores state" {
  let comp : @Ui.UiComp[Unit, CounterStateModel, CssTestMsg, @Ui.NoEnv] = @Ui.UiComp::make(
    "HydrateApp",
    model_codec=@Ui.Codec::json(),
    init=fn(ctx) { ctx.set({ count: 7, label: "ssr", }) },
    update=fn(ctx, msg) {
      match msg {
        Inc => {
          let cur = ctx.model()
          ctx.set({ count: cur.count + 1, label: "hydrated", })
        }
      }
    },
    view=fn(_ctx, m) {
      @UiNative.landmark(@UiNative.LandmarkKind::Main, testid="main-el", [
        @UiNative.heading(
          "Total: " + m.count.to_string(),
          level=1,
          testid="h1-el",
        ),
        @UiNative.button("Add", on_press=Inc, testid="add-btn"),
      ])
    },
  )
  let ssr = @UiNativeSsr.render_to_html_sync(comp, ())
  assert_eq(ssr.model.count, 7)
  let env = make_css_native_dom_with_html_js(
    ssr.html,
    ssr.state_json.stringify(),
  )
  let doc : @Dom.Document = @JsRuntime.from_any(obj_prop_any(env, "doc"))
  let container : @Dom.Element = @JsRuntime.from_any(
    obj_prop_any(env, "container"),
  )
  let pre_main = obj_prop_any(obj_prop_any(container.as_any(), "children"), "0")
  let pre_h1 = obj_prop_any(obj_prop_any(pre_main, "children"), "0")
  let pre_btn = obj_prop_any(obj_prop_any(pre_main, "children"), "1")
  let (surface, root) = @UiNativeDom.hydrate_or_mount(doc, container, comp, ())
  assert_eq(root.model().count, 7)
  let post_main = surface
    .element_of(surface.node_by_testid("main-el").unwrap())
    .unwrap()
  let post_h1 = surface
    .element_of(surface.node_by_testid("h1-el").unwrap())
    .unwrap()
  let post_btn = surface
    .element_of(surface.node_by_testid("add-btn").unwrap())
    .unwrap()
  assert_true(ref_eq_js(pre_main, post_main.as_any()))
  assert_true(ref_eq_js(pre_h1, post_h1.as_any()))
  assert_true(ref_eq_js(pre_btn, post_btn.as_any()))
  click_element_js(post_btn)
  root.flush()
  assert_eq(root.model().count, 8)
  assert_eq(root.model().label, "hydrated")
  root.dispose()
}

///|
test "UiNativeDom::hydrate_css_native reuses SSR DOM node identity and syncs head cleanly" {
  let comp : @Ui.UiComp[Unit, CounterStateModel, CssTestMsg, @Ui.NoEnv] = @Ui.UiComp::make(
    "LiteHydrateApp",
    model_codec=@Ui.Codec::json(),
    init=fn(ctx) { ctx.set({ count: 11, label: "ssr", }) },
    update=fn(ctx, msg) {
      match msg {
        Inc => {
          let cur = ctx.model()
          ctx.set({ count: cur.count + 1, label: "lite-hydrated", })
        }
      }
    },
    head=fn(m, _p) { [@Ui.head_title("Lite " + m.count.to_string())] },
    view=fn(_ctx, m) {
      @UiNative.landmark(@UiNative.LandmarkKind::Main, testid="lite-main", [
        @UiNative.heading(
          "Count: " + m.count.to_string(),
          level=1,
          testid="lite-h1",
        ),
        @UiNative.button("Add", on_press=Inc, testid="lite-btn"),
      ])
    },
  )
  let ssr = @UiNativeSsr.render_to_html_sync(comp, ())
  let env = make_css_native_dom_with_html_js(
    ssr.html,
    ssr.state_json.stringify(),
  )
  let doc : @Dom.Document = @JsRuntime.from_any(obj_prop_any(env, "doc"))
  let container : @Dom.Element = @JsRuntime.from_any(
    obj_prop_any(env, "container"),
  )
  let pre_main = obj_prop_any(obj_prop_any(container.as_any(), "children"), "0")
  let pre_btn = obj_prop_any(obj_prop_any(pre_main, "children"), "1")
  let (surface, root) = @UiNativeDom.hydrate_css_native(
    doc,
    container,
    comp,
    (),
  )
  assert_eq(root.model().count, 11)
  assert_eq(doc.title(), "Lite 11")
  let post_main = surface
    .element_of(surface.node_by_testid("lite-main").unwrap())
    .unwrap()
  let post_btn = surface
    .element_of(surface.node_by_testid("lite-btn").unwrap())
    .unwrap()
  assert_true(ref_eq_js(pre_main, post_main.as_any()))
  assert_true(ref_eq_js(pre_btn, post_btn.as_any()))
  click_element_js(post_btn)
  root.flush()
  assert_eq(root.model().count, 12)
  assert_eq(doc.title(), "Lite 12")
  root.dispose()
}

///|
extern "js" fn dispatch_click_with_js(
  el : @Dom.Element,
  button : Int32,
  ctrl_key : Bool,
  meta_key : Bool,
) -> Bool =
  #|(el, button, ctrlKey, metaKey) => {
  #|  const ev = { type: "click", button, ctrlKey, metaKey, shiftKey: false, altKey: false, defaultPrevented: false, bubbles: true };
  #|  ev.preventDefault = () => { ev.defaultPrevented = true; };
  #|  el.dispatchEvent(ev);
  #|  return !!ev.defaultPrevented;
  #|}

///|
test "Wave 5 UiNativeDom: router checks, keyed head adoption, and fallback hydration script id" {
  // Hydration reads "__mbt_ui_state__" fallback when default "opraying-ui-state" is absent,
  // and keyed <head> SSR node identity is adopted in place!
  let comp : @Ui.UiComp[Unit, CounterStateModel, CssTestMsg, @Ui.NoEnv] = @Ui.UiComp::make(
    "KeyedHeadHydrate",
    model_codec=@Ui.Codec::json(),
    init=fn(ctx) { ctx.set({ count: 3, label: "init", }) },
    update=fn(ctx, msg) {
      match msg {
        Inc => ctx.set({ count: ctx.model().count + 1, label: "inc", })
      }
    },
    head=fn(m, _p) {
      [
        @Ui.head_meta(
          name="desc",
          content="k-" + m.count.to_string(),
          key="hero-meta",
        ),
        @Ui.head_link(rel="stylesheet", href="javascript:alert(1)"),
      ]
    },
    view=fn(_ctx, _m) {
      @UiNative.landmark(@UiNative.LandmarkKind::Main, [
        @UiNative.link("NewTab", href="/ext", target="_top", testid="top-link"),
        @UiNative.link("Local", href="/local", testid="local-link"),
      ])
    },
  )
  let ssr = @UiNativeSsr.render_to_html_sync(comp, ())
  let env = make_css_native_dom_with_html_js(
    ssr.html,
    ssr.state_json.stringify(),
  )
  let doc : @Dom.Document = @JsRuntime.from_any(obj_prop_any(env, "doc"))
  let container : @Dom.Element = @JsRuntime.from_any(
    obj_prop_any(env, "container"),
  )
  let head_el : @Dom.Element = @JsRuntime.from_any(obj_prop_any(env, "head"))
  // Re-id state script to "__mbt_ui_state__" and seed keyed SSR <meta> in <head>
  match doc.get_element_by_id("opraying-ui-state") {
    Some(st_el) =>
      st_el.set_attribute("id", "__mbt_ui_state__") catch {
        _ => ()
      }
    None => ()
  }
  let ssr_meta = doc.create_element("meta") catch { _ => abort("meta") }
  ssr_meta.set_attribute("data-mbt-head", "hero-meta") catch {
    _ => ()
  }
  ssr_meta.set_attribute("name", "desc") catch {
    _ => ()
  }
  ssr_meta.set_attribute("content", "k-3") catch {
    _ => ()
  }
  ignore(head_el.append_child(ssr_meta.as_node())) catch {
    _ => ()
  }

  let (surface, root) = @UiNativeDom.hydrate_css_native(
    doc,
    container,
    comp,
    (),
  )
  assert_eq(root.model().count, 3)
  let qsa = doc.query_selector_all("head [data-mbt-head]") catch {
    _ => abort("qsa")
  }
  assert_eq(qsa.length(), 1)
  assert_true(ref_eq_js(qsa.item(0).unwrap().as_any(), ssr_meta.as_any()))
  assert_eq(ssr_meta.get_attribute("content") catch { _ => None }, Some("k-3"))
  let local_el = surface
    .element_of(surface.node_by_testid("local-link").unwrap())
    .unwrap()
  let top_el = surface
    .element_of(surface.node_by_testid("top-link").unwrap())
    .unwrap()
  // Modifier click & middle-click & non-_self target must NOT preventDefault()
  assert_false(dispatch_click_with_js(local_el, 0, true, false))
  assert_false(dispatch_click_with_js(local_el, 1, false, false))
  assert_false(dispatch_click_with_js(top_el, 0, false, false))
  // Plain primary left-click on same-origin _self link IS intercepted
  assert_true(dispatch_click_with_js(local_el, 0, false, false))
  root.dispose()
}

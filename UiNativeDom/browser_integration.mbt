/// - **Overlay**: host-facade — BrowserRouter, incremental `<head>` sync, and SSR hydration state helpers for `UiNativeDom`.

///|
priv struct NativeHeadSyncState {
  doc : @Dom.Document
  mut adopted : Bool
  owned_tags : Map[String, @Dom.Element]
  mut orig_title : String?
  mut orig_html_lang : String?
  mut orig_html_dir : String?
  mut has_html_lang : Bool
  mut has_html_dir : Bool
  owned_html_classes : Map[String, Bool]
  owned_body_classes : Map[String, Bool]
  owned_html_data : Map[String, Bool]
  owned_body_data : Map[String, Bool]
}

///|
fn NativeHeadSyncState::new(doc : @Dom.Document) -> NativeHeadSyncState {
  {
    doc,
    adopted: false,
    owned_tags: Map([]),
    orig_title: None,
    orig_html_lang: None,
    orig_html_dir: None,
    has_html_lang: false,
    has_html_dir: false,
    owned_html_classes: Map([]),
    owned_body_classes: Map([]),
    owned_html_data: Map([]),
    owned_body_data: Map([]),
  }
}

///|
fn NativeHeadSyncState::head_element(
  self : NativeHeadSyncState,
) -> @Dom.Element? {
  let head_any = self.doc.as_any().get_prop("head")
  if @JsRuntime.is_nullish(head_any) {
    self.doc.query_selector("head") catch {
      _ => None
    }
  } else {
    @Dom.Element::cast(head_any)
  }
}

///|
fn NativeHeadSyncState::body_element(
  self : NativeHeadSyncState,
) -> @Dom.Element? {
  let body_any = self.doc.as_any().get_prop("body")
  if @JsRuntime.is_nullish(body_any) {
    match self.doc.body() {
      Some(b) => @Dom.Element::cast(b)
      None => None
    }
  } else {
    @Dom.Element::cast(body_any)
  }
}

///|
fn NativeHeadSyncState::doc_element(
  self : NativeHeadSyncState,
) -> @Dom.Element? {
  let de_any = self.doc.as_any().get_prop("documentElement")
  if @JsRuntime.is_nullish(de_any) {
    self.doc.document_element()
  } else {
    @Dom.Element::cast(de_any)
  }
}

///|
fn head_sync_opt_attr(
  el : @Dom.Element,
  name : String,
  value : String?,
) -> Unit {
  match value {
    Some(v) =>
      if (el.get_attribute(name) catch { _ => None }) != Some(v) {
        el.set_attribute(name, v) catch {
          _ => ()
        }
      }
    None =>
      if (el.has_attribute(name) catch { _ => false }) {
        el.remove_attribute(name) catch {
          _ => ()
        }
      }
  }
}

///|
fn head_non_empty_attr(el : @Dom.Element, name : String) -> String? {
  let v = el.get_attribute(name) catch { _ => None }
  match v {
    Some(s) if s != "" => Some(s)
    _ => None
  }
}

///|
fn NativeHeadSyncState::adopt_ssr_head(self : NativeHeadSyncState) -> Unit {
  if self.adopted {
    return
  }
  self.adopted = true
  let list = self.doc.query_selector_all("head [data-mbt-head]") catch {
    _ => return
  }
  let n = list.length()
  for i = 0; i < n; i = i + 1 {
    match list.item(i) {
      Some(node) =>
        match @Dom.Element::cast(node.as_any()) {
          Some(el) => {
            let tag = el.tag_name().to_lower()
            let key_opt = head_non_empty_attr(el, "data-mbt-head")
            let id_opt : String? = match tag {
              "meta" => {
                let m : @Ui.ResolvedMeta = {
                  key: key_opt,
                  name: head_non_empty_attr(el, "name"),
                  property: head_non_empty_attr(el, "property"),
                  content: (el.get_attribute("content") catch { _ => None }).unwrap_or(
                    "",
                  ),
                }
                Some(@Ui.head_meta_identity(m))
              }
              "link" => {
                let l : @Ui.ResolvedLink = {
                  key: key_opt,
                  rel: (el.get_attribute("rel") catch { _ => None }).unwrap_or(
                    "",
                  ),
                  href: (el.get_attribute("href") catch { _ => None }).unwrap_or(
                    "",
                  ),
                  as_: head_non_empty_attr(el, "as"),
                  type_: head_non_empty_attr(el, "type"),
                  media: head_non_empty_attr(el, "media"),
                  crossorigin: head_non_empty_attr(el, "crossorigin"),
                  sizes: head_non_empty_attr(el, "sizes"),
                  hreflang: head_non_empty_attr(el, "hreflang"),
                }
                Some(@Ui.head_link_identity(l))
              }
              "style" => {
                let s : @Ui.ResolvedStyle = {
                  key: key_opt,
                  css: el.as_node().text_content().unwrap_or(""),
                }
                Some(@Ui.head_style_identity(s))
              }
              "script" => {
                let j : @Ui.ResolvedJsonLd = {
                  key: key_opt,
                  json: el.as_node().text_content().unwrap_or(""),
                }
                Some(@Ui.head_json_ld_identity(j))
              }
              _ => None
            }
            match id_opt {
              Some(id) =>
                if !self.owned_tags.contains(id) {
                  self.owned_tags[id] = el
                }
              None => ()
            }
          }
          None => ()
        }
      None => ()
    }
  }
}

///|
fn head_sync_class_tokens(
  el : @Dom.Element,
  owned : Map[String, Bool],
  next : Array[String],
) -> Unit {
  let cl = el.class_list()
  let next_map : Map[String, Bool] = Map([])
  for tok in next {
    if tok != "" {
      next_map[tok] = true
    }
  }
  let removed : Array[String] = []
  for tok, _ in owned {
    if !next_map.contains(tok) {
      removed.push(tok)
    }
  }
  for tok in removed {
    ignore(cl.remove([tok])) catch {
      _ => ()
    }
    owned.remove(tok)
  }
  for tok, _ in next_map {
    if !owned.contains(tok) {
      ignore(cl.add([tok])) catch {
        _ => ()
      }
      owned[tok] = true
    }
  }
}

///|
fn head_sync_data_attrs(
  el : @Dom.Element,
  owned : Map[String, Bool],
  next : Map[String, String],
) -> Unit {
  let removed : Array[String] = []
  for k, _ in owned {
    if !next.contains(k) {
      removed.push(k)
    }
  }
  for k in removed {
    el.remove_attribute(k) catch {
      _ => ()
    }
    owned.remove(k)
  }
  for k, v in next {
    if @Ui.is_safe_data_attr_name(k) {
      head_sync_opt_attr(el, k, Some(v))
      owned[k] = true
    }
  }
}

///|
fn set_el_text_safe(el : @Dom.Element, content : String) -> Unit {
  el.as_any().set_prop_safe("textContent", @JsRuntime.any(content))
}

///|
fn get_el_text_safe(el : @Dom.Element) -> String {
  let v = el.as_any().get_prop("textContent")
  if @JsRuntime.is_nullish(v) {
    ""
  } else {
    v.to_string()
  }
}

///|
fn append_child_safe(parent : @Dom.Element, child : @Dom.Element) -> Unit {
  ignore(parent.as_any().call("appendChild", [child.as_any()]))
}

///|
fn NativeHeadSyncState::sync(
  self : NativeHeadSyncState,
  resolved : @Ui.ResolvedHead,
) -> Unit {
  self.adopt_ssr_head()
  match resolved.title {
    Some(t) => {
      if self.orig_title is None {
        self.orig_title = Some(self.doc.title())
      }
      if self.doc.title() != t {
        self.doc.set_title(t)
      }
    }
    None =>
      match self.orig_title {
        Some(orig) => {
          if self.doc.title() != orig {
            self.doc.set_title(orig)
          }
          self.orig_title = None
        }
        None => ()
      }
  }
  match self.head_element() {
    Some(head_el) => {
      let next_ids : Map[String, Bool] = Map([])
      for m in resolved.meta {
        let id = @Ui.head_meta_identity(m)
        next_ids[id] = true
        let el = match self.owned_tags.get(id) {
          Some(existing) => existing
          None => {
            let created = self.doc.create_element("meta") catch {
              _ => continue
            }
            created.set_attribute("data-mbt-head", m.key.unwrap_or("")) catch {
              _ => ()
            }
            append_child_safe(head_el, created)
            self.owned_tags[id] = created
            created
          }
        }
        head_sync_opt_attr(el, "name", m.name)
        head_sync_opt_attr(el, "property", m.property)
        head_sync_opt_attr(el, "content", Some(m.content))
      }
      for l in resolved.links {
        if @Ui.is_dangerous_url(l.href) {
          continue
        }
        let id = @Ui.head_link_identity(l)
        next_ids[id] = true
        let el = match self.owned_tags.get(id) {
          Some(existing) => existing
          None => {
            let created = self.doc.create_element("link") catch {
              _ => continue
            }
            created.set_attribute("data-mbt-head", l.key.unwrap_or("")) catch {
              _ => ()
            }
            append_child_safe(head_el, created)
            self.owned_tags[id] = created
            created
          }
        }
        head_sync_opt_attr(el, "rel", Some(l.rel))
        head_sync_opt_attr(el, "href", Some(l.href))
        head_sync_opt_attr(el, "as", l.as_)
        head_sync_opt_attr(el, "type", l.type_)
        head_sync_opt_attr(el, "media", l.media)
        head_sync_opt_attr(el, "crossorigin", l.crossorigin)
        head_sync_opt_attr(el, "sizes", l.sizes)
        head_sync_opt_attr(el, "hreflang", l.hreflang)
      }
      for s in resolved.styles {
        let id = @Ui.head_style_identity(s)
        next_ids[id] = true
        let el = match self.owned_tags.get(id) {
          Some(existing) => existing
          None => {
            let created = self.doc.create_element("style") catch {
              _ => continue
            }
            created.set_attribute("data-mbt-head", s.key.unwrap_or("")) catch {
              _ => ()
            }
            append_child_safe(head_el, created)
            self.owned_tags[id] = created
            created
          }
        }
        if get_el_text_safe(el) != s.css {
          set_el_text_safe(el, s.css)
        }
      }
      for j in resolved.json_ld {
        let id = @Ui.head_json_ld_identity(j)
        next_ids[id] = true
        let el = match self.owned_tags.get(id) {
          Some(existing) => existing
          None => {
            let created = self.doc.create_element("script") catch {
              _ => continue
            }
            created.set_attribute("type", "application/ld+json") catch {
              _ => ()
            }
            created.set_attribute("data-mbt-head", j.key.unwrap_or("")) catch {
              _ => ()
            }
            append_child_safe(head_el, created)
            self.owned_tags[id] = created
            created
          }
        }
        if get_el_text_safe(el) != j.json {
          set_el_text_safe(el, j.json)
        }
      }
      let stale : Array[String] = []
      for id, _ in self.owned_tags {
        if !next_ids.contains(id) {
          stale.push(id)
        }
      }
      for id in stale {
        match self.owned_tags.get(id) {
          Some(el) => {
            let parent_any = el.as_any().get_prop("parentNode")
            if !@JsRuntime.is_nullish(parent_any) {
              ignore(parent_any.call("removeChild", [el.as_any()]))
            }
            self.owned_tags.remove(id)
          }
          None => ()
        }
      }
    }
    None => ()
  }
  match self.doc_element() {
    Some(html_el) => {
      match resolved.html_lang {
        Some(l) => {
          if !self.has_html_lang {
            self.has_html_lang = true
            self.orig_html_lang = html_el.get_attribute("lang") catch {
              _ => None
            }
          }
          head_sync_opt_attr(html_el, "lang", Some(l))
        }
        None =>
          if self.has_html_lang {
            head_sync_opt_attr(html_el, "lang", self.orig_html_lang)
            self.has_html_lang = false
            self.orig_html_lang = None
          }
      }
      match resolved.html_dir {
        Some(d) => {
          if !self.has_html_dir {
            self.has_html_dir = true
            self.orig_html_dir = html_el.get_attribute("dir") catch {
              _ => None
            }
          }
          head_sync_opt_attr(html_el, "dir", Some(d))
        }
        None =>
          if self.has_html_dir {
            head_sync_opt_attr(html_el, "dir", self.orig_html_dir)
            self.has_html_dir = false
            self.orig_html_dir = None
          }
      }
      head_sync_class_tokens(
        html_el,
        self.owned_html_classes,
        resolved.html_class,
      )
      head_sync_data_attrs(html_el, self.owned_html_data, resolved.html_data)
    }
    None => ()
  }
  match self.body_element() {
    Some(body_el) => {
      head_sync_class_tokens(
        body_el,
        self.owned_body_classes,
        resolved.body_class,
      )
      head_sync_data_attrs(body_el, self.owned_body_data, resolved.body_data)
    }
    None => ()
  }
}

///|
fn NativeHeadSyncState::dispose(self : NativeHeadSyncState) -> Unit {
  self.sync(@Ui.ResolvedHead::empty())
  self.owned_tags.clear()
}

///|
fn has_browser_window() -> Bool {
  @JsRuntime.is_object(@JsRuntime.global_this().get_prop("window"))
}

///|
fn safe_browser_url(fallback : String) -> String {
  if !has_browser_window() {
    return fallback
  }
  @UiDom.current_browser_url()
}

///|
fn read_scroll_key(st : @JsRuntime.Any) -> String {
  if @JsRuntime.is_nullish(st) || !@JsRuntime.is_object(st) {
    return ""
  }
  let v = st.get_prop("__mbtScrollId")
  if @JsRuntime.is_nullish(v) {
    ""
  } else {
    v.to_string()
  }
}

///|
fn scroll_to_url_hash_native(doc : @Dom.Document, url : String) -> Bool {
  let chars = url.to_array()
  let mut hash_pos = -1
  for i = 0; i < chars.length(); i = i + 1 {
    if chars[i] == '#' {
      hash_pos = i
      break
    }
  }
  if hash_pos < 0 || hash_pos + 1 >= url.length() {
    return false
  }
  let frag = url[hash_pos + 1:].to_owned()
  if frag == "" {
    return false
  }
  let target : @Dom.Element? = match
    (doc.get_element_by_id(frag) catch { _ => None }) {
    Some(el) => Some(el)
    None => None
  }
  match target {
    Some(el) => {
      ignore(
        el
        .as_any()
        .call("scrollIntoView", FixedArray::make(0, @JsRuntime.undefined())),
      )
      true
    }
    None => false
  }
}

///|
fn strip_url_hash_native(url : String) -> String {
  let chars = url.to_array()
  for i = 0; i < chars.length(); i = i + 1 {
    if chars[i] == '#' {
      return url[:i].to_owned()
    }
  }
  url
}

///|
fn same_origin_router_path_native(href : String) -> String? {
  if href == "" || href.has_prefix("#") || @Ui.is_dangerous_url(href) {
    return None
  }
  if has_browser_window() {
    try {
      let loc = @Window.location()
      let origin = loc.origin()
      if origin != "" && origin != "null" {
        let url_ctor = @JsRuntime.global_this()["URL"]
        if !@JsRuntime.is_nullish(url_ctor) {
          let resolved = @JsRuntime.try_sync(fn() {
            @JsRuntime.js_new(url_ctor, [
              @JsRuntime.any(href),
              @JsRuntime.any(loc.href()),
            ])
          })
          if resolved["origin"].to_string() == origin {
            let full = resolved["pathname"].to_string() +
              resolved["search"].to_string() +
              resolved["hash"].to_string()
            return Some(if full == "" { "/" } else { full })
          }
          return None
        }
      }
    } catch {
      _ => ()
    }
  }
  if href.has_prefix("/") && !href.has_prefix("//") && !href.has_prefix("/\\") {
    return Some(href)
  }
  None
}

///|
fn decode_hydration_script_state(
  doc : @Dom.Document,
  state_script_id : String,
) -> @json.Json? {
  let candidates : Array[String] = if state_script_id == "opraying-ui-state" {
    ["opraying-ui-state", @UiHtml.HYDRATION_SCRIPT_ID]
  } else {
    [state_script_id]
  }
  for id in candidates {
    let el_opt = doc.get_element_by_id(id) catch { _ => None }
    match el_opt {
      Some(el) => {
        let raw = get_el_text_safe(el)
        if !raw.trim().is_empty() {
          let decoded = @UiDom.decode_hydration_json(Some(raw)) catch {
            _ => None
          }
          if decoded is Some(_) {
            return decoded
          }
        }
      }
      None => ()
    }
  }
  None
}

///|
fn has_ssr_element_children(container : @Dom.Element) -> Bool {
  let children_any = container.as_any().get_prop("children")
  if @JsRuntime.is_nullish(children_any) {
    false
  } else {
    let len_any = children_any.get_prop("length")
    if @JsRuntime.is_nullish(len_any) {
      false
    } else {
      let n : Int32 = @JsRuntime.from_any(len_any)
      n > 0
    }
  }
}

///|
priv struct NativeBrowserCallbacks[Model, Msg] {
  on_host_effect : (String, String, String) -> String?
  on_runtime : (@Ui.RuntimeContext) -> Unit
  on_flush : () -> Unit
  on_dispose : () -> Unit
  bind_root : (@UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) -> Unit
}

///|
fn[Model, Msg] create_browser_integration(
  doc : @Dom.Document,
  container : @Dom.Element,
  intercept_links~ : Bool,
  sync_head~ : Bool,
  scroll_restoration~ : Bool,
) -> NativeBrowserCallbacks[Model, Msg] {
  let root_ref : Ref[@UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]?] = Ref(
    None,
  )
  let pumping_async : Ref[Bool] = Ref(false)
  let disposed : Ref[Bool] = Ref(false)
  let head_sync = NativeHeadSyncState::new(doc)
  let pending_push_scroll : Ref[String?] = Ref(None)
  let scroll_gen : Ref[Int32] = Ref(0)
  let active_raf_id : Ref[Int32?] = Ref(None)
  let last_non_hash_url : Ref[String] = Ref(
    strip_url_hash_native(safe_browser_url("/")),
  )
  let cancel_scroll_restore = fn() {
    scroll_gen.val += 1
    match active_raf_id.val {
      Some(rid) => {
        @JsRuntime.cancel_animation_frame(rid)
        active_raf_id.val = None
      }
      None => ()
    }
  }
  let apply_scroll_for_push = fn(next_url : String) {
    if !scroll_restoration || !has_browser_window() {
      return
    }
    cancel_scroll_restore()
    if !scroll_to_url_hash_native(doc, next_url) {
      @Window.window().scroll_to_double(0.0, 0.0) catch {
        _ => ()
      }
    }
  }
  let prev_scroll_restoration : Ref[@Window.ScrollRestoration?] = Ref(None)
  let scroll_positions : Map[String, (Double, Double)] = Map([])
  let next_scroll_id : Ref[Int32] = Ref(1)
  let pending_replace_url : Ref[String?] = Ref(None)
  let replace_timer_id : Ref[Int32?] = Ref(None)
  let beforeunload_sub : Ref[@JsRuntime.Subscription?] = Ref(None)
  let ensure_scroll_key = fn() -> String {
    if !has_browser_window() {
      return ""
    }
    try {
      let hist = @Window.history()
      let st = hist.state()
      let existing = read_scroll_key(st)
      if existing != "" {
        return existing
      }
      let key = "mbt_s_" + next_scroll_id.val.to_string()
      next_scroll_id.val += 1
      let next_st = if @JsRuntime.is_nullish(st) || !@JsRuntime.is_object(st) {
        @JsRuntime.new_object()
      } else {
        @JsRuntime.object_assign(@JsRuntime.new_object(), st)
      }
      next_st.set_prop_safe("__mbtScrollId", @JsRuntime.any(key))
      hist.replace_state(next_st, "")
      key
    } catch {
      _ => ""
    }
  }
  let make_fresh_scroll_state = fn() -> @JsRuntime.Any {
    let key = "mbt_s_" + next_scroll_id.val.to_string()
    next_scroll_id.val += 1
    let st = @JsRuntime.new_object()
    st.set_prop_safe("__mbtScrollId", @JsRuntime.any(key))
    st
  }
  let save_current_scroll = fn() {
    if !scroll_restoration || !has_browser_window() {
      return
    }
    try {
      let k = ensure_scroll_key()
      if k != "" {
        let win = @Window.window()
        scroll_positions[k] = (win.scroll_x(), win.scroll_y())
      }
    } catch {
      _ => ()
    }
  }
  let restore_scroll_for_popstate = fn() {
    if !scroll_restoration || !has_browser_window() {
      return
    }
    cancel_scroll_restore()
    let my_gen = scroll_gen.val
    try {
      let hist = @Window.history()
      let k = read_scroll_key(hist.state())
      let (tx, ty) = match scroll_positions.get(k) {
        Some(pos) => pos
        None => (0.0, 0.0)
      }
      let win = @Window.window()
      win.scroll_to_double(tx, ty)
      let retry = fn() {
        if scroll_gen.val == my_gen {
          let cur_y = win.scroll_y()
          let cur_x = win.scroll_x()
          if (cur_y - ty).abs() > 2.0 || (cur_x - tx).abs() > 2.0 {
            win.scroll_to_double(tx, ty) catch {
              _ => ()
            }
          }
        }
      }
      let rid = @JsRuntime.request_animation_frame(fn(_) {
        active_raf_id.val = None
        retry()
      })
      active_raf_id.val = Some(rid)
    } catch {
      _ => ()
    }
  }
  let apply_replace_url = fn(url : String) {
    last_non_hash_url.val = strip_url_hash_native(url)
    if !has_browser_window() {
      return
    }
    try {
      let hist = @Window.history()
      hist.replace_state(hist.state(), "", url~)
    } catch {
      _ => ()
    }
  }
  let cancel_replace_timer = fn() {
    match replace_timer_id.val {
      Some(tid) => {
        @JsRuntime.clear_timeout(tid)
        replace_timer_id.val = None
      }
      None => ()
    }
  }
  let flush_pending_replace = fn() {
    cancel_replace_timer()
    match pending_replace_url.val {
      Some(url) => {
        pending_replace_url.val = None
        apply_replace_url(url)
      }
      None => ()
    }
  }
  let schedule_throttled_replace = fn(url : String) {
    match replace_timer_id.val {
      Some(_) => pending_replace_url.val = Some(url)
      None => {
        apply_replace_url(url)
        pending_replace_url.val = None
        let tid = @JsRuntime.set_timeout(
          fn() {
            replace_timer_id.val = None
            match pending_replace_url.val {
              Some(tail_url) => {
                pending_replace_url.val = None
                apply_replace_url(tail_url)
              }
              None => ()
            }
          },
          200,
        )
        replace_timer_id.val = Some(tid)
      }
    }
  }
  let extra_subs : Array[@JsRuntime.Subscription] = []
  let wired_listeners : Ref[Bool] = Ref(false)
  let active_rt : Ref[@Ui.RuntimeContext?] = Ref(None)
  let on_host_effect = fn(
    kind : String,
    _target : String,
    arg : String,
  ) -> String? {
    match kind {
      "router_push" =>
        if !has_browser_window() {
          Some("navigated")
        } else {
          try {
            flush_pending_replace()
            save_current_scroll()
            let hist = @Window.history()
            let next_st = if scroll_restoration {
              make_fresh_scroll_state()
            } else {
              @JsRuntime.undefined()
            }
            hist.push_state(next_st, "", url=arg)
            last_non_hash_url.val = strip_url_hash_native(arg)
            pending_push_scroll.val = Some(arg)
            Some("navigated")
          } catch {
            _ => Some("blocked")
          }
        }
      "router_replace" =>
        if !has_browser_window() {
          Some("navigated")
        } else {
          try {
            cancel_replace_timer()
            pending_replace_url.val = None
            let hist = @Window.history()
            hist.replace_state(hist.state(), "", url=arg)
            last_non_hash_url.val = strip_url_hash_native(arg)
            Some("navigated")
          } catch {
            _ => Some("blocked")
          }
        }
      "router_patch_search_replace" => {
        schedule_throttled_replace(arg)
        Some("navigated")
      }
      "router_back" =>
        if !has_browser_window() {
          Some("navigated")
        } else {
          try {
            flush_pending_replace()
            save_current_scroll()
            @Window.history().back()
            Some("navigated")
          } catch {
            _ => Some("blocked")
          }
        }
      "router_forward" =>
        if !has_browser_window() {
          Some("navigated")
        } else {
          try {
            flush_pending_replace()
            save_current_scroll()
            @Window.history().forward()
            Some("navigated")
          } catch {
            _ => Some("blocked")
          }
        }
      _ => None
    }
  }
  let on_runtime = fn(rt : @Ui.RuntimeContext) -> Unit {
    active_rt.val = Some(rt)
    let sync_beforeunload = fn(blocked : Bool) {
      if !has_browser_window() {
        return
      }
      if blocked {
        if beforeunload_sub.val is None {
          try {
            let win = @Window.window()
            let et : @Event.EventTarget = @JsRuntime.any(win).cast()
            let sub = et.on("beforeunload", fn(raw_ev) {
              raw_ev.prevent_default() catch {
                _ => ()
              }
              @JsRuntime.any(raw_ev).set_prop_safe(
                "returnValue",
                @JsRuntime.any(""),
              )
            })
            beforeunload_sub.val = Some(sub)
          } catch {
            _ => ()
          }
        }
      } else {
        match beforeunload_sub.val {
          Some(sub) => {
            sub.cancel()
            beforeunload_sub.val = None
          }
          None => ()
        }
      }
    }
    rt.set_on_blocked_change(sync_beforeunload)
    sync_beforeunload(rt.is_router_blocked())
    if !wired_listeners.val {
      wired_listeners.val = true
      if has_browser_window() {
        if scroll_restoration {
          try {
            let hist = @Window.history()
            prev_scroll_restoration.val = Some(hist.scroll_restoration())
            hist.set_scroll_restoration(@Window.ScrollRestoration::Manual)
            ignore(ensure_scroll_key())
          } catch {
            _ => ()
          }
        }
        try {
          let win = @Window.window()
          let et : @Event.EventTarget = @JsRuntime.any(win).cast()
          extra_subs.push(
            et.on("popstate", fn(_) {
              flush_pending_replace()
              let next_url = safe_browser_url("/")
              let next_base = strip_url_hash_native(next_url)
              let prev_base = last_non_hash_url.val
              last_non_hash_url.val = next_base
              match active_rt.val {
                Some(cur_rt) => cur_rt.notify_url(next_url)
                None => ()
              }
              if next_base != prev_base {
                restore_scroll_for_popstate()
              }
            }),
          )
          if scroll_restoration {
            extra_subs.push(et.on("wheel", fn(_) { cancel_scroll_restore() }))
            extra_subs.push(
              et.on("touchstart", fn(_) { cancel_scroll_restore() }),
            )
            extra_subs.push(et.on("scroll", fn(_) { save_current_scroll() }))
          }
          extra_subs.push(
            et.on("pagehide", fn(_) {
              flush_pending_replace()
              save_current_scroll()
            }),
          )
        } catch {
          _ => ()
        }
      }
      let doc_et : @Event.EventTarget = doc.as_any().cast()
      extra_subs.push(
        doc_et.on("visibilitychange", fn(_) {
          let state_any = doc.as_any().get_prop("visibilityState")
          let is_hidden = !@JsRuntime.is_nullish(state_any) &&
            state_any.to_string() == "hidden"
          match active_rt.val {
            Some(cur_rt) => cur_rt.set_visible(!is_hidden)
            None => ()
          }
        }),
      )
      if intercept_links {
        extra_subs.push(
          container
          .as_event_target()
          .on("click", fn(raw_ev) {
            let ev_any = @JsRuntime.any(raw_ev)
            let prevented : Bool = if @JsRuntime.is_nullish(
                ev_any.get_prop("defaultPrevented"),
              ) {
              false
            } else {
              ev_any.get_prop("defaultPrevented").cast()
            }
            if prevented {
              return
            }
            let btn_any = ev_any.get_prop("button")
            let btn : Int32 = if @JsRuntime.is_nullish(btn_any) {
              0
            } else {
              btn_any.cast()
            }
            if btn != 0 {
              return
            }
            for mod_key in ["metaKey", "ctrlKey", "shiftKey", "altKey"] {
              let m_any = ev_any.get_prop(mod_key)
              if !@JsRuntime.is_nullish(m_any) {
                let pressed : Bool = m_any.cast()
                if pressed {
                  return
                }
              }
            }
            let target_el : @Dom.Element? = match raw_ev.target() {
              Some(t) => {
                let tn : @Dom.Node = @JsRuntime.any(t).cast()
                if tn.node_type() == 1 {
                  Some(tn.as_any().cast())
                } else {
                  match tn.parent_node() {
                    Some(pn) if pn.node_type() == 1 => Some(pn.as_any().cast())
                    _ => None
                  }
                }
              }
              None => None
            }
            match target_el {
              Some(el) => {
                let anchor = el.closest("a[href]") catch { _ => None }
                match anchor {
                  Some(a) => {
                    let has_download = a.has_attribute("download") catch {
                      _ => false
                    }
                    let has_no_router = a.has_attribute("data-no-router") catch {
                      _ => false
                    }
                    let target_attr = a.get_attribute("target") catch {
                      _ => None
                    }
                    let target_blocks_router = match target_attr {
                      None => false
                      Some(t) => t != "" && t.to_lower() != "_self"
                    }
                    if has_download || has_no_router || target_blocks_router {
                      return
                    }
                    let href = (a.get_attribute("href") catch { _ => None }).unwrap_or(
                      "",
                    )
                    if @Ui.is_dangerous_url(href) {
                      raw_ev.prevent_default() catch {
                        _ => ()
                      }
                      return
                    }
                    match same_origin_router_path_native(href) {
                      Some(next_path) => {
                        raw_ev.prevent_default() catch {
                          _ => ()
                        }
                        match active_rt.val {
                          Some(cur_rt) => {
                            if cur_rt.check_router_blocked("push", next_path) {
                              return
                            }
                            flush_pending_replace()
                            save_current_scroll()
                            if has_browser_window() {
                              let next_st = if scroll_restoration {
                                make_fresh_scroll_state()
                              } else {
                                @JsRuntime.undefined()
                              }
                              @Window.history().push_state(
                                next_st,
                                "",
                                url=next_path,
                              ) catch {
                                _ => ()
                              }
                            }
                            last_non_hash_url.val = strip_url_hash_native(
                              next_path,
                            )
                            cur_rt.notify_url(next_path)
                            apply_scroll_for_push(next_path)
                          }
                          None => ()
                        }
                      }
                      None => ()
                    }
                  }
                  None => ()
                }
              }
              None => ()
            }
          }),
        )
      }
    }
  }
  let pump_pending_async = fn(
    root : @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
  ) -> Unit {
    if disposed.val || pumping_async.val || !root.runtime().has_pending_async() {
      return
    }
    pumping_async.val = true
    @JsRuntime.run_async(() => {
      while !disposed.val && root.runtime().has_pending_async() {
        root.settle()
      }
      pumping_async.val = false
    })
  }
  let on_flush = fn() -> Unit {
    match root_ref.val {
      Some(root) => {
        if sync_head {
          head_sync.sync(root.resolved_head())
        }
        pump_pending_async(root)
        match active_rt.val {
          Some(cur_rt) => ignore(cur_rt)
          None => ()
        }
      }
      None => ()
    }
    match pending_push_scroll.val {
      Some(next_url) => {
        pending_push_scroll.val = None
        apply_scroll_for_push(next_url)
      }
      None => ()
    }
  }
  let on_dispose = fn() -> Unit {
    disposed.val = true
    flush_pending_replace()
    cancel_scroll_restore()
    if has_browser_window() {
      match prev_scroll_restoration.val {
        Some(prev_sr) =>
          @Window.history().set_scroll_restoration(prev_sr) catch {
            _ => ()
          }
        None => ()
      }
    }
    match beforeunload_sub.val {
      Some(s) => {
        s.cancel()
        beforeunload_sub.val = None
      }
      None => ()
    }
    for s in extra_subs {
      s.cancel()
    }
    extra_subs.clear()
    if sync_head {
      head_sync.dispose()
    }
    active_rt.val = None
    root_ref.val = None
  }
  {
    on_host_effect,
    on_runtime,
    on_flush,
    on_dispose,
    bind_root: fn(r) {
      root_ref.val = Some(r)
      if sync_head {
        head_sync.sync(r.resolved_head())
      }
      pump_pending_async(r)
    },
  }
}

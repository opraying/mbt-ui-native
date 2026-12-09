///|
fn[Msg, R] apply_style_props(
  builder : @Ui.ViewBuilder[Msg, R],
  class? : String,
) -> @Ui.ViewBuilder[Msg, R] {
  let mut b = builder
  match class {
    Some(c) if !c.is_empty() => {
      b = b.prop_str("class", c)
      if !c.contains("appearance-auto") {
        b = b.prop_str("chrome", encode_chrome_mode(Styled))
      }
    }
    _ => ()
  }
  b
}

///|
fn[Msg, R] apply_identity(
  builder : @Ui.ViewBuilder[Msg, R],
  key : String?,
  testid : String?,
  ref_ : @Ui.ElemRef[Unit]?,
  tooltip : String?,
  disabled : Bool?,
) -> @Ui.ViewBuilder[Msg, R] {
  let mut b = builder
  match key {
    Some(k) if !k.is_empty() => b = b.key(k)
    _ => ()
  }
  match testid {
    Some(id) if !id.is_empty() =>
      b = b.attr("data-testid", id).prop_str("testid", id)
    _ => ()
  }
  match ref_ {
    Some(r) => b = b.ref_(r)
    Option::None => ()
  }
  match tooltip {
    Some(t) => b = b.attr("title", t).prop_str("tooltip", t)
    Option::None => ()
  }
  match disabled {
    Some(d) => b = b.bool_attr("disabled", d).prop_bool("disabled", d)
    Option::None => ()
  }
  b
}

///|
fn parse_scroll_pair(raw : String) -> (Double, Double)? {
  let parts : Array[StringView] = []
  for part in raw.split(",") {
    parts.push(part)
  }
  if parts.length() != 2 {
    return Option::None
  }
  match (parse_double_view(parts[0]), parse_double_view(parts[1])) {
    (Some(x), Some(y)) => Some((x, y))
    _ => Option::None
  }
}

///|
fn[Msg, R] apply_layout(
  builder : @Ui.ViewBuilder[Msg, R],
  padding? : Insets,
  spacing? : Double,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
  fill_cross? : Bool,
  align? : Align,
  justify? : Justify,
  wrap? : WrapMode,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  min_height? : Double,
  max_height? : Double,
  surface? : SurfaceToken,
  corner_radius? : Double,
  border? : Bool,
  titlebar_safe_area? : Bool,
) -> @Ui.ViewBuilder[Msg, R] {
  let mut b = builder
  match padding {
    Some(p) =>
      b = b
        .prop_num("pad_top", p.top)
        .prop_num("pad_right", p.right)
        .prop_num("pad_bottom", p.bottom)
        .prop_num("pad_left", p.left)
    Option::None => ()
  }
  match spacing {
    Some(s) => b = b.prop_num("spacing", s)
    Option::None => ()
  }
  match grow {
    Some(g) => b = b.prop_bool("grow", g)
    Option::None => ()
  }
  match flex_grow {
    Some(fg) => b = b.prop_num("flex_grow", fg)
    Option::None => ()
  }
  match flex_shrink {
    Some(fs) => b = b.prop_num("flex_shrink", fs)
    Option::None => ()
  }
  match fill_cross {
    Some(fc) => b = b.prop_bool("fill_cross", fc)
    Option::None => ()
  }
  match align {
    Some(a) => b = b.prop_str("align", a.to_token())
    Option::None => ()
  }
  match justify {
    Some(j) => b = b.prop_str("justify", j.to_token())
    Option::None => ()
  }
  match wrap {
    Some(w) => b = b.prop_str("wrap", w.to_token())
    Option::None => ()
  }
  match width {
    Some(w) => b = b.prop_num("width", w)
    Option::None => ()
  }
  match height {
    Some(h) => b = b.prop_num("height", h)
    Option::None => ()
  }
  match min_width {
    Some(mw) => b = b.prop_num("min_width", mw)
    Option::None => ()
  }
  match max_width {
    Some(mw) => b = b.prop_num("max_width", mw)
    Option::None => ()
  }
  match min_height {
    Some(mh) => b = b.prop_num("min_height", mh)
    Option::None => ()
  }
  match max_height {
    Some(mh) => b = b.prop_num("max_height", mh)
    Option::None => ()
  }
  match surface {
    Some(s) => b = b.prop_str("surface", s.to_token())
    Option::None => ()
  }
  match corner_radius {
    Some(r) => b = b.prop_num("corner_radius", r)
    Option::None => ()
  }
  match border {
    Some(flag) => b = b.prop_bool("border", flag)
    Option::None => ()
  }
  match titlebar_safe_area {
    Some(flag) => b = b.prop_bool("titlebar_safe_area", flag)
    Option::None => ()
  }
  b
}

///|
/// Vertical stack layout container (`ui:vstack`).
pub fn[Msg, R] vstack(
  spacing? : Double,
  padding? : Insets,
  align? : Align,
  justify? : Justify,
  wrap? : WrapMode,
  fill_cross? : Bool,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  min_height? : Double,
  max_height? : Double,
  surface? : SurfaceToken,
  corner_radius? : Double,
  border? : Bool,
  titlebar_safe_area? : Bool,
  window_drag? : Bool,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  let mut b = apply_style_props(
    apply_identity(
      apply_layout(
        @Ui.ViewBuilder::make(VStack.tag()),
        padding?,
        spacing?,
        grow?,
        flex_grow?,
        flex_shrink?,
        fill_cross?,
        align?,
        justify?,
        wrap?,
        width?,
        height?,
        min_width?,
        max_width?,
        min_height?,
        max_height?,
        surface?,
        corner_radius?,
        border?,
        titlebar_safe_area?,
      ),
      key,
      testid,
      ref_,
      tooltip,
      Option::None,
    ),
    class?,
  )
  match window_drag {
    Some(true) => b = b.prop_bool("__window_drag", true)
    _ => ()
  }
  b.children(children)
}

///|
/// Horizontal stack layout container (`ui:hstack`).
pub fn[Msg, R] hstack(
  spacing? : Double,
  padding? : Insets,
  align? : Align,
  justify? : Justify,
  wrap? : WrapMode,
  fill_cross? : Bool,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  min_height? : Double,
  max_height? : Double,
  surface? : SurfaceToken,
  corner_radius? : Double,
  border? : Bool,
  titlebar_safe_area? : Bool,
  window_drag? : Bool,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  let mut b = apply_style_props(
    apply_identity(
      apply_layout(
        @Ui.ViewBuilder::make(HStack.tag()),
        padding?,
        spacing?,
        grow?,
        flex_grow?,
        flex_shrink?,
        fill_cross?,
        align?,
        justify?,
        wrap?,
        width?,
        height?,
        min_width?,
        max_width?,
        min_height?,
        max_height?,
        surface?,
        corner_radius?,
        border?,
        titlebar_safe_area?,
      ),
      key,
      testid,
      ref_,
      tooltip,
      Option::None,
    ),
    class?,
  )
  match window_drag {
    Some(true) => b = b.prop_bool("__window_drag", true)
    _ => ()
  }
  b.children(children)
}

///|
/// Layered overlay stack container (`ui:zstack`).
pub fn[Msg, R] zstack(
  padding? : Insets,
  align? : Align,
  justify? : Justify,
  wrap? : WrapMode,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  min_height? : Double,
  max_height? : Double,
  surface? : SurfaceToken,
  corner_radius? : Double,
  border? : Bool,
  titlebar_safe_area? : Bool,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  let b = apply_style_props(
    apply_identity(
      apply_layout(
        @Ui.ViewBuilder::make(ZStack.tag()),
        padding?,
        grow?,
        flex_grow?,
        flex_shrink?,
        align?,
        justify?,
        wrap?,
        width?,
        height?,
        min_width?,
        max_width?,
        min_height?,
        max_height?,
        surface?,
        corner_radius?,
        border?,
        titlebar_safe_area?,
      ),
      key,
      testid,
      ref_,
      tooltip,
      Option::None,
    ),
    class?,
  )
  b.children(children)
}

///|
/// CSS Grid layout container (`ui:grid`).
pub fn[Msg, R] grid(
  columns~ : ArrayView[GridTrack],
  rows? : ArrayView[GridTrack],
  row_gap? : Double,
  column_gap? : Double,
  padding? : Insets,
  align? : Align,
  justify? : Justify,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  min_height? : Double,
  max_height? : Double,
  surface? : SurfaceToken,
  corner_radius? : Double,
  border? : Bool,
  titlebar_safe_area? : Bool,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(Grid.tag()).prop_str(
    "grid_columns",
    encode_grid_tracks(columns),
  )
  match rows {
    Some(rs) => b = b.prop_str("grid_rows", encode_grid_tracks(rs))
    Option::None => ()
  }
  match row_gap {
    Some(rg) => b = b.prop_num("row_gap", rg)
    Option::None => ()
  }
  match column_gap {
    Some(cg) => b = b.prop_num("column_gap", cg)
    Option::None => ()
  }
  b = apply_style_props(
    apply_identity(
      apply_layout(
        b,
        padding?,
        grow?,
        flex_grow?,
        flex_shrink?,
        align?,
        justify?,
        width?,
        height?,
        min_width?,
        max_width?,
        min_height?,
        max_height?,
        surface?,
        corner_radius?,
        border?,
        titlebar_safe_area?,
      ),
      key,
      testid,
      ref_,
      tooltip,
      Option::None,
    ),
    class?,
  )
  b.children(children)
}

///|
/// Scrollable viewport container (`ui:scroll`).
pub fn[Msg, R] scroll(
  spacing? : Double,
  padding? : Insets,
  horizontal? : Bool,
  on_scroll? : (Double, Double) -> Msg,
  align? : Align,
  justify? : Justify,
  wrap? : WrapMode,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  min_height? : Double,
  max_height? : Double,
  surface? : SurfaceToken,
  corner_radius? : Double,
  border? : Bool,
  titlebar_safe_area? : Bool,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  let mut b = apply_style_props(
    apply_identity(
      apply_layout(
        @Ui.ViewBuilder::make(Scroll.tag()),
        padding?,
        spacing?,
        grow?,
        flex_grow?,
        flex_shrink?,
        align?,
        justify?,
        wrap?,
        width?,
        height?,
        min_width?,
        max_width?,
        min_height?,
        max_height?,
        surface?,
        corner_radius?,
        border?,
        titlebar_safe_area?,
      ),
      key,
      testid,
      ref_,
      tooltip,
      Option::None,
    ),
    class?,
  )
  match horizontal {
    Some(h) => b = b.prop_bool("horizontal", h)
    Option::None => ()
  }
  match on_scroll {
    Some(f) =>
      b = b.on_with("scroll", fn(p) {
        match parse_scroll_pair(p.value()) {
          Some((x, y)) => Some(f(x, y))
          Option::None => Option::None
        }
      })
    Option::None => ()
  }
  b.children(children)
}

///|
/// Flexible spacer separating siblings inside stacks (`ui:spacer`).
pub fn[Msg, R] spacer(
  grow~ : Bool = true,
  width? : Double,
  height? : Double,
  min_width? : Double,
  min_height? : Double,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  let b = apply_identity(
    apply_layout(
      @Ui.ViewBuilder::make(Spacer.tag()),
      grow~,
      width?,
      height?,
      min_width?,
      min_height?,
    ),
    key,
    testid,
    Option::None,
    Option::None,
    Option::None,
  )
  b.to_node()
}

///|
/// Hairline visual separator (`ui:divider`).
pub fn[Msg, R] divider(
  vertical~ : Bool = false,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  let b = apply_identity(
    @Ui.ViewBuilder::make(Divider.tag())
    .attr("role", "separator")
    .prop_bool("vertical", vertical),
    key,
    testid,
    Option::None,
    Option::None,
    Option::None,
  )
  b.to_node()
}

///|
/// Native popover trigger hosting floating `children` when `open` is `true` (`ui:popover`).
pub fn[Msg, R] popover(
  open~ : Bool,
  on_toggle~ : Msg,
  on_dismiss~ : Msg,
  title? : String,
  symbol? : String,
  variant? : String,
  anchor_width? : Double,
  width? : Double,
  height? : Double,
  surface? : SurfaceToken,
  corner_radius? : Double,
  disabled? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(NativeKind::Popover.tag())
    .attr("role", "dialog")
    .prop_bool("open", open)
    .on_click(on_toggle)
    .on("dismiss", on_dismiss)
  match title {
    Some(t) => b = b.attr("aria-label", t).prop_str("title", t)
    Option::None => ()
  }
  match symbol {
    Some(s) => b = b.prop_str("symbol", s)
    Option::None => ()
  }
  match variant {
    Some(v) => b = b.prop_str("variant", v)
    Option::None => ()
  }
  match anchor_width {
    Some(aw) => b = b.prop_num("anchor_width", aw)
    Option::None => ()
  }
  b = apply_identity(
    apply_layout(b, width?, height?, surface?, corner_radius?),
    key,
    testid,
    ref_,
    tooltip,
    disabled,
  )
  b.children(children)
}

///|
/// Single-line read-only native text label (`ui:label`).
pub fn[Msg, R] label(
  text : String,
  role? : TextRole,
  font_size? : Double,
  weight? : FontWeight,
  color? : ColorToken,
  surface? : SurfaceToken,
  padding? : Insets,
  corner_radius? : Double,
  align? : Align,
  justify? : Justify,
  wrap? : WrapMode,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
  width? : Double,
  min_width? : Double,
  max_width? : Double,
  max_height? : Double,
  titlebar_safe_area? : Bool,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(Label.tag()).prop_str("text", text)
  match role {
    Some(r) => b = b.prop_str("text_role", r.to_token())
    Option::None => ()
  }
  match font_size {
    Some(sz) => b = b.prop_num("font_size", sz)
    Option::None => ()
  }
  match weight {
    Some(w) => b = b.prop_str("font_weight", w.to_token())
    Option::None => ()
  }
  match color {
    Some(c) => b = b.prop_str("color", c.to_token())
    Option::None => ()
  }
  b = apply_style_props(
    apply_identity(
      apply_layout(
        b,
        padding?,
        grow?,
        flex_grow?,
        flex_shrink?,
        align?,
        justify?,
        wrap?,
        width?,
        min_width?,
        max_width?,
        max_height?,
        surface?,
        corner_radius?,
        titlebar_safe_area?,
      ),
      key,
      testid,
      ref_,
      tooltip,
      Option::None,
    ),
    class?,
  )
  b.text_child(text)
}

///|
/// Multi-line wrapping native text paragraph (`ui:paragraph`).
pub fn[Msg, R] paragraph(
  text : String,
  role? : TextRole,
  font_size? : Double,
  weight? : FontWeight,
  color? : ColorToken,
  selectable? : Bool,
  align? : Align,
  justify? : Justify,
  wrap? : WrapMode,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
  width? : Double,
  min_width? : Double,
  max_width? : Double,
  max_height? : Double,
  titlebar_safe_area? : Bool,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(Paragraph.tag()).prop_str("text", text)
  match role {
    Some(r) => b = b.prop_str("text_role", r.to_token())
    Option::None => ()
  }
  match font_size {
    Some(sz) => b = b.prop_num("font_size", sz)
    Option::None => ()
  }
  match weight {
    Some(w) => b = b.prop_str("font_weight", w.to_token())
    Option::None => ()
  }
  match color {
    Some(c) => b = b.prop_str("color", c.to_token())
    Option::None => ()
  }
  match selectable {
    Some(sel) => b = b.prop_bool("selectable", sel)
    Option::None => ()
  }
  b = apply_style_props(
    apply_identity(
      apply_layout(
        b,
        grow?,
        flex_grow?,
        flex_shrink?,
        align?,
        justify?,
        wrap?,
        width?,
        min_width?,
        max_width?,
        max_height?,
        titlebar_safe_area?,
      ),
      key,
      testid,
      ref_,
      tooltip,
      Option::None,
    ),
    class?,
  )
  b.text_child(text)
}

///|
/// Styled span run inside `@UiNative.rich_text`.
#derive(Eq, Debug)
pub(all) struct TextRun {
  text : String
  class : String
}

///|
/// Construct a `TextRun` with optional Tailwind classes overriding the parent
/// `rich_text` paragraph style (for example `"font-mono text-xs text-foreground"`).
pub fn text_run(text : String, class~ : String = "") -> TextRun {
  { text, class, }
}

///|
/// Resolved per-run visual styling transmitted from `UiNativeReconciler` to native
/// backends (`AppKit`) via `CustomProp("__rich_resolved", Str(...))`.
#derive(Eq, Debug)
pub(all) struct ResolvedRichRun {
  text : String
  font_size : Double
  font_weight : Int32
  italic : Bool
  font_family : String
  fg_r : Int32
  fg_g : Int32
  fg_b : Int32
  fg_a : Int32
  bg_r : Int32
  bg_g : Int32
  bg_b : Int32
  bg_a : Int32
  decoration : Int32
  letter_spacing : Double
  text_transform : Int32
}

///|
fn write_lp_str(buf : StringBuilder, s : String) -> Unit {
  buf.write_string(s.length().to_string())
  buf.write_char(':')
  buf.write_string(s)
}

///|
fn read_lp_int(raw : String, start : Int32, delim : Int32) -> (Int32, Int32)? {
  let len = raw.length()
  let mut i = start
  let mut sign = 1
  if i < len && raw.unsafe_get(i) == 45 {
    sign = -1
    i += 1
  }
  let mut val = 0
  let mut digits = 0
  while i < len {
    let cu = raw.unsafe_get(i).to_int()
    if cu >= 48 && cu <= 57 {
      val = val * 10 + (cu - 48)
      digits += 1
      i += 1
    } else if cu == delim && digits > 0 {
      return Some((sign * val, i + 1))
    } else {
      return None
    }
  }
  None
}

///|
fn read_lp_str(raw : String, start : Int32) -> (String, Int32)? {
  match read_lp_int(raw, start, 58) {
    Some((n, pos)) if n >= 0 && pos + n <= raw.length() => {
      let buf = StringBuilder()
      let mut i = pos
      let end = pos + n
      while i < end {
        let cu = raw.unsafe_get(i)
        if cu >= 0xD800 && cu <= 0xDBFF && i + 1 < end {
          let lo = raw.unsafe_get(i + 1)
          if lo >= 0xDC00 && lo <= 0xDFFF {
            let full = 0x10000 +
              ((cu.to_int() - 0xD800) << 10) +
              (lo.to_int() - 0xDC00)
            buf.write_char(full.unsafe_to_char())
            i += 2
            continue
          }
        }
        buf.write_char(cu.to_int().unsafe_to_char())
        i += 1
      }
      Some((buf.to_string(), end))
    }
    _ => None
  }
}

///|
fn read_lp_token(
  raw : String,
  start : Int32,
  delim : Int32,
) -> (String, Int32)? {
  let len = raw.length()
  let mut i = start
  let buf = StringBuilder()
  while i < len {
    let cu = raw.unsafe_get(i).to_int()
    if cu == delim {
      return Some((buf.to_string(), i + 1))
    }
    buf.write_char(cu.unsafe_to_char())
    i += 1
  }
  None
}

///|
/// Losslessly encode `TextRun` array using length-prefixed UTF-16 code-unit tokens.
pub fn encode_rich_runs(runs : ArrayView[TextRun]) -> String {
  let buf = StringBuilder()
  buf.write_string(runs.length().to_string())
  buf.write_char('\n')
  for r in runs {
    write_lp_str(buf, r.text)
    write_lp_str(buf, r.class)
  }
  buf.to_string()
}

///|
/// Decode length-prefixed `TextRun` payload emitted by `encode_rich_runs`.
pub fn decode_rich_runs(raw : String) -> Array[TextRun] {
  match read_lp_int(raw, 0, 10) {
    Some((count, pos0)) if count >= 0 => {
      let mut pos = pos0
      let out : Array[TextRun] = []
      for _ in 0..<count {
        match read_lp_str(raw, pos) {
          Some((text, p1)) =>
            match read_lp_str(raw, p1) {
              Some((cls, p2)) => {
                out.push({ text, class: cls, })
                pos = p2
              }
              None => return []
            }
          None => return []
        }
      }
      if pos == raw.length() {
        out
      } else {
        []
      }
    }
    _ => []
  }
}

///|
/// Encode resolved `ResolvedRichRun` array for native host consumption.
pub fn encode_resolved_rich_runs(runs : ArrayView[ResolvedRichRun]) -> String {
  let buf = StringBuilder()
  buf.write_string(runs.length().to_string())
  buf.write_char('\n')
  for r in runs {
    buf.write_string(r.font_size.to_string())
    buf.write_char(',')
    buf.write_string(r.font_weight.to_string())
    buf.write_char(',')
    buf.write_char(if r.italic { '1' } else { '0' })
    buf.write_char(',')
    buf.write_string(r.fg_r.to_string())
    buf.write_char(',')
    buf.write_string(r.fg_g.to_string())
    buf.write_char(',')
    buf.write_string(r.fg_b.to_string())
    buf.write_char(',')
    buf.write_string(r.fg_a.to_string())
    buf.write_char(',')
    buf.write_string(r.bg_r.to_string())
    buf.write_char(',')
    buf.write_string(r.bg_g.to_string())
    buf.write_char(',')
    buf.write_string(r.bg_b.to_string())
    buf.write_char(',')
    buf.write_string(r.bg_a.to_string())
    buf.write_char(',')
    buf.write_string(r.decoration.to_string())
    buf.write_char(',')
    buf.write_string(r.letter_spacing.to_string())
    buf.write_char(',')
    buf.write_string(r.text_transform.to_string())
    buf.write_char('|')
    write_lp_str(buf, r.font_family)
    write_lp_str(buf, r.text)
  }
  buf.to_string()
}

///|
/// Decode resolved `ResolvedRichRun` payload emitted by `encode_resolved_rich_runs`.
pub fn decode_resolved_rich_runs(raw : String) -> Array[ResolvedRichRun] {
  match read_lp_int(raw, 0, 10) {
    Some((count, pos0)) if count >= 0 => {
      let mut pos = pos0
      let out : Array[ResolvedRichRun] = []
      for _ in 0..<count {
        guard read_lp_token(raw, pos, 44) is Some((fs_s, p1)) else { return [] }
        guard parse_double_wire(fs_s[:]) is Some(font_size) else { return [] }
        guard read_lp_int(raw, p1, 44) is Some((font_weight, p2)) else {
          return []
        }
        guard read_lp_int(raw, p2, 44) is Some((it_i, p3)) else { return [] }
        guard read_lp_int(raw, p3, 44) is Some((fg_r, p4)) else { return [] }
        guard read_lp_int(raw, p4, 44) is Some((fg_g, p5)) else { return [] }
        guard read_lp_int(raw, p5, 44) is Some((fg_b, p6)) else { return [] }
        guard read_lp_int(raw, p6, 44) is Some((fg_a, p7)) else { return [] }
        guard read_lp_int(raw, p7, 44) is Some((bg_r, p8)) else { return [] }
        guard read_lp_int(raw, p8, 44) is Some((bg_g, p9)) else { return [] }
        guard read_lp_int(raw, p9, 44) is Some((bg_b, p10)) else { return [] }
        guard read_lp_int(raw, p10, 44) is Some((bg_a, p11)) else { return [] }
        guard read_lp_int(raw, p11, 44) is Some((decoration, p12)) else {
          return []
        }
        guard read_lp_token(raw, p12, 44) is Some((ls_s, p13)) else {
          return []
        }
        guard parse_double_wire(ls_s[:]) is Some(letter_spacing) else {
          return []
        }
        guard read_lp_int(raw, p13, 124) is Some((text_transform, p14)) else {
          return []
        }
        guard read_lp_str(raw, p14) is Some((font_family, p15)) else {
          return []
        }
        guard read_lp_str(raw, p15) is Some((text, p16)) else { return [] }
        out.push({
          text,
          font_size,
          font_weight,
          italic: it_i != 0,
          font_family,
          fg_r,
          fg_g,
          fg_b,
          fg_a,
          bg_r,
          bg_g,
          bg_b,
          bg_a,
          decoration,
          letter_spacing,
          text_transform,
        })
        pos = p16
      }
      if pos == raw.length() {
        out
      } else {
        []
      }
    }
    _ => []
  }
}

///|
/// Inline rich-text paragraph with mixed styled spans (`ui:paragraph` + `__rich_runs`),
/// sharing one CSS line-box formatting context so inline `<code>`/`<strong>` runs wrap
/// seamlessly without orphan punctuation.
pub fn[Msg, R] rich_text(
  runs : ArrayView[TextRun],
  class? : String,
  selectable? : Bool,
  align? : Align,
  wrap? : WrapMode,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
  width? : Double,
  min_width? : Double,
  max_width? : Double,
  max_height? : Double,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let plain = StringBuilder()
  for r in runs {
    plain.write_string(r.text)
  }
  let plain_text = plain.to_string()
  let mut b = @Ui.ViewBuilder::make(Paragraph.tag())
    .prop_str("text", plain_text)
    .prop_str("__rich_runs", encode_rich_runs(runs))
  match selectable {
    Some(sel) => b = b.prop_bool("selectable", sel)
    Option::None => ()
  }
  b = apply_style_props(
    apply_identity(
      apply_layout(
        b,
        grow?,
        flex_grow?,
        flex_shrink?,
        align?,
        wrap?,
        width?,
        min_width?,
        max_width?,
        max_height?,
      ),
      key,
      testid,
      ref_,
      tooltip,
      Option::None,
    ),
    class?,
  )
  b.text_child(plain_text)
}

///|
/// Named vector symbol icon (`ui:icon`, e.g. SF Symbols / freedesktop icon names).
pub fn[Msg, R] icon(
  symbol : String,
  size? : Double,
  color? : ColorToken,
  width? : Double,
  height? : Double,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(Icon.tag())
    .attr("role", "img")
    .attr("aria-label", symbol)
    .prop_str("symbol", symbol)
  match size {
    Some(sz) => b = b.prop_num("font_size", sz)
    Option::None => ()
  }
  match color {
    Some(c) => b = b.prop_str("color", c.to_token())
    Option::None => ()
  }
  b = apply_identity(
    apply_layout(b, width?, height?),
    key,
    testid,
    ref_,
    tooltip,
    Option::None,
  )
  b.to_node()
}

///|
/// Native push / plain / accent button (`ui:button`).
pub fn[Msg, R] button(
  title : String,
  on_press~ : Msg,
  symbol? : String,
  variant? : String,
  color? : ColorToken,
  surface? : SurfaceToken,
  corner_radius? : Double,
  width? : Double,
  height? : Double,
  min_width? : Double,
  min_height? : Double,
  grow? : Bool,
  disabled? : Bool,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(Button.tag())
    .attr("role", "button")
    .attr("aria-label", title)
    .prop_str("title", title)
    .on_click(on_press)
  match symbol {
    Some(s) => b = b.prop_str("symbol", s)
    Option::None => ()
  }
  match variant {
    Some(v) => b = b.prop_str("variant", v)
    Option::None => ()
  }
  match color {
    Some(c) => b = b.prop_str("color", c.to_token())
    Option::None => ()
  }
  b = apply_style_props(
    apply_identity(
      apply_layout(
        b,
        grow?,
        width?,
        height?,
        min_width?,
        min_height?,
        surface?,
        corner_radius?,
      ),
      key,
      testid,
      ref_,
      tooltip,
      disabled,
    ),
    class?,
  )
  b.text_child(title)
}

///|
/// Clickable horizontal row container (`ui:row_button`), e.g. for navigation lists.
pub fn[Msg, R] row_button(
  on_press~ : Msg,
  selected? : Bool,
  spacing? : Double,
  padding? : Insets,
  align? : Align,
  justify? : Justify,
  wrap? : WrapMode,
  fill_cross? : Bool,
  surface? : SurfaceToken,
  corner_radius? : Double,
  border? : Bool,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  min_height? : Double,
  max_height? : Double,
  grow? : Bool,
  flex_grow? : Double,
  flex_shrink? : Double,
  titlebar_safe_area? : Bool,
  disabled? : Bool,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(RowButton.tag())
    .attr("role", "button")
    .on_click(on_press)
  match selected {
    Some(sel) =>
      b = b
        .attr("aria-selected", if sel { "true" } else { "false" })
        .prop_bool("checked", sel)
    Option::None => ()
  }
  let resolved_surface : SurfaceToken? = match (surface, selected) {
    (Some(s), _) => Some(s)
    (Option::None, Some(true)) => Some(SelectedRow)
    _ => Option::None
  }
  b = apply_style_props(
    apply_identity(
      apply_layout(
        b,
        padding?,
        spacing?,
        grow?,
        flex_grow?,
        flex_shrink?,
        fill_cross?,
        align?,
        justify?,
        wrap?,
        width?,
        height?,
        min_width?,
        max_width?,
        min_height?,
        max_height?,
        surface?=resolved_surface,
        corner_radius?,
        border?,
        titlebar_safe_area?,
      ),
      key,
      testid,
      ref_,
      tooltip,
      disabled,
    ),
    class?,
  )
  b.children(children)
}

///|
/// Controlled native checkbox (`ui:checkbox`).
pub fn[Msg, R] checkbox(
  title : String,
  checked~ : Bool,
  on_change~ : (Bool) -> Msg,
  font_size? : Double,
  color? : ColorToken,
  disabled? : Bool,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(Checkbox.tag())
    .attr("role", "checkbox")
    .attr("aria-label", title)
    .attr("aria-checked", if checked { "true" } else { "false" })
    .prop_str("title", title)
    .prop_bool("checked", checked)
    .on_checked(on_change)
  match font_size {
    Some(sz) => b = b.prop_num("font_size", sz)
    Option::None => ()
  }
  match color {
    Some(c) => b = b.prop_str("color", c.to_token())
    Option::None => ()
  }
  b = apply_style_props(
    apply_identity(b, key, testid, ref_, tooltip, disabled),
    class?,
  )
  b.text_child(title)
}

///|
/// Controlled native toggle switch (`ui:switch`).
pub fn[Msg, R] switch(
  checked~ : Bool,
  on_change~ : (Bool) -> Msg,
  title? : String,
  disabled? : Bool,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(Switch.tag())
    .attr("role", "switch")
    .attr("aria-checked", if checked { "true" } else { "false" })
    .prop_bool("checked", checked)
    .on_checked(on_change)
  match title {
    Some(t) => b = b.attr("aria-label", t).prop_str("title", t)
    Option::None => ()
  }
  b = apply_style_props(
    apply_identity(b, key, testid, ref_, tooltip, disabled),
    class?,
  )
  match title {
    Some(t) => b.text_child(t)
    Option::None => b.to_node()
  }
}

///|
/// Controlled segmented picker (`ui:segmented`) taking `(id, label)` pairs.
pub fn[Msg, R] segmented(
  items : ArrayView[(String, String)],
  selected~ : String,
  on_change~ : (String) -> Msg,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  grow? : Bool,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let b = apply_style_props(
    apply_identity(
      apply_layout(
        @Ui.ViewBuilder::make(Segmented.tag())
        .attr("role", "radiogroup")
        .prop_str("items", encode_items(items))
        .prop_str("selected", selected)
        .on_with("change", fn(p) { Some(on_change(p.value())) }),
        grow?,
        width?,
        height?,
      ),
      key,
      testid,
      ref_,
      tooltip,
      disabled,
    ),
    class?,
  )
  b.to_node()
}

///|
/// Button opening a native popup menu (`ui:menu_button`) with `(id, label)` items.
///
/// Use `("---", "---")` to insert a native separator, prefix an id with
/// `"__disabled:"` for a disabled item, and pass `selected` to mark the active
/// item on AppKit.
pub fn[Msg, R] menu_button(
  title : String,
  items : ArrayView[(String, String)],
  on_select~ : (String) -> Msg,
  selected? : String,
  symbol? : String,
  variant? : String,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(MenuButton.tag())
    .attr("role", "button")
    .attr("aria-label", title)
    .prop_str("title", title)
    .prop_str("items", encode_items(items))
    .on_with("select", fn(p) { Some(on_select(p.value())) })
  match selected {
    Some(sel) => b = b.prop_str("selected", sel)
    Option::None => ()
  }
  match symbol {
    Some(s) => b = b.prop_str("symbol", s)
    Option::None => ()
  }
  match variant {
    Some(v) => b = b.prop_str("variant", v)
    Option::None => ()
  }
  b = apply_style_props(
    apply_identity(
      apply_layout(b, width?, height?),
      key,
      testid,
      ref_,
      tooltip,
      disabled,
    ),
    class?,
  )
  b.text_child(title)
}

///|
/// Controlled search input (`ui:search_field`).
pub fn[Msg, R] search_field(
  value~ : String,
  on_edit~ : (String) -> Msg,
  placeholder? : String,
  on_submit? : (String) -> Msg,
  on_key_down? : (String) -> Msg?,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  min_width? : Double,
  grow? : Bool,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(SearchField.tag())
    .attr("role", "searchbox")
    .prop_str("value", value)
    .on_input(on_edit)
  match placeholder {
    Some(ph) => b = b.attr("placeholder", ph).prop_str("placeholder", ph)
    Option::None => ()
  }
  match on_submit {
    Some(f) => b = b.on_with("submit", fn(p) { Some(f(p.value())) })
    Option::None => ()
  }
  match on_key_down {
    Some(f) => b = b.on_key_down(f)
    Option::None => ()
  }
  b = apply_style_props(
    apply_identity(
      apply_layout(b, grow?, width?, height?, min_width?),
      key,
      testid,
      ref_,
      tooltip,
      disabled,
    ),
    class?,
  )
  b.to_node()
}

///|
/// Controlled single-line text input (`ui:text_field`).
pub fn[Msg, R] text_field(
  value~ : String,
  on_edit~ : (String) -> Msg,
  placeholder? : String,
  secure? : Bool,
  on_submit? : (String) -> Msg,
  on_key_down? : (String) -> Msg?,
  disabled? : Bool,
  width? : Double,
  height? : Double,
  min_width? : Double,
  grow? : Bool,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(TextField.tag())
    .attr("role", "textbox")
    .prop_str("value", value)
    .on_input(on_edit)
  match secure {
    Some(true) => b = b.attr("type", "password").prop_bool("__secure", true)
    Some(false) => b = b.prop_bool("__secure", false)
    Option::None => ()
  }
  match placeholder {
    Some(ph) => b = b.attr("placeholder", ph).prop_str("placeholder", ph)
    Option::None => ()
  }
  match on_submit {
    Some(f) => b = b.on_with("submit", fn(p) { Some(f(p.value())) })
    Option::None => ()
  }
  match on_key_down {
    Some(f) => b = b.on_key_down(f)
    Option::None => ()
  }
  b = apply_style_props(
    apply_identity(
      apply_layout(b, grow?, width?, height?, min_width?),
      key,
      testid,
      ref_,
      tooltip,
      disabled,
    ),
    class?,
  )
  b.to_node()
}

///|
/// Controlled numeric range slider (`ui:slider`).
pub fn[Msg, R] slider(
  value~ : Double,
  on_change~ : (Double) -> Msg,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  step? : Double,
  disabled? : Bool,
  width? : Double,
  grow? : Bool,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(Slider.tag())
    .attr("role", "slider")
    .prop_num("num_value", value)
    .prop_num("min", min)
    .prop_num("max", max)
    .on_with("change", fn(p) {
      match parse_double_view(p.value()) {
        Some(v) => Some(on_change(v))
        Option::None => Option::None
      }
    })
  match step {
    Some(s) => b = b.prop_num("step", s)
    Option::None => ()
  }
  b = apply_style_props(
    apply_identity(
      apply_layout(b, grow?, width?),
      key,
      testid,
      ref_,
      tooltip,
      disabled,
    ),
    class?,
  )
  b.to_node()
}

///|
/// Determinate or indeterminate progress bar (`ui:progress`).
pub fn[Msg, R] progress(
  value? : Double,
  min~ : Double = 0.0,
  max~ : Double = 1.0,
  indeterminate~ : Bool = false,
  width? : Double,
  height? : Double,
  grow? : Bool,
  class? : String,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(Progress.tag())
    .attr("role", "progressbar")
    .prop_num("min", min)
    .prop_num("max", max)
    .prop_bool("indeterminate", indeterminate)
  match value {
    Some(v) => b = b.prop_num("num_value", v)
    Option::None => ()
  }
  b = apply_style_props(
    apply_identity(
      apply_layout(b, grow?, width?, height?),
      key,
      testid,
      ref_,
      tooltip,
      Option::None,
    ),
    class?,
  )
  b.to_node()
}

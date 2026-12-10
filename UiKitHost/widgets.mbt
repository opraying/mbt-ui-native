///|
/// Hosted Layer 3 `UiKitWidgets` renderers (`kit:Icon`, `kit:MetricCard`,
/// `kit:BarChart`, `kit:StackedBar`, `kit:LineChart`, `kit:AreaChart`,
/// `kit:PieChart`, `kit:BandBarChart`, `kit:CodeView`, `kit:DiffView`,
/// `kit:MathFormula`, `kit:RichText`, `kit:MarkdownDocument`).

///|
fn parse_series_tone(raw : String) -> @UiKitWidgets.SeriesTone {
  match raw {
    "success" => SeriesSuccess
    "warning" => SeriesWarning
    "danger" => SeriesDanger
    "info" => SeriesInfo
    "muted" => SeriesMuted
    _ => SeriesAccent
  }
}

///|
fn parse_curve_kind(raw : String) -> @UiKitChart.CurveKind {
  match raw {
    "monotone" => Monotone
    _ => Linear
  }
}

///|
fn hex_nibble_u32(c : Char) -> UInt32? {
  if c >= '0' && c <= '9' {
    Some((c.to_int() - '0'.to_int()).reinterpret_as_uint())
  } else if c >= 'a' && c <= 'f' {
    Some((c.to_int() - 'a'.to_int() + 10).reinterpret_as_uint())
  } else if c >= 'A' && c <= 'F' {
    Some((c.to_int() - 'A'.to_int() + 10).reinterpret_as_uint())
  } else {
    None
  }
}

///|
fn parse_hex_u32_opt(raw : String) -> UInt32? {
  let trimmed = raw.trim().to_owned()
  if trimmed.is_empty() {
    return None
  }
  let body = match trimmed.strip_prefix("#") {
    Some(r) => r.to_owned()
    None =>
      match trimmed.strip_prefix("0x") {
        Some(r) => r.to_owned()
        None => trimmed
      }
  }
  if body.is_empty() || body.length() > 8 {
    return None
  }
  let mut acc : UInt32 = 0U
  for ch in body {
    match hex_nibble_u32(ch) {
      Some(d) => acc = (acc << 4) | d
      None => return None
    }
  }
  Some(acc)
}

///|
fn prop_json_opt_numbers(
  props : Map[String, @UiHostCore.HostPropValue],
  key : String,
) -> Array[Double?] {
  let out : Array[Double?] = []
  guard prop_str_opt(props, key) is Some(raw) else { return out }
  guard parse_json_safe(raw) is Some(Array(arr)) else { return out }
  for item in arr {
    match item {
      Number(n, ..) => out.push(Some(n))
      Null => out.push(None)
      _ => ()
    }
  }
  out
}

///|
fn prop_json_numbers(
  props : Map[String, @UiHostCore.HostPropValue],
  key : String,
) -> Array[Double] {
  let out : Array[Double] = []
  guard prop_str_opt(props, key) is Some(raw) else { return out }
  guard parse_json_safe(raw) is Some(Array(arr)) else { return out }
  for item in arr {
    match item {
      Number(n, ..) => out.push(n)
      _ => ()
    }
  }
  out
}

///|
fn prop_json_chart_slices(
  props : Map[String, @UiHostCore.HostPropValue],
  key : String,
) -> Array[(String, Double, @UiKitWidgets.SeriesTone)] {
  let out : Array[(String, Double, @UiKitWidgets.SeriesTone)] = []
  guard prop_str_opt(props, key) is Some(raw) else { return out }
  guard parse_json_safe(raw) is Some(Array(arr)) else { return out }
  for item in arr {
    match item {
      Object(obj) => {
        let lbl = match obj.get("label") {
          Some(String(s)) => s
          _ => ""
        }
        let val = match obj.get("value") {
          Some(Number(n, ..)) => n
          _ => 0.0
        }
        let tone_str = match obj.get("tone") {
          Some(String(s)) => s
          _ => "accent"
        }
        out.push((lbl, val, parse_series_tone(tone_str)))
      }
      _ => ()
    }
  }
  out
}

///|
fn prop_json_stacked_segments(
  props : Map[String, @UiHostCore.HostPropValue],
  key : String,
) -> Array[@UiKitWidgets.StackedSegment] {
  let out : Array[@UiKitWidgets.StackedSegment] = []
  guard prop_str_opt(props, key) is Some(raw) else { return out }
  guard parse_json_safe(raw) is Some(Array(arr)) else { return out }
  for item in arr {
    match item {
      Object(obj) => {
        let lbl = match obj.get("label") {
          Some(String(s)) => s
          _ => ""
        }
        let val = match obj.get("value") {
          Some(Number(n, ..)) => n
          _ => 0.0
        }
        let tone_str = match obj.get("tone") {
          Some(String(s)) => s
          _ => "accent"
        }
        let txt = match obj.get("text") {
          Some(String(s)) => s
          _ => ""
        }
        out.push(
          @UiKitWidgets.StackedSegment::new(
            lbl,
            val,
            parse_series_tone(tone_str),
            text=txt,
          ),
        )
      }
      _ => ()
    }
  }
  out
}

///|
fn[Node] render_widget_tag(
  reg : UiKitHostRegistry[Node],
  inst : KitInstance[Node],
) -> @Ui.ViewNode[Int32, @Ui.NoEnv] {
  let props = inst.props
  let id = inst.anchor_id
  let wid = prop_str(props, "testid")
  match inst.tag {
    "kit:Icon" =>
      @UiKitWidgets.icon_by_name(
        prop_str(props, "name", default="star"),
        size=prop_num(props, "size", default=20.0),
        color=parse_hex_u32_opt(prop_str(props, "color")),
        prefer_native_symbol=prop_bool(props, "prefer_native_symbol"),
        on_click=Some(fn() { reg.emit(id, "press", []) }),
        id=wid,
      )
    "kit:MetricCard" => {
      let val = prop_str(props, "value")
      @UiKitWidgets.metric_card(
        prop_str(props, "title"),
        fn() { val },
        detail=prop_str(props, "detail"),
        tone=parse_series_tone(prop_str(props, "tone")),
        selected=prop_bool(props, "selected"),
        on_press=Some(fn() { reg.emit(id, "press", []) }),
        id=wid,
      )
    }
    "kit:BarChart" => {
      let max_v = if props.contains("max_val") {
        Some(prop_num(props, "max_val"))
      } else {
        None
      }
      @UiKitWidgets.bar_chart(
        prop_json_opt_numbers(props, "values"),
        max_val=max_v,
        height=prop_num(props, "height", default=64.0),
        slots=prop_num(props, "slots", default=16.0).to_int().max(1),
        tone=parse_series_tone(prop_str(props, "tone")),
        log_scale=prop_bool(props, "log_scale"),
        id=wid,
      )
    }
    "kit:StackedBar" => {
      let max_v = if props.contains("max_val") {
        Some(prop_num(props, "max_val"))
      } else {
        None
      }
      @UiKitWidgets.stacked_bar(
        prop_json_stacked_segments(props, "segments"),
        max_val=max_v,
        legend=prop_bool(props, "legend", default=true),
        id=wid,
      )
    }
    "kit:LineChart" =>
      @UiKitWidgets.line_chart(
        prop_json_numbers(props, "xs"),
        prop_json_numbers(props, "ys"),
        width=prop_num(props, "width", default=260.0),
        height=prop_num(props, "height", default=120.0),
        curve=parse_curve_kind(prop_str(props, "curve")),
        max_points=prop_num(props, "max_points", default=120.0).to_int().max(2),
        tone=parse_series_tone(prop_str(props, "tone")),
        stroke_width=prop_num(props, "stroke_width", default=2.0),
        id=wid,
      )
    "kit:AreaChart" =>
      @UiKitWidgets.area_chart(
        prop_json_numbers(props, "xs"),
        prop_json_numbers(props, "ys"),
        width=prop_num(props, "width", default=260.0),
        height=prop_num(props, "height", default=120.0),
        curve=parse_curve_kind(prop_str(props, "curve")),
        max_points=prop_num(props, "max_points", default=120.0).to_int().max(2),
        tone=parse_series_tone(prop_str(props, "tone")),
        id=wid,
      )
    "kit:PieChart" =>
      @UiKitWidgets.pie_chart(
        prop_json_chart_slices(props, "slices"),
        size=prop_num(props, "size", default=120.0),
        inner_ratio=prop_num(props, "inner_ratio", default=0.0),
        id=wid,
      )
    "kit:BandBarChart" =>
      @UiKitWidgets.band_bar_chart(
        prop_json_chart_slices(props, "items"),
        width=prop_num(props, "width", default=260.0),
        height=prop_num(props, "height", default=120.0),
        id=wid,
      )
    "kit:CodeView" => {
      let hl = if props.contains("highlight_line") {
        Some(prop_num(props, "highlight_line").to_int())
      } else {
        None
      }
      @UiKitWidgets.code_view(
        prop_str(props, "code"),
        language=prop_str(props, "language", default="text"),
        line_height=prop_num(props, "line_height", default=20.0),
        viewport_height=prop_num(props, "viewport_height", default=240.0),
        highlight_line=hl,
        id=wid,
      )
    }
    "kit:DiffView" =>
      @UiKitWidgets.diff_view(
        prop_str(props, "before"),
        prop_str(props, "after"),
        context_lines=prop_num(props, "context_lines", default=3.0).to_int(),
        id=wid,
      )
    "kit:MathFormula" =>
      @UiKitWidgets.math_formula_view(
        prop_str(props, "formula"),
        font_size=prop_num(props, "font_size", default=18.0),
        display=prop_bool(props, "display", default=true),
        color=parse_hex_u32_opt(prop_str(props, "color")),
        id=wid,
      )
    "kit:RichText" =>
      @UiKitWidgets.rich_text_view(prop_str(props, "markdown"), id=wid)
    "kit:MarkdownDocument" =>
      @UiKitWidgets.markdown_document(
        prop_str(props, "source"),
        streaming=prop_bool(props, "streaming"),
        cjk_spacing=prop_bool(props, "cjk_spacing"),
        class=prop_str(props, "class"),
        id=wid,
      )
    _ => @Ui.ViewNode::empty()
  }
}

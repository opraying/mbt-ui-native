///|
/// O11y gallery demo: independent `opraying/o11y` chart components
/// (time series with host pan/pinch/wheel gestures, heatmap, flame graph,
/// trace waterfall) mounted on standard HDB1 canvas views.
///
/// The time-series canvas carries `@UiNative.pan` + `@UiNative.on_zoom`
/// wrappers: drag pans the viewport (follow breaks), trackpad pinch and
/// Cmd+wheel zoom at the pointer. Buttons remain as a deterministic path.

///|
pub enum O11yMsg {
  ZoomIn
  ZoomOut
  PanBack
  PanFwd
  ResetView
  ToggleErrors
  AppendBurst
  StepCursor
  PanStart(@UiHostCore.PanGesture)
  PanMove(@UiHostCore.PanGesture)
  PanEnd(@UiHostCore.PanGesture)
  PinchZoom(@UiHostCore.ZoomGesture)
  HoverMove(Double, Double)
  SelectLog(Int32)
  SelectTrace(String)
  ToggleSpan(String)
  SelectSpan(String)
}

///|
pub struct O11yModel {
  store : @O11y.TimeSeriesStore
  engine : @O11y.ChartEngine
  heat : @O11y.HeatmapStore
  heat_x1 : Double
  flame_root : @O11y.ProfileNode
  logs : @O11y.LogStore
  log_mn : Double
  log_mx : Double
  traces : Array[@O11y.TraceSummary]
  spans_by_trace : Map[String, Array[@O11y.Span]]
  selected_trace_id : String
  collapsed : Array[String]
  selected_span : String?
  selected_log : Int32?
  expanded_log : Int32?
  next_t : Double
  cursor_step : Int32
  last_pan_dx : Double
  last_pinch : Double
  pan_events : Int32
  zoom_events : Int32
}

///|
fn lcg(state : Int64) -> (Double, Int64) {
  let next = (state * 6364136223846793005L + 1442695040888963407L) >> 33
  (next.to_double().abs() % 1000.0 / 1000.0, next)
}

///|
fn seed_store() -> (@O11y.TimeSeriesStore, Double) {
  let store = @O11y.TimeSeriesStore::new(series=3, max_points=1000000)
  let mut state = 1234567L
  let mut i = 0
  let total = 120000
  while i < total {
    let (u1, s1) = lcg(state)
    let (u2, s2) = lcg(s1)
    state = s2
    let t = i.to_double() * 1000.0
    let in_incident = i > total - 300
    let p50 = 38.0 + u1 * 14.0
    let p95 = if in_incident { 210.0 + u2 * 90.0 } else { 72.0 + u2 * 40.0 }
    let errors = if i == total - 150 {
      1000.0
    } else if in_incident {
      30.0 + u1 * 25.0
    } else {
      u2 * 3.0
    }
    store.append(t, [p50, p95, errors])
    i = i + 1
  }
  (store, total.to_double() * 1000.0)
}

///|
fn seed_heatmap(next_t : Double) -> @O11y.HeatmapStore {
  let hs = @O11y.HeatmapStore::new(
    step_ms=30000.0,
    min=1.0,
    max=5000.0,
    buckets=40,
  )
  let mut state = 777L
  let mut col = 0
  while col < 30 {
    let t_base = next_t - (30 - col).to_double() * 30000.0
    let mut k = 0
    while k < 140 {
      let (u, ns) = lcg(state)
      state = ns
      let incident = col >= 24
      let base = if incident { 900.0 } else { 60.0 }
      let v = base * @math.exp((u - 0.35) * 1.8)
      hs.add(t_base + (k % 30).to_double() * 1000.0, v.max(1.0))
      k = k + 1
    }
    col = col + 1
  }
  hs
}

///|
fn seed_flame() -> @O11y.ProfileNode {
  let root = @O11y.profile_from_folded(
    "main;handle_request;parse 120\nmain;handle_request;charge;db.query 480\nmain;handle_request;charge;fraud.check 90\nmain;handle_request;render;layout 140\nmain;handle_request;render;paint 210\nmain;handle_request;serialize 60\nmain;runtime;gc 45\nmain;runtime;scheduler 30\n",
  )
  @O11y.sort_profile(root)
  root
}

///|
fn seed_traces() -> Array[@O11y.Span] {
  let spans : Array[@O11y.Span] = [
    {
      span_id: "root",
      trace_id: "c8f31a2b9e",
      parent_id: None,
      name: "POST /checkout",
      service: "frontend",
      start_ms: 0.0,
      duration_ms: 220.0,
      is_error: false,
      events: [],
    },
    {
      span_id: "auth",
      trace_id: "c8f31a2b9e",
      parent_id: Some("root"),
      name: "auth.verify",
      service: "auth",
      start_ms: 2.0,
      duration_ms: 8.0,
      is_error: false,
      events: [],
    },
    {
      span_id: "inv",
      trace_id: "c8f31a2b9e",
      parent_id: Some("root"),
      name: "inventory.reserve",
      service: "inventory",
      start_ms: 12.0,
      duration_ms: 26.0,
      is_error: false,
      events: [],
    },
    {
      span_id: "pay",
      trace_id: "c8f31a2b9e",
      parent_id: Some("root"),
      name: "payment.charge",
      service: "payment",
      start_ms: 42.0,
      duration_ms: 120.0,
      is_error: true,
      events: [{ offset_ms: 84.0, name: "exception", is_error: true, }],
    },
    {
      span_id: "fraud",
      trace_id: "c8f31a2b9e",
      parent_id: Some("pay"),
      name: "fraud.check",
      service: "fraud",
      start_ms: 48.0,
      duration_ms: 18.0,
      is_error: false,
      events: [],
    },
    {
      span_id: "db",
      trace_id: "c8f31a2b9e",
      parent_id: Some("pay"),
      name: "db.query INSERT orders",
      service: "db",
      start_ms: 70.0,
      duration_ms: 64.0,
      is_error: true,
      events: [{ offset_ms: 30.0, name: "timeout retry", is_error: false, }],
    },
    {
      span_id: "dbretry",
      trace_id: "c8f31a2b9e",
      parent_id: Some("db"),
      name: "db.query retry",
      service: "db",
      start_ms: 104.0,
      duration_ms: 22.0,
      is_error: false,
      events: [],
    },
    {
      span_id: "ship",
      trace_id: "c8f31a2b9e",
      parent_id: Some("root"),
      name: "shipping.label",
      service: "shipping",
      start_ms: 166.0,
      duration_ms: 20.0,
      is_error: false,
      events: [],
    },
    {
      span_id: "render",
      trace_id: "c8f31a2b9e",
      parent_id: Some("root"),
      name: "render page",
      service: "frontend",
      start_ms: 190.0,
      duration_ms: 24.0,
      is_error: false,
      events: [],
    },
    {
      span_id: "notify",
      trace_id: "c8f31a2b9e",
      parent_id: Some("root"),
      name: "notify.email",
      service: "notify",
      start_ms: 196.0,
      duration_ms: 12.0,
      is_error: false,
      events: [],
    },
  ]
  // Generated shallow traces (ingest pipeline shapes).
  let root_specs : Array[(String, String)] = [
    ("ingest.export_batch", "ingest"),
    ("POST /v1/traces", "ingest"),
    ("POST /v1/metrics", "ingest"),
    ("POST /v1/logs", "ingest"),
    ("maple", "maple-cli"),
    ("POST /v1/sessionReplays/blob", "ingest"),
  ]
  let child_names : Array[String] = [
    "parse", "store.write", "compress", "flush",
  ]
  let mut state = 4242L
  let mut ri = 0
  while ri < root_specs.length() {
    let (rname, svc) = root_specs[ri]
    let tid = "gen-\{ri}"
    let (u0, s0) = lcg(state)
    let (u1, s1) = lcg(s0)
    state = s1
    let dur = 6.0 + u0 * 260.0
    let is_err = ri == 4
    spans.push({
      span_id: tid + "-root",
      trace_id: tid,
      parent_id: None,
      name: rname,
      service: svc,
      start_ms: 100000.0 + ri.to_double() * 10000.0,
      duration_ms: dur,
      is_error: is_err,
      events: [],
    })
    let n_child = 2 + (u1 * 3.0).floor().to_int()
    let mut cursor = 100000.0 + ri.to_double() * 10000.0 + dur * 0.15
    let mut ci = 0
    while ci < n_child {
      let (uc, sc) = lcg(state)
      state = sc
      let cdur = (dur * 0.5 * (0.3 + uc * 0.7)).max(0.4)
      spans.push({
        span_id: "\{tid}-c\{ci}",
        trace_id: tid,
        parent_id: Some(tid + "-root"),
        name: child_names[(ri + ci) % child_names.length()],
        service: svc,
        start_ms: cursor,
        duration_ms: cdur,
        is_error: is_err && ci == 0,
        events: [],
      })
      cursor = cursor + cdur + 1.0
      ci = ci + 1
    }
    ri = ri + 1
  }
  spans
}

///|
/// Mock log stream: ~5h of api-gateway / order-service / payment-svc logs
/// with a warn cluster and an error blip (mirrors the reference volume
/// strip annotations).
fn seed_logs() -> (@O11y.LogStore, Double, Double) {
  let store = @O11y.LogStore::new(max_entries=5000)
  let services : Array[String] = ["api-gateway", "order-service", "payment-svc"]
  let info_msgs : Array[String] = [
    "POST /api/checkout 402", "reserved 3 items sku=SKU-9081,SKU-1142,SKU-7765",
    "charging card amount=129.00 currency=EUR", "GET /health 200", "order canceled order_id=ord_8421 reason=payment_declined",
    "evaluate flag fast_checkout=false cohort=A2",
  ]
  let mut state = 99L
  let mut i = 0
  while i < 260 {
    let (u1, s1) = lcg(state)
    let (u2, s2) = lcg(s1)
    let (u3, s3) = lcg(s2)
    state = s3
    let t = i.to_double() * 69000.0 + u1 * 30000.0
    let in_warn_cluster = t >= 7500000.0 && t <= 9600000.0
    let in_error_blip = t >= 10200000.0 && t <= 10560000.0
    let level = if in_error_blip && u2 < 0.35 {
      @O11y.LogLevel::Error
    } else if in_warn_cluster && u2 < 0.45 {
      @O11y.LogLevel::Warn
    } else if u2 < 0.02 {
      @O11y.LogLevel::Error
    } else if u2 < 0.12 {
      @O11y.LogLevel::Warn
    } else if u2 < 0.24 {
      @O11y.LogLevel::Debug
    } else {
      @O11y.LogLevel::Info
    }
    let svc = services[(u3 * 3.0).floor().to_int().min(2)]
    let msg = match level {
      Error => "card declined: insufficient_funds"
      Warn =>
        if svc == "payment-svc" {
          "falling back to authorize-only flow"
        } else {
          "stock low sku=SKU-9081 qty=3"
        }
      Debug => "evaluate flag fast_checkout=false cohort=A2"
      Info => info_msgs[(u1 * 6.0).floor().to_int().min(5)]
    }
    store.append({
      time_ms: t,
      level,
      message: msg,
      service: svc,
      trace_id: "c8f31a2b9e",
    })
    i = i + 1
  }
  (store, 0.0, 18000000.0)
}

///|
fn[Props, Msg] nav_button(
  h : @Ui.ViewCtx[Props],
  label : String,
  msg : Msg,
) -> @Ui.ViewNode[Msg, @Ui.NoEnv] {
  h.el("ui:row_button").on_ex("click", fn(_) { Some(msg) }).text_child(label)
}

///|
fn status_line(model : O11yModel) -> String {
  let (vx0, vx1) = model.engine.viewport()
  let span_min = (vx1 - vx0) / 60000.0
  let cursor = model.engine.cursor_values()
  let fmt = fn(v : Double?) -> String {
    match v {
      Some(x) => "\{x.round().to_int()}"
      None => "-"
    }
  }
  "samples=\{model.store.length()} window=\{span_min.round().to_int()}min follow=\{model.engine.following()} cursor[p50=\{fmt(cursor[0])} p95=\{fmt(cursor[1])} err=\{fmt(cursor[2])}] pan=\{model.pan_events} zoom=\{model.zoom_events}  (drag chart = pan, pinch/Cmd+wheel = zoom)"
}

///|
fn make_o11y_comp(
  model : O11yModel,
) -> @Ui.UiComp[Unit, O11yModel, O11yMsg, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "O11yDemoApp",
    init=fn(ctx) { ctx.set(model) },
    update=fn(ctx, msg) {
      let m = ctx.model()
      match msg {
        ZoomIn => {
          m.engine.zoom_at(0.5, 2.0)
          ctx.set(m)
        }
        ZoomOut => {
          m.engine.zoom_at(0.5, 0.5)
          ctx.set(m)
        }
        PanBack => {
          m.engine.pan_by(-0.25)
          ctx.set(m)
        }
        PanFwd => {
          m.engine.pan_by(0.25)
          ctx.set(m)
        }
        ResetView => {
          m.engine.reset()
          ctx.set(m)
        }
        ToggleErrors => {
          m.engine.toggle_series(2)
          ctx.set(m)
        }
        StepCursor => {
          let frac = ((m.cursor_step % 20).to_double() + 1.0) / 20.0
          m.engine.move_cursor_to_frac(frac)
          ctx.set({ ..m, cursor_step: m.cursor_step + 1, })
        }
        AppendBurst => {
          let mut t = m.next_t
          let mut k = 0
          while k < 600 {
            let spike = if k == 300 { 900.0 } else { 0.0 }
            m.store.append(t, [45.0 + spike, 150.0 + spike * 0.4, 12.0])
            t = t + 1000.0
            k = k + 1
          }
          m.engine.sync_follow()
          ctx.set({ ..m, next_t: t, })
        }
        PanStart(_) =>
          ctx.set({ ..m, last_pan_dx: 0.0, pan_events: m.pan_events + 1, })
        PanMove(g) => {
          let plot_w = 828.0
          let delta = g.dx - m.last_pan_dx
          m.engine.pan_by(-delta / plot_w)
          m.engine.move_cursor_to_frac(
            (g.move_x - 44.0).max(0.0).min(plot_w) / plot_w,
          )
          ctx.set({ ..m, last_pan_dx: g.dx, pan_events: m.pan_events + 1, })
        }
        PanEnd(_) =>
          ctx.set({
            ..m,
            last_pan_dx: 0.0,
            last_pinch: 1.0,
            pan_events: m.pan_events + 1,
          })
        HoverMove(x, _) => {
          m.engine.move_cursor_to_frac((x - 44.0) / 828.0)
          ctx.set(m)
        }
        SelectLog(idx) => {
          let next_exp = if m.expanded_log == Some(idx) {
            None
          } else {
            Some(idx)
          }
          ctx.set({ ..m, selected_log: Some(idx), expanded_log: next_exp, })
        }
        SelectTrace(tid) =>
          ctx.set({
            ..m,
            selected_trace_id: tid,
            selected_span: None,
            collapsed: [],
          })
        ToggleSpan(span_id) => {
          let next_collapsed : Array[String] = []
          if m.collapsed.contains(span_id) {
            for c in m.collapsed {
              if c != span_id {
                next_collapsed.push(c)
              }
            }
          } else {
            for c in m.collapsed {
              next_collapsed.push(c)
            }
            next_collapsed.push(span_id)
          }
          ctx.set({ ..m, collapsed: next_collapsed, })
        }
        SelectSpan(span_id) => ctx.set({ ..m, selected_span: Some(span_id), })
        PinchZoom(g) =>
          match g.phase {
            @UiHostCore.ZoomPhase::Start => ctx.set({ ..m, last_pinch: 1.0, })
            @UiHostCore.ZoomPhase::End | @UiHostCore.ZoomPhase::Cancel =>
              ctx.set({ ..m, last_pinch: 1.0, })
            @UiHostCore.ZoomPhase::Move => {
              let plot_w = 828.0
              let frac = (g.x - 44.0).max(0.0).min(plot_w) / plot_w
              if g.source == @UiHostCore.ZoomSource::Pinch {
                let ratio = (g.scale / m.last_pinch.max(0.05)).max(0.2).min(5.0)
                m.engine.zoom_at(frac, ratio)
                ctx.set({
                  ..m,
                  last_pinch: g.scale,
                  zoom_events: m.zoom_events + 1,
                })
              } else {
                m.engine.zoom_at(frac, (1.0 + g.delta).max(0.2).min(5.0))
                ctx.set({ ..m, zoom_events: m.zoom_events + 1, })
              }
            }
          }
      }
    },
    view=fn(h, model) {
      let chart = @O11yUi.time_series_canvas(
        model.engine,
        width=880.0,
        height=240.0,
        theme=@O11y.ChartTheme::dark(),
      )
      let gestured = @UiNative.on_pointer_move(
        @UiNative.on_zoom(
          @UiNative.pan(
            chart,
            on_start=fn(g) { Some(O11yMsg::PanStart(g)) },
            on_move=fn(g) { O11yMsg::PanMove(g) },
            on_end=fn(g) { O11yMsg::PanEnd(g) },
            on_cancel=fn(g) { O11yMsg::PanEnd(g) },
          ),
          fn(g) { O11yMsg::PinchZoom(g) },
        ),
        fn(x, y) { O11yMsg::HoverMove(x, y) },
      )
      let heat = @O11yUi.heatmap_chart(
        model.heat,
        model.heat_x1 - 900000.0,
        model.heat_x1,
        width=880.0,
        height=150.0,
      )
      let flame = @O11yUi.flame_graph_chart(
        model.flame_root,
        width=880.0,
        row_h=16.0,
      )
      let recent_logs = @O11y.log_window(
        model.logs.recent(count=60),
        first_row=0,
        row_count=7,
      )
      let log_list = @O11yUi.log_list(
        recent_logs,
        width=880.0,
        selected_index=model.selected_log,
        expanded_index=model.expanded_log,
        on_select=Some(fn(idx) { Some(O11yMsg::SelectLog(idx)) }),
      )
      let log_volume = @O11yUi.log_volume_chart(
        model.logs,
        model.log_mn,
        model.log_mx,
        width=880.0,
        height=110.0,
        bg=@O11y.ChartTheme::dark().background,
      )
      let trace_list = @O11yUi.trace_list(
        model.traces,
        width=880.0,
        selected_trace_id=Some(model.selected_trace_id),
        on_select=Some(fn(tid) { Some(O11yMsg::SelectTrace(tid)) }),
        max_rows=5,
      )
      let selected_spans = match
        model.spans_by_trace.get(model.selected_trace_id) {
        Some(s) => s
        None => []
      }
      let trace_model = @O11y.TraceModel::from_spans(
        selected_spans,
        collapsed=model.collapsed,
      )
      let waterfall = @O11yUi.trace_waterfall_chart(
        trace_model,
        width=880.0,
        label_width=200.0,
        row_height=18.0,
        first_row=0,
        row_count=trace_model.row_count().min(10),
        selected_id=model.selected_span,
        on_toggle=Some(fn(id) { Some(O11yMsg::ToggleSpan(id)) }),
        on_select=Some(fn(id) { Some(O11yMsg::SelectSpan(id)) }),
      )
      @UiKitReactive.comp_col(class="gap-2 px-4 pb-3 pt-9", children=[
        h.text(
          "opraying/o11y gallery — time series · logs · traces · heatmap · flame graph (HDB1 canvas)",
        ),
        gestured,
        h.text(status_line(model)),
        @UiKitReactive.comp_row(class="gap-2", children=[
          nav_button(h, "Zoom in", O11yMsg::ZoomIn),
          nav_button(h, "Zoom out", O11yMsg::ZoomOut),
          nav_button(h, "Pan back", O11yMsg::PanBack),
          nav_button(h, "Pan fwd", O11yMsg::PanFwd),
          nav_button(h, "Reset", O11yMsg::ResetView),
          nav_button(h, "Toggle errors", O11yMsg::ToggleErrors),
          nav_button(h, "Append burst", O11yMsg::AppendBurst),
          nav_button(h, "Step cursor", O11yMsg::StepCursor),
        ]),
        h.text("Logs — volume + stream"),
        log_volume,
        log_list,
        h.text("Traces — pick a trace, then scrub its waterfall"),
        trace_list,
        waterfall,
        h.text("Latency heatmap (15 min, log buckets)"),
        heat,
        h.text("CPU flame graph (folded profile)"),
        flame,
      ])
    },
  )
}

///|
pub fn o11y_demo_app() -> @Ui.UiComp[Unit, O11yModel, O11yMsg, @Ui.NoEnv] {
  let (store, next_t) = seed_store()
  let engine = @O11y.ChartEngine::new(
    ["p50", "p95", "errors"],
    window_ms=900000.0,
    thresholds=[{ value: 100.0, label: "SLO", dash: true, }],
  )
  engine.attach(store)
  engine.set_soft_bounds(min=Some(0.0), max=None)
  engine.move_cursor_to_frac(0.85)
  let all_spans = seed_traces()
  let traces = @O11y.summarize_traces(all_spans)
  let spans_by_trace : Map[String, Array[@O11y.Span]] = Map([])
  for sp in all_spans {
    match spans_by_trace.get(sp.trace_id) {
      Some(g) => g.push(sp)
      None => {
        let g : Array[@O11y.Span] = [sp]
        spans_by_trace.set(sp.trace_id, g)
      }
    }
  }
  let (logs, log_mn, log_mx) = seed_logs()
  make_o11y_comp({
    store,
    engine,
    heat: seed_heatmap(next_t),
    heat_x1: next_t,
    flame_root: seed_flame(),
    logs,
    log_mn,
    log_mx,
    traces,
    spans_by_trace,
    selected_trace_id: traces[0].trace_id,
    collapsed: [],
    selected_span: None,
    selected_log: None,
    expanded_log: None,
    next_t,
    cursor_step: 16,
    last_pan_dx: 0.0,
    last_pinch: 1.0,
    pan_events: 0,
    zoom_events: 0,
  })
}

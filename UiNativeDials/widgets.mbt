///|
/// Rich editors selected by \`widget\` hints: XY pad, angle knob, seed, progress
/// playback, range track, linked vectors, anchor grid, transition curves,
/// monitor sparklines, image picker, bezier paths, and color formats /
/// gradients. Canvas editors draw with \`@UiCanvas.DrawBatchBuilder\` and read
/// \`pan\` gestures in canvas-local coordinates.

///|
/// Row content width for depth 0 (set per render in \`dials_view\`).
let active_width : Ref[Double] = { val: 276.0, }

///|
let active_appearance : Ref[DialsAppearance] = { val: System, }

///|
let active_time_scale : Ref[Double] = { val: 1.0, }

///|
fn row_width(depth : Int32) -> Double {
  (active_width.val - depth.to_double() * 12.0).max(120.0)
}

///|
/// Line / text tint for canvas drawing.
fn ink() -> (Double, Double, Double) {
  match active_appearance.val {
    System => (0.45, 0.48, 0.55)
    Overlay => (1.0, 1.0, 1.0)
  }
}

///|
fn accent() -> (Double, Double, Double) {
  match active_appearance.val {
    System => (0.23, 0.51, 0.96)
    Overlay => (0.49, 0.83, 0.99)
  }
}

///|
fn knob_face() -> (Double, Double, Double) {
  match active_appearance.val {
    System => (1.0, 1.0, 1.0)
    Overlay => (0.06, 0.09, 0.16)
  }
}

///|
fn clamp(v : Double, lo : Double, hi : Double) -> Double {
  if v < lo {
    lo
  } else if v > hi {
    hi
  } else {
    v
  }
}

///|
fn snap_step(v : Double, lo : Double, step : Double) -> Double {
  if step <= 0.0 {
    v
  } else {
    lo + ((v - lo) / step).round() * step
  }
}

///|
fn num_of(panel : @dials.DialPanel, path : String, fallback : Double) -> Double {
  match panel.value(path) {
    Some(Num(n)) => n
    _ => fallback
  }
}

///|
fn str_of(panel : @dials.DialPanel, path : String) -> String {
  match panel.value(path) {
    Some(StrVal(s)) => s
    _ => ""
  }
}

///|
fn child_by_key(
  children : Array[@dials.DialControlMeta],
  key : String,
) -> @dials.DialControlMeta? {
  for c in children {
    if c.key() == key {
      return Some(c)
    }
  }
  None
}

///|
fn slider_bounds(c : @dials.DialControlMeta) -> (Double, Double, Double) {
  match c.kind {
    Slider(min~, max~, step~) => (min, max, step)
    _ => (0.0, 1.0, 0.01)
  }
}

///|
fn drag_part(m : DialsModel, panel_id : String, path : String) -> Int32? {
  match m.drag {
    Some(d) if d.panel_id == panel_id && d.path == path => Some(d.part)
    _ => None
  }
}

///|
fn[R] paint(
  w : Double,
  h : Double,
  testid : String,
  draw : (@UiCanvas.DrawBatchBuilder) -> Unit,
) -> @Ui.ViewNode[DialsMsg, R] {
  let b = @UiCanvas.DrawBatchBuilder::new()
  draw(b)
  @UiNative.canvas_view(batch=b.to_bytes(), width=w, height=h, testid~)
}

///|
/// Press origin of the drag in progress (one pointer drags at a time).
let press_origin : Ref[(Double, Double)] = { val: (0.0, 0.0), }

///|
fn gesture_at(x : Double, y : Double) -> @UiHostCore.PanGesture {
  let (x0, y0) = press_origin.val
  {
    x0,
    y0,
    move_x: x,
    move_y: y,
    dx: x - x0,
    dy: y - y0,
    vx: 0.0,
    vy: 0.0,
    active_touches: 1,
  }
}

///|
/// Make a canvas draggable from the unified input stream: points are in the
/// canvas's local coordinates on every host, and a press captures the pointer
/// so drags keep reporting outside the canvas.
fn[R] draggable(
  node : @Ui.ViewNode[DialsMsg, R],
  on_start~ : (@UiHostCore.PanGesture) -> DialsMsg?,
  on_move~ : (@UiHostCore.PanGesture) -> DialsMsg,
  on_end~ : (@UiHostCore.PanGesture) -> DialsMsg,
) -> @Ui.ViewNode[DialsMsg, R] {
  @UiNative.on_input_event(node, fn(ie) {
    match ie {
      Pointer({ phase: Down, x, y, button: 0, .. }) => {
        press_origin.val = (x, y)
        on_start(gesture_at(x, y))
      }
      Pointer({ phase: Move, x, y, pressed: true, .. }) =>
        Some(on_move(gesture_at(x, y)))
      Pointer({ phase: Up, x, y, button: 0, .. }) =>
        Some(on_end(gesture_at(x, y)))
      _ => None
    }
  })
}

///|
fn canvas_bg(b : @UiCanvas.DrawBatchBuilder, w : Double, h : Double) -> Unit {
  let (r, g, bl) = ink()
  b.fill_round_rect(0.0, 0.0, w, h, 6.0, 6.0, r, g, bl, a=0.08)
  b.stroke_round_rect(
    0.5,
    0.5,
    w - 1.0,
    h - 1.0,
    6.0,
    6.0,
    1.0,
    r,
    g,
    bl,
    a=0.18,
  )
}

///|
fn handle_dot(
  b : @UiCanvas.DrawBatchBuilder,
  x : Double,
  y : Double,
  radius : Double,
  active : Bool,
) -> Unit {
  let (ar, ag, ab) = accent()
  let (fr, fg, fb) = knob_face()
  b.fill_circle(x, y, radius + 1.5, ar, ag, ab)
  b.fill_circle(x, y, radius, fr, fg, fb)
  if active {
    b.fill_circle(x, y, radius * 0.45, ar, ag, ab)
  }
}

///|
/// Folder-style header used by composite editors: fold toggle, title, reset.
fn[R] composite_header(
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  trailing : Array[@Ui.ViewNode[DialsMsg, R]],
  fold_key? : String,
  open~ : Bool = true,
) -> @Ui.ViewNode[DialsMsg, R] {
  let changed = panel.modified_count(controls=c.children())
  let items : Array[@Ui.ViewNode[DialsMsg, R]] = []
  match fold_key {
    Some(k) =>
      items.push(
        @UiNative.button(
          if open {
            "▾"
          } else {
            "▸"
          },
          on_press=ToggleFold(k),
          variant="ghost",
          width=18.0,
          testid=testid(panel.id, c.path, suffix=":fold"),
          class="text-xs \{pal().muted} px-0",
        ),
      )
    None => ()
  }
  items.push(
    caption(c.label, modified=changed > 0, grow=true, tooltip=c.description),
  )
  for t in trailing {
    items.push(t)
  }
  items.push(
    if changed > 0 {
      @UiNative.button(
        "↺",
        on_press=PanelMenu(panel.id, "reset-folder:" + c.path),
        variant="ghost",
        width=20.0,
        height=20.0,
        tooltip="Reset",
        testid=testid(panel.id, c.path, suffix=":reset"),
        class="text-xs px-1 \{pal().muted}",
      )
    } else {
      @UiNative.spacer(grow=false, width=20.0, height=20.0)
    },
  )
  @UiNative.hstack(
    spacing=6.0,
    align=Center,
    class="w-full items-center gap-1.5",
    items[:],
  )
}

///|
fn[R] mini_label(text : String, width? : Double) -> @Ui.ViewNode[DialsMsg, R] {
  @UiNative.label(
    text,
    role=Caption,
    color=Secondary,
    width?,
    class="text-[10px] font-mono tabular-nums \{pal().faint}",
  )
}

// ---------------------------------------------------------------------------
// XY pad

///|
fn[R] pad_row(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  depth : Int32,
) -> @Ui.ViewNode[DialsMsg, R]? {
  let kids = c.children()
  guard kids.length() == 2 else { return None }
  let xc = kids[0]
  let yc = kids[1]
  guard xc.kind is Slider(min=xmin, max=xmax, step=xstep) else { return None }
  guard yc.kind is Slider(min=ymin, max=ymax, step=ystep) else { return None }
  let y_up = c.attr_bool("y_up")
  let w = row_width(depth)
  let h = (w * 0.55).min(140.0).max(80.0)
  let x = num_of(panel, xc.path, xmin)
  let y = num_of(panel, yc.path, ymin)
  let fx = fn(v : Double) { (v - xmin) / (xmax - xmin).max(1.0e-9) * w }
  let fy = fn(v : Double) {
    let t = (v - ymin) / (ymax - ymin).max(1.0e-9)
    if y_up {
      (1.0 - t) * h
    } else {
      t * h
    }
  }
  let to_values = fn(px : Double, py : Double) -> Array[(String, Double)] {
    let gx = clamp(px, 0.0, w)
    let gy = clamp(py, 0.0, h)
    // snap to the quarter grid within 5px
    let sx = {
      let q = (gx / w * 4.0).round() * w / 4.0
      if (q - gx).abs() < 5.0 {
        q
      } else {
        gx
      }
    }
    let sy = {
      let q = (gy / h * 4.0).round() * h / 4.0
      if (q - gy).abs() < 5.0 {
        q
      } else {
        gy
      }
    }
    let tx = sx / w
    let ty = if y_up { 1.0 - sy / h } else { sy / h }
    [
      (
        xc.path,
        clamp(snap_step(xmin + tx * (xmax - xmin), xmin, xstep), xmin, xmax),
      ),
      (
        yc.path,
        clamp(snap_step(ymin + ty * (ymax - ymin), ymin, ystep), ymin, ymax),
      ),
    ]
  }
  let dragging = drag_part(m, panel.id, c.path) is Some(_)
  let canvas = paint(w, h, testid(panel.id, c.path, suffix=":pad"), fn(b) {
    canvas_bg(b, w, h)
    let (r, g, bl) = ink()
    for i in 1..<4 {
      let gx = w * i.to_double() / 4.0
      let gy = h * i.to_double() / 4.0
      let a = if i == 2 { 0.22 } else { 0.1 }
      b.draw_line(gx, 0.0, gx, h, 1.0, r, g, bl, a~)
      b.draw_line(0.0, gy, w, gy, 1.0, r, g, bl, a~)
    }
    let px = fx(x)
    let py = fy(y)
    let (ar, ag, ab) = accent()
    b.draw_line(px, 0.0, px, h, 1.0, ar, ag, ab, a=0.35)
    b.draw_line(0.0, py, w, py, 1.0, ar, ag, ab, a=0.35)
    handle_dot(b, px, py, 6.0, dragging)
  })
  let pad = draggable(
    canvas,
    on_start=fn(_) { Some(DragStart(panel.id, c.path, 0, [])) },
    on_move=fn(g) { SetNums(panel.id, to_values(g.move_x, g.move_y), false) },
    on_end=fn(g) { SetNums(panel.id, to_values(g.move_x, g.move_y), true) },
  )
  let fmt = fn(v : Double, step : Double) { @dials.format_dial_number(v, step) }
  Some(
    @UiNative.vstack(spacing=4.0, fill_cross=true, class="w-full gap-1", [
      composite_header(panel, c, [
        mini_label("\{fmt(x, xstep)}, \{fmt(y, ystep)}"),
      ]),
      pad,
      @UiNative.hstack(
        spacing=6.0,
        align=Center,
        class="w-full items-center gap-1.5",
        [
          caption(xc.label, modified=panel.is_modified(xc.path), width=14.0),
          value_cell(m, panel.id, xc.path, fmt(x, xstep), width=64.0),
          @UiNative.spacer(grow=true),
          caption(yc.label, modified=panel.is_modified(yc.path), width=14.0),
          value_cell(m, panel.id, yc.path, fmt(y, ystep), width=64.0),
        ],
      ),
    ]),
  )
}

///|
fn pad_height(c : @dials.DialControlMeta, depth : Int32) -> Double {
  ignore(c)
  let w = row_width(depth)
  22.0 + 4.0 + (w * 0.55).min(140.0).max(80.0) + 4.0 + 24.0
}

// ---------------------------------------------------------------------------
// Angle knob

///|
let knob_size : Double = 28.0

///|
fn angle_from_point(px : Double, py : Double, step : Double) -> Double {
  let cx = knob_size / 2.0
  let deg = @math.atan2(px - cx, -(py - cx)) * 180.0 / @math.PI
  let wrapped = (deg % 360.0 + 360.0) % 360.0
  let snapped = snap_step(wrapped, 0.0, step)
  if snapped >= 360.0 {
    snapped - 360.0
  } else {
    snapped
  }
}

///|
fn[R] knob(
  value_deg : Double,
  tid : String,
  on_set : (Double, Bool) -> DialsMsg,
  step~ : Double = 1.0,
) -> @Ui.ViewNode[DialsMsg, R] {
  let s = knob_size
  let canvas = paint(s, s, tid, fn(b) {
    let (r, g, bl) = ink()
    let (ar, ag, ab) = accent()
    let c = s / 2.0
    b.fill_circle(c, c, c - 1.0, r, g, bl, a=0.1)
    b.stroke_circle(c, c, c - 1.5, 1.0, r, g, bl, a=0.35)
    let rad = value_deg * @math.PI / 180.0
    let tip_x = c + (c - 5.0) * @math.sin(rad)
    let tip_y = c - (c - 5.0) * @math.cos(rad)
    b.draw_line(c, c, tip_x, tip_y, 2.0, ar, ag, ab)
    b.fill_circle(tip_x, tip_y, 2.5, ar, ag, ab)
  })
  draggable(
    canvas,
    on_start=fn(g) { Some(on_set(angle_from_point(g.x0, g.y0, step), false)) },
    on_move=fn(g) { on_set(angle_from_point(g.move_x, g.move_y, step), false) },
    on_end=fn(g) { on_set(angle_from_point(g.move_x, g.move_y, step), true) },
  )
}

///|
fn[R] angle_row(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  min : Double,
  max : Double,
  step : Double,
) -> @Ui.ViewNode[DialsMsg, R] {
  let v = num_of(panel, c.path, 0.0)
  let modified = panel.is_modified(c.path)
  // a range spanning ~2π is radians; anything else is degrees
  let turn = if (max - min - 2.0 * @math.PI).abs() < 0.2 {
    max - min
  } else {
    360.0
  }
  let to_deg = fn(x : Double) { x * 360.0 / turn }
  let from_deg = fn(deg : Double) {
    let x = deg * turn / 360.0
    let wrapped = if x > max {
      x - turn
    } else if x < min {
      x + turn
    } else {
      x
    }
    clamp(snap_step(wrapped, min, step), min, max)
  }
  let shown = if turn == 360.0 {
    @dials.format_dial_number(v, step) + "°"
  } else {
    @dials.format_dial_number(v, step) + " rad"
  }
  @UiNative.hstack(
    spacing=6.0,
    align=Center,
    class="w-full items-center gap-1.5",
    [
      caption(c.label, modified~, grow=true, tooltip=c.description),
      knob(
        (to_deg(v) % 360.0 + 360.0) % 360.0,
        testid(panel.id, c.path, suffix=":knob"),
        step=to_deg(step).max(0.1),
        fn(deg, commit) { SetNums(panel.id, [(c.path, from_deg(deg))], commit) },
      ),
      value_cell(m, panel.id, c.path, shown),
      reset_button(panel.id, c.path, modified),
    ],
  )
}

// ---------------------------------------------------------------------------
// Seed

///|
fn roll_seed(cur : Double, salt : Int32, lo : Double, hi : Double) -> Double {
  let span = (hi - lo + 1.0).max(1.0)
  let mut h = cur.to_int64().reinterpret_as_uint64() * 6364136223846793005UL +
    salt.to_int64().reinterpret_as_uint64() * 1442695040888963407UL +
    0x9E3779B97F4A7C15UL
  h = h ^ (h >> 33)
  h = h * 0xff51afd7ed558ccdUL
  h = h ^ (h >> 33)
  let r = (h >> 11).to_double() / 9007199254740992.0
  let next = lo + (r * span).floor()
  if next == cur {
    lo + (next - lo + 1.0) % span
  } else {
    next
  }
}

///|
fn[R] seed_row(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  min : Double,
  max : Double,
) -> @Ui.ViewNode[DialsMsg, R] {
  let v = num_of(panel, c.path, min)
  let modified = panel.is_modified(c.path)
  @UiNative.hstack(
    spacing=6.0,
    align=Center,
    class="w-full items-center gap-1.5",
    [
      caption(c.label, modified~, grow=true, tooltip=c.description),
      value_cell(
        m,
        panel.id,
        c.path,
        @dials.format_dial_number(v, 1.0),
        width=72.0,
      ),
      @UiNative.button(
        "⚄",
        on_press=SetNums(
          panel.id,
          [(c.path, roll_seed(v, m.revision + 1, min, max))],
          true,
        ),
        variant="ghost",
        width=24.0,
        tooltip="Roll a new seed",
        testid=testid(panel.id, c.path, suffix=":roll"),
        class="text-sm px-1 \{pal().text}",
      ),
      reset_button(panel.id, c.path, modified),
    ],
  )
}

// ---------------------------------------------------------------------------
// Progress playback

///|
fn[R] progress_row(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
) -> @Ui.ViewNode[DialsMsg, R] {
  let v = num_of(panel, c.path, 0.0)
  let modified = panel.is_modified(c.path)
  let playing = panel.playing.contains(c.path)
  @UiNative.hstack(
    spacing=6.0,
    align=Center,
    class="w-full items-center gap-1.5",
    [
      caption(c.label, modified~, width=label_width, tooltip=c.description),
      @UiNative.button(
        if playing {
          "❚❚"
        } else {
          "▶"
        },
        on_press=SetPlaying(panel.id, c.path, !playing),
        variant="ghost",
        width=22.0,
        tooltip=if playing { "Pause" } else { "Play" },
        testid=testid(panel.id, c.path, suffix=":play"),
        class="text-[10px] px-1 \{pal().text}",
      ),
      @UiNative.slider(
        value=v,
        on_change=fn(x) { SetNum(panel.id, c.path, x) },
        min=0.0,
        max=1.0,
        step=0.001,
        grow=true,
        testid=testid(panel.id, c.path),
        class="flex-1 min-w-0 w-0",
      ),
      value_cell(
        m,
        panel.id,
        c.path,
        @dials.format_dial_number(v, 0.01),
        width=40.0,
      ),
      reset_button(panel.id, c.path, modified),
    ],
  )
}

///|
let time_scales : Array[Double] = [1.0, 0.25, 0.05]

///|
fn time_scale_label(s : Double) -> String {
  if s >= 0.999 {
    "1×"
  } else {
    @dials.fmt_decimal(s, 2) + "×"
  }
}

///|
fn next_time_scale(s : Double) -> Double {
  for i, v in time_scales {
    if (v - s).abs() < 1.0e-6 {
      return time_scales[(i + 1) % time_scales.length()]
    }
  }
  1.0
}

///|
fn panel_has_progress(panel : @dials.DialPanel) -> Bool {
  @dials.flatten_controls(panel.controls)
  .iter()
  .any(fn(c) { c.widget == "progress" })
}

// ---------------------------------------------------------------------------
// Range

///|
let range_value_w : Double = 46.0

///|
fn[R] range_row(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  depth : Int32,
) -> @Ui.ViewNode[DialsMsg, R]? {
  let kids = c.children()
  guard kids.length() == 2 else { return None }
  let loc = kids[0]
  let hic = kids[1]
  guard loc.kind is Slider(min~, max~, step~) else { return None }
  let lo = num_of(panel, loc.path, min)
  let hi = num_of(panel, hic.path, max)
  let w = (row_width(depth) - range_value_w * 2.0 - 12.0).max(60.0)
  let h = 22.0
  let inset = 7.0
  let fx = fn(v : Double) {
    inset + (v - min) / (max - min).max(1.0e-9) * (w - inset * 2.0)
  }
  let to_v = fn(px : Double) {
    let t = clamp((px - inset) / (w - inset * 2.0).max(1.0), 0.0, 1.0)
    clamp(snap_step(min + t * (max - min), min, step), min, max)
  }
  let pick = fn(px : Double) {
    if (px - fx(lo)).abs() <= (px - fx(hi)).abs() {
      0
    } else {
      1
    }
  }
  let active = drag_part(m, panel.id, c.path)
  let set = fn(part : Int32, px : Double, commit : Bool) {
    let v = to_v(px)
    if part == 0 {
      SetNums(panel.id, [(loc.path, v.min(hi))], commit)
    } else {
      SetNums(panel.id, [(hic.path, v.max(lo))], commit)
    }
  }
  let canvas = paint(w, h, testid(panel.id, c.path, suffix=":track"), fn(b) {
    let (r, g, bl) = ink()
    let (ar, ag, ab) = accent()
    let cy = h / 2.0
    b.draw_line(inset, cy, w - inset, cy, 3.0, r, g, bl, a=0.25)
    b.draw_line(fx(lo), cy, fx(hi), cy, 3.0, ar, ag, ab)
    handle_dot(b, fx(lo), cy, 6.0, active == Some(0))
    handle_dot(b, fx(hi), cy, 6.0, active == Some(1))
  })
  let track = draggable(
    canvas,
    on_start=fn(g) { Some(DragStart(panel.id, c.path, pick(g.x0), [])) },
    on_move=fn(g) {
      set(drag_part(m, panel.id, c.path).unwrap_or(pick(g.x0)), g.move_x, false)
    },
    on_end=fn(g) {
      set(drag_part(m, panel.id, c.path).unwrap_or(pick(g.x0)), g.move_x, true)
    },
  )
  let unit = if loc.unit == "" { "" } else { loc.unit }
  Some(
    @UiNative.vstack(spacing=4.0, fill_cross=true, class="w-full gap-1", [
      composite_header(panel, c, []),
      @UiNative.hstack(
        spacing=6.0,
        align=Center,
        class="w-full items-center gap-1.5",
        [
          value_cell(
            m,
            panel.id,
            loc.path,
            @dials.format_dial_number(lo, step) + unit,
            width=range_value_w,
          ),
          track,
          value_cell(
            m,
            panel.id,
            hic.path,
            @dials.format_dial_number(hi, step) + unit,
            width=range_value_w,
          ),
        ],
      ),
    ]),
  )
}

// ---------------------------------------------------------------------------
// Linked vector

///|
fn vector_linked(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
) -> Bool {
  let base = c.attr_bool("linked")
  if m.toggled.contains("link\u{1}" + fold_key(panel.id, c.path)) {
    !base
  } else {
    base
  }
}

///|
fn[R] vector_row(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  default_open : Bool,
  forced_open : Bool,
) -> @Ui.ViewNode[DialsMsg, R]? {
  let kids = c.children()
  guard kids.length() >= 2 && kids.iter().all(fn(k) { k.kind is Slider(..) }) else {
    return None
  }
  let key = fold_key(panel.id, c.path)
  let open = forced_open || is_open(m, key, default_open)
  let linked = vector_linked(m, panel, c)
  let values = kids.map(fn(k) { num_of(panel, k.path, 0.0) })
  let link_btn = @UiNative.button(
    if linked {
      "⛓"
    } else {
      "⛓︎̸"
    },
    on_press=ToggleFold("link\u{1}" + key),
    variant="ghost",
    width=22.0,
    tooltip=if linked { "Linked: axes scale together" } else { "Link axes" },
    testid=testid(panel.id, c.path, suffix=":link"),
    class=if linked {
      "text-xs px-1 \{pal().accent}"
    } else {
      "text-xs px-1 \{pal().faint}"
    },
  )
  let summary = values
    .mapi(fn(i, v) { @dials.format_dial_number(v, slider_bounds(kids[i]).2) })
    .iter()
    .join(", ")
  let header = composite_header(
    panel,
    c,
    [mini_label(summary), link_btn],
    fold_key=key,
    open~,
  )
  if !open {
    return Some(header)
  }
  let rows : Array[@Ui.ViewNode[DialsMsg, R]] = [header]
  for i, k in kids {
    let (min, max, step) = slider_bounds(k)
    let v = values[i]
    let on_change = fn(x : Double) {
      if linked && v.abs() > 1.0e-12 {
        let ratio = x / v
        SetNums(
          panel.id,
          kids.mapi(fn(j, kj) {
            let (jmin, jmax, _) = slider_bounds(kj)
            if j == i {
              (kj.path, x)
            } else {
              (kj.path, clamp(values[j] * ratio, jmin, jmax))
            }
          }),
          false,
        )
      } else {
        SetNums(panel.id, [(k.path, x)], false)
      }
    }
    rows.push(
      @UiNative.hstack(
        spacing=6.0,
        align=Center,
        class="w-full items-center gap-1.5 pl-2.5",
        [
          caption(k.label, modified=panel.is_modified(k.path), width=18.0),
          @UiNative.slider(
            value=v,
            on_change~,
            min~,
            max~,
            step~,
            grow=true,
            testid=testid(panel.id, k.path),
            class="flex-1 min-w-0 w-0",
          ),
          value_cell(
            m,
            panel.id,
            k.path,
            @dials.format_dial_number(v, step) + k.unit,
          ),
        ],
      ),
    )
  }
  Some(
    @UiNative.vstack(
      spacing=6.0,
      fill_cross=true,
      class="w-full gap-1.5",
      rows[:],
    ),
  )
}

// ---------------------------------------------------------------------------
// Anchor grid

///|
fn[R] anchor_row(
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  options : Array[@dials.DialOption],
) -> @Ui.ViewNode[DialsMsg, R]? {
  guard options.length() == 9 else { return None }
  let cur = str_of(panel, c.path)
  let modified = panel.is_modified(c.path)
  let mut cur_label = cur
  for o in options {
    if o.value == cur {
      cur_label = o.label
    }
  }
  let grid_rows : Array[@Ui.ViewNode[DialsMsg, R]] = []
  for r in 0..<3 {
    let cells : Array[@Ui.ViewNode[DialsMsg, R]] = []
    for col in 0..<3 {
      let o = options[r * 3 + col]
      let on = o.value == cur
      cells.push(
        @UiNative.button(
          if on {
            "●"
          } else {
            "·"
          },
          on_press=SetStr(panel.id, c.path, o.value),
          variant="ghost",
          width=20.0,
          height=16.0,
          tooltip=o.label,
          testid=testid(panel.id, c.path, suffix=":" + o.value),
          class=if on {
            "text-[10px] px-0 \{pal().accent}"
          } else {
            "text-[10px] px-0 \{pal().faint}"
          },
        ),
      )
    }
    grid_rows.push(@UiNative.hstack(spacing=0.0, class="gap-0", cells[:]))
  }
  Some(
    @UiNative.hstack(
      spacing=6.0,
      align=Center,
      class="w-full items-center gap-1.5",
      [
        @UiNative.vstack(spacing=2.0, grow=true, class="flex-1 gap-0.5", [
          caption(c.label, modified~, tooltip=c.description),
          mini_label(cur_label),
        ]),
        @UiNative.vstack(
          spacing=0.0,
          class="gap-0 rounded border \{pal().rule}",
          grid_rows[:],
        ),
        reset_button(panel.id, c.path, modified),
      ],
    ),
  )
}

// ---------------------------------------------------------------------------
// Transition curves (spring / easing)

///|
let curve_h : Double = 76.0

///|
fn transition_mode(
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
) -> String {
  let kids = c.children()
  match child_by_key(kids, "mode") {
    Some(mc) => str_of(panel, mc.path)
    None =>
      if c.widget == "easing" {
        "easing"
      } else if child_by_key(kids, "bounce") is Some(_) {
        "time"
      } else {
        "physics"
      }
  }
}

///|
/// Visible parameter keys per mode.
fn transition_keys(mode : String) -> Array[String] {
  match mode {
    "easing" => ["duration"]
    "time" => ["duration", "bounce"]
    _ => ["mass", "tension", "friction"]
  }
}

///|
fn spring_params(
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  mode : String,
) -> (Double, Double, Double) {
  let p = c.path + "."
  let mass = num_of(panel, p + "mass", 1.0)
  if mode == "time" {
    let (k, d) = @dials.spring_from_duration(
      num_of(panel, p + "duration", 0.5),
      num_of(panel, p + "bounce", 0.2),
      mass~,
    )
    (mass, k, d)
  } else {
    (
      mass,
      num_of(panel, p + "tension", 170.0),
      num_of(panel, p + "friction", 26.0),
    )
  }
}

///|
fn bezier_point(
  x1 : Double,
  y1 : Double,
  x2 : Double,
  y2 : Double,
  t : Double,
) -> (Double, Double) {
  let u = 1.0 - t
  let bx = 3.0 * u * u * t * x1 + 3.0 * u * t * t * x2 + t * t * t
  let by = 3.0 * u * u * t * y1 + 3.0 * u * t * t * y2 + t * t * t
  (bx, by)
}

///|
fn[R] transition_row(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  default_open : Bool,
  depth : Int32,
  forced_open : Bool,
) -> @Ui.ViewNode[DialsMsg, R] {
  let kids = c.children()
  let key = fold_key(panel.id, c.path)
  let open = forced_open || is_open(m, key, default_open)
  let mode = transition_mode(panel, c)
  let p = c.path + "."
  let mode_text = match mode {
    "easing" => "easing"
    "time" => "spring · time"
    _ => "spring · physics"
  }
  let header = composite_header(
    panel,
    c,
    [mini_label(mode_text)],
    fold_key=key,
    open~,
  )
  if !open {
    return header
  }
  let w = row_width(depth + 1)
  let h = curve_h
  let rows : Array[@Ui.ViewNode[DialsMsg, R]] = [header]
  match child_by_key(kids, "mode") {
    Some(mc) =>
      match mc.kind {
        Select(options) => rows.push(select_row(panel, mc, options))
        _ => ()
      }
    None => ()
  }
  if mode == "easing" {
    let x1 = num_of(panel, p + "x1", 0.25)
    let y1 = num_of(panel, p + "y1", 0.1)
    let x2 = num_of(panel, p + "x2", 0.25)
    let y2 = num_of(panel, p + "y2", 1.0)
    let pad_x = 10.0
    let y_lo = -0.3
    let y_hi = 1.3
    let sx = fn(v : Double) { pad_x + v * (w - pad_x * 2.0) }
    let sy = fn(v : Double) { h - (v - y_lo) / (y_hi - y_lo) * h }
    let ux = fn(px : Double) {
      clamp((px - pad_x) / (w - pad_x * 2.0), 0.0, 1.0)
    }
    let uy = fn(py : Double) {
      clamp(y_lo + (h - py) / h * (y_hi - y_lo), -1.0, 2.0)
    }
    let pick = fn(px : Double, py : Double) {
      let d1 = (px - sx(x1)) * (px - sx(x1)) + (py - sy(y1)) * (py - sy(y1))
      let d2 = (px - sx(x2)) * (px - sx(x2)) + (py - sy(y2)) * (py - sy(y2))
      if d1 <= d2 {
        0
      } else {
        1
      }
    }
    let active = drag_part(m, panel.id, c.path)
    let set = fn(part : Int32, px : Double, py : Double, commit : Bool) {
      let r2 = fn(v : Double) { (v * 100.0).round() / 100.0 }
      if part == 0 {
        SetNums(
          panel.id,
          [(p + "x1", r2(ux(px))), (p + "y1", r2(uy(py)))],
          commit,
        )
      } else {
        SetNums(
          panel.id,
          [(p + "x2", r2(ux(px))), (p + "y2", r2(uy(py)))],
          commit,
        )
      }
    }
    let canvas = paint(w, h, testid(panel.id, c.path, suffix=":curve"), fn(b) {
      canvas_bg(b, w, h)
      let (r, g, bl) = ink()
      let (ar, ag, ab) = accent()
      b.draw_line(sx(0.0), sy(0.0), sx(1.0), sy(0.0), 1.0, r, g, bl, a=0.2)
      b.draw_line(sx(0.0), sy(1.0), sx(1.0), sy(1.0), 1.0, r, g, bl, a=0.2)
      b.draw_line(sx(0.0), sy(0.0), sx(x1), sy(y1), 1.0, r, g, bl, a=0.6)
      b.draw_line(sx(1.0), sy(1.0), sx(x2), sy(y2), 1.0, r, g, bl, a=0.6)
      let mut prev = (sx(0.0), sy(0.0))
      for i in 1..<=48 {
        let (bx, by) = bezier_point(x1, y1, x2, y2, i.to_double() / 48.0)
        let pt = (sx(bx), sy(by))
        b.draw_line(prev.0, prev.1, pt.0, pt.1, 2.0, ar, ag, ab)
        prev = pt
      }
      handle_dot(b, sx(x1), sy(y1), 5.0, active == Some(0))
      handle_dot(b, sx(x2), sy(y2), 5.0, active == Some(1))
    })
    rows.push(
      draggable(
        canvas,
        on_start=fn(g) {
          Some(DragStart(panel.id, c.path, pick(g.x0, g.y0), []))
        },
        on_move=fn(g) {
          set(
            drag_part(m, panel.id, c.path).unwrap_or(pick(g.x0, g.y0)),
            g.move_x,
            g.move_y,
            false,
          )
        },
        on_end=fn(g) {
          set(
            drag_part(m, panel.id, c.path).unwrap_or(pick(g.x0, g.y0)),
            g.move_x,
            g.move_y,
            true,
          )
        },
      ),
    )
    let presets = @dials.easing_presets()
    let mut cur = "custom"
    for pr in presets {
      let (a, bb, cc, d) = pr.1
      if (a - x1).abs() < 0.005 &&
        (bb - y1).abs() < 0.005 &&
        (cc - x2).abs() < 0.005 &&
        (d - y2).abs() < 0.005 {
        cur = pr.0
      }
    }
    rows.push(
      @UiNative.hstack(
        spacing=6.0,
        align=Center,
        class="w-full items-center gap-1.5",
        [
          mini_label(
            "\{@dials.fmt_decimal(x1, 2)}, \{@dials.fmt_decimal(y1, 2)}, \{@dials.fmt_decimal(x2, 2)}, \{@dials.fmt_decimal(y2, 2)}",
          ),
          @UiNative.spacer(grow=true),
          @UiNative.menu_button(
            cur,
            presets.map(fn(pr) { (pr.0, pr.0) })[:],
            on_select=fn(name) {
              let mut out = Noop
              for pr in presets {
                if pr.0 == name {
                  let (a, bb, cc, d) = pr.1
                  out = SetNums(
                    panel.id,
                    [
                      (p + "x1", a),
                      (p + "y1", bb),
                      (p + "x2", cc),
                      (p + "y2", d),
                    ],
                    true,
                  )
                }
              }
              out
            },
            selected=cur,
            testid=testid(panel.id, c.path, suffix=":preset"),
            class="text-xs",
          ),
        ],
      ),
    )
  } else {
    let (mass, k, d) = spring_params(panel, c, mode)
    let settle = @dials.spring_settle_time(mass, k, d, cap=4.0)
    let span = settle.max(0.2)
    let mut peak = 1.0
    let samples : Array[Double] = []
    for i in 0..<=80 {
      let v = @dials.spring_position(mass, k, d, span * i.to_double() / 80.0)
      samples.push(v)
      peak = peak.max(v)
    }
    let y_hi = peak.max(1.1) + 0.05
    let canvas = paint(w, h, testid(panel.id, c.path, suffix=":curve"), fn(b) {
      canvas_bg(b, w, h)
      let (r, g, bl) = ink()
      let (ar, ag, ab) = accent()
      let sy = fn(v : Double) { h - 6.0 - v / y_hi * (h - 12.0) }
      b.draw_line(0.0, sy(1.0), w, sy(1.0), 1.0, r, g, bl, a=0.3)
      b.draw_line(0.0, sy(0.0), w, sy(0.0), 1.0, r, g, bl, a=0.15)
      for i in 1..<samples.length() {
        let x0 = w * (i - 1).to_double() / 80.0
        let x1 = w * i.to_double() / 80.0
        b.draw_line(x0, sy(samples[i - 1]), x1, sy(samples[i]), 2.0, ar, ag, ab)
      }
    })
    rows.push(canvas)
    let (dur, bounce) = @dials.spring_duration_from_physics(mass, k, d)
    rows.push(
      mini_label(
        "settles ≈ \{@dials.fmt_decimal(settle, 2)}s · period \{@dials.fmt_decimal(dur, 2)}s · bounce \{@dials.fmt_decimal(bounce, 2)}",
      ),
    )
  }
  for k in transition_keys(mode) {
    match child_by_key(kids, k) {
      Some(kc) =>
        match kc.kind {
          Slider(min~, max~, step~) =>
            rows.push(slider_row(m, panel, kc, min, max, step))
          _ => ()
        }
      None => ()
    }
  }
  @UiNative.vstack(
    spacing=6.0,
    fill_cross=true,
    class="w-full gap-1.5",
    rows[:],
  )
}

///|
fn transition_height(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  default_open : Bool,
  forced_open : Bool,
) -> Double {
  let open = forced_open || is_open(m, fold_key(panel.id, c.path), default_open)
  if !open {
    return 24.0
  }
  let mode = transition_mode(panel, c)
  let has_mode = child_by_key(c.children(), "mode") is Some(_)
  24.0 +
  (if has_mode { 60.0 } else { 0.0 }) +
  curve_h +
  6.0 +
  22.0 +
  transition_keys(mode).length().to_double() * 32.0
}

// ---------------------------------------------------------------------------
// Monitor

///|
fn[R] monitor_row(
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  min : Double?,
  max : Double?,
  depth : Int32,
) -> @Ui.ViewNode[DialsMsg, R] {
  let samples = panel.samples.get(c.path).unwrap_or([])
  let decimals = c.attr_num("decimals", 2.0).to_int()
  let readout = match samples.last() {
    Some(v) => @dials.fmt_decimal(v, decimals) + c.unit
    None => "—"
  }
  let w = (row_width(depth) - label_width - 52.0 - 12.0).max(40.0)
  let h = 22.0
  let (lo, hi) = {
    let mut a = min.unwrap_or(1.0e300)
    let mut b = max.unwrap_or(-1.0e300)
    if min is None || max is None {
      for v in samples {
        if min is None {
          a = a.min(v)
        }
        if max is None {
          b = b.max(v)
        }
      }
    }
    if a > b {
      (0.0, 1.0)
    } else if b - a < 1.0e-9 {
      (a - 1.0, b + 1.0)
    } else {
      let pad = (b - a) * 0.1
      (
        if min is None {
          a - pad
        } else {
          a
        },
        if max is None {
          b + pad
        } else {
          b
        },
      )
    }
  }
  let spark = paint(w, h, testid(panel.id, c.path, suffix=":spark"), fn(b) {
    canvas_bg(b, w, h)
    let (ar, ag, ab) = accent()
    let n = samples.length()
    if n >= 2 {
      let sy = fn(v : Double) {
        h - 3.0 - clamp((v - lo) / (hi - lo), 0.0, 1.0) * (h - 6.0)
      }
      let step = w / (n - 1).to_double()
      for i in 1..<n {
        b.draw_line(
          (i - 1).to_double() * step,
          sy(samples[i - 1]),
          i.to_double() * step,
          sy(samples[i]),
          1.5,
          ar,
          ag,
          ab,
        )
      }
      b.fill_circle(w - 1.5, sy(samples[n - 1]), 2.0, ar, ag, ab)
    }
  })
  @UiNative.hstack(
    spacing=6.0,
    align=Center,
    class="w-full items-center gap-1.5",
    [
      caption(c.label, width=label_width, tooltip=c.description),
      spark,
      @UiNative.label(
        readout,
        role=Caption,
        width=52.0,
        align=End,
        testid=testid(panel.id, c.path, suffix=":readout"),
        class="text-xs font-mono tabular-nums text-right \{pal().text}",
      ),
    ],
  )
}

// ---------------------------------------------------------------------------
// Image

///|
fn[R] image_row(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  options : Array[@dials.DialOption],
) -> @Ui.ViewNode[DialsMsg, R] {
  let cur = str_of(panel, c.path)
  let modified = panel.is_modified(c.path)
  let thumbs : Array[@Ui.ViewNode[DialsMsg, R]] = options.map(fn(o) {
    let on = o.value == cur
    @UiNative.box(
      on_press=SetStr(panel.id, c.path, o.value),
      tooltip=o.label,
      testid=testid(panel.id, c.path, suffix=":" + o.label),
      class=if on {
        "rounded border-2 border-sky-400 overflow-hidden"
      } else {
        "rounded border \{pal().rule} overflow-hidden opacity-80"
      },
      [
        @UiNative.image(
          FilePath(o.value),
          fit=Cover,
          width=44.0,
          height=32.0,
          corner_radius=3.0,
        ),
      ],
    )
  })
  let rows : Array[@Ui.ViewNode[DialsMsg, R]] = [
    @UiNative.hstack(align=Center, class="w-full items-center", [
      caption(c.label, modified~, grow=true, tooltip=c.description),
      reset_button(panel.id, c.path, modified),
    ]),
  ]
  if thumbs.length() > 0 {
    rows.push(
      @UiNative.hstack(
        spacing=4.0,
        wrap=Wrap,
        class="w-full flex-wrap gap-1",
        thumbs[:],
      ),
    )
  }
  let custom = cur != "" && !options.iter().any(fn(o) { o.value == cur })
  if custom {
    rows.push(
      @UiNative.image(
        FilePath(cur),
        fit=Contain,
        height=72.0,
        corner_radius=4.0,
        grow=true,
      ),
    )
  }
  let draft = editing_here(m, panel.id, c.path)
  rows.push(
    @UiNative.text_field(
      value=draft.unwrap_or(cur),
      on_edit=fn(t) { EditText(panel.id, c.path, t) },
      on_submit=fn(_) { CommitEdit },
      on_key_down=fn(k) { if k == "Escape" { Some(EditKey(k)) } else { None } },
      placeholder="Image URL or data URL",
      grow=true,
      testid=testid(panel.id, c.path, suffix=":url"),
      class="text-xs font-mono px-1.5 py-0.5 rounded \{pal().field} w-full",
    ),
  )
  @UiNative.vstack(spacing=4.0, fill_cross=true, class="w-full gap-1", rows[:])
}

///|
fn image_height(
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  options : Array[@dials.DialOption],
) -> Double {
  let cur = str_of(panel, c.path)
  let custom = cur != "" && !options.iter().any(fn(o) { o.value == cur })
  22.0 +
  (if options.length() > 0 { 40.0 } else { 0.0 }) +
  (if custom { 76.0 } else { 0.0 }) +
  28.0
}

// ---------------------------------------------------------------------------
// Bezier path

///|
fn path_box(c : @dials.DialControlMeta) -> (Double, Double) {
  (c.attr_num("width", 100.0).max(1.0), c.attr_num("height", 100.0).max(1.0))
}

///|
fn path_canvas_size(
  c : @dials.DialControlMeta,
  depth : Int32,
) -> (Double, Double, Double) {
  let (vw, vh) = path_box(c)
  let w = row_width(depth)
  let s = (w / vw).min(150.0 / vh)
  (vw * s, vh * s, s)
}

///|
/// Points of node \`i\`: part 0 anchor, 1 incoming handle, 2 outgoing handle.
fn path_part_xy(n : @dials.DialPathNode, k : Int32) -> (Double, Double) {
  match k {
    1 => (n.in_x, n.in_y)
    2 => (n.out_x, n.out_y)
    _ => (n.x, n.y)
  }
}

///|
fn[R] path_row(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  depth : Int32,
) -> @Ui.ViewNode[DialsMsg, R] {
  let raw = str_of(panel, c.path)
  let modified = panel.is_modified(c.path)
  let (vw, vh) = path_box(c)
  let (w, h, s) = path_canvas_size(c, depth)
  let path = @dials.parse_svg_path(raw).unwrap_or({
    nodes: [
      @dials.DialPathNode::at(vw * 0.1, vh * 0.9),
      @dials.DialPathNode::at(vw * 0.9, vh * 0.1),
    ],
    closed: false,
  })
  let emit = fn(
    nodes : Array[@dials.DialPathNode],
    closed : Bool,
    commit : Bool,
  ) {
    SetText(
      panel.id,
      c.path,
      @dials.DialPath::{ nodes, closed, }.to_svg(),
      commit,
    )
  }
  let pick = fn(px : Double, py : Double) -> Int32 {
    let mut best = -1
    let mut best_d = 14.0 * 14.0
    for i, n in path.nodes {
      for k in [0, 1, 2] {
        let (x, y) = path_part_xy(n, k)
        let dx = x * s - px
        let dy = y * s - py
        let d = dx * dx + dy * dy
        // anchors win ties over handles sitting on them
        if d < best_d || (d <= best_d && k == 0) {
          best_d = d
          best = i * 3 + k
        }
      }
    }
    best
  }
  let moved = fn(
    part : Int32,
    origin : Array[Double],
    g : @UiHostCore.PanGesture,
  ) {
    let i = part / 3
    let k = part % 3
    let nodes = path.nodes.copy()
    if i < 0 || i >= nodes.length() || origin.length() < 6 {
      return nodes
    }
    let ddx = g.dx / s
    let ddy = g.dy / s
    let cx = fn(v : Double) { clamp(v, 0.0, vw) }
    let cy = fn(v : Double) { clamp(v, 0.0, vh) }
    let n = nodes[i]
    nodes[i] = match k {
      0 =>
        {
          x: cx(origin[0] + ddx),
          y: cy(origin[1] + ddy),
          in_x: cx(origin[2] + ddx),
          in_y: cy(origin[3] + ddy),
          out_x: cx(origin[4] + ddx),
          out_y: cy(origin[5] + ddy),
        }
      1 => { ..n, in_x: cx(origin[2] + ddx), in_y: cy(origin[3] + ddy), }
      _ => { ..n, out_x: cx(origin[4] + ddx), out_y: cy(origin[5] + ddy), }
    }
    nodes
  }
  let drag = match m.drag {
    Some(d) if d.panel_id == panel.id && d.path == c.path => Some(d)
    _ => None
  }
  let canvas = paint(w, h, testid(panel.id, c.path, suffix=":path"), fn(b) {
    canvas_bg(b, w, h)
    let (r, g, bl) = ink()
    let (ar, ag, ab) = accent()
    for i in 1..<4 {
      let gx = w * i.to_double() / 4.0
      let gy = h * i.to_double() / 4.0
      b.draw_line(gx, 0.0, gx, h, 1.0, r, g, bl, a=0.08)
      b.draw_line(0.0, gy, w, gy, 1.0, r, g, bl, a=0.08)
    }
    let pts = path.flatten(per_segment=20)
    for i in 1..<pts.length() {
      b.draw_line(
        pts[i - 1].0 * s,
        pts[i - 1].1 * s,
        pts[i].0 * s,
        pts[i].1 * s,
        2.0,
        ar,
        ag,
        ab,
      )
    }
    for n in path.nodes {
      for k in [1, 2] {
        let (hx, hy) = path_part_xy(n, k)
        if (hx - n.x).abs() > 1.0e-6 || (hy - n.y).abs() > 1.0e-6 {
          b.draw_line(n.x * s, n.y * s, hx * s, hy * s, 1.0, r, g, bl, a=0.6)
          b.stroke_circle(hx * s, hy * s, 3.0, 1.5, r, g, bl)
        }
      }
    }
    for i, n in path.nodes {
      let active = match drag {
        Some(d) => d.part / 3 == i
        None => false
      }
      handle_dot(b, n.x * s, n.y * s, 4.5, active)
    }
  })
  let editor = draggable(
    canvas,
    on_start=fn(g) {
      let part = pick(g.x0, g.y0)
      if part < 0 {
        None
      } else {
        let n = path.nodes[part / 3]
        Some(
          DragStart(panel.id, c.path, part, [
            n.x,
            n.y,
            n.in_x,
            n.in_y,
            n.out_x,
            n.out_y,
          ]),
        )
      }
    },
    on_move=fn(g) {
      match drag {
        Some(d) => emit(moved(d.part, d.origin, g), path.closed, false)
        None => Noop
      }
    },
    on_end=fn(g) {
      match drag {
        Some(d) => emit(moved(d.part, d.origin, g), path.closed, true)
        None => Noop
      }
    },
  )
  let add_node = fn() {
    let nodes = path.nodes.copy()
    let last = nodes[nodes.length() - 1]
    let first = nodes[0]
    let (nx, ny) = if path.closed {
      ((last.x + first.x) / 2.0, (last.y + first.y) / 2.0)
    } else {
      (clamp(last.x + vw * 0.15, 0.0, vw), clamp(last.y, 0.0, vh))
    }
    nodes.push(@dials.DialPathNode::at(nx, ny))
    emit(nodes, path.closed, true)
  }
  let remove_node = fn() {
    let nodes = path.nodes.copy()
    if nodes.length() > 2 {
      ignore(nodes.pop())
    }
    emit(nodes, path.closed, true)
  }
  @UiNative.vstack(spacing=4.0, fill_cross=true, class="w-full gap-1", [
    @UiNative.hstack(
      spacing=4.0,
      align=Center,
      class="w-full items-center gap-1",
      [
        caption(c.label, modified~, grow=true, tooltip=c.description),
        mini_label("\{path.nodes.length()} pts"),
        @UiNative.button(
          "+",
          on_press=add_node(),
          variant="ghost",
          width=20.0,
          tooltip="Add point",
          testid=testid(panel.id, c.path, suffix=":add"),
          class="text-xs px-1 \{pal().text}",
        ),
        @UiNative.button(
          "−",
          on_press=remove_node(),
          variant="ghost",
          width=20.0,
          tooltip="Remove last point",
          testid=testid(panel.id, c.path, suffix=":remove"),
          class="text-xs px-1 \{pal().text}",
        ),
        @UiNative.button(
          if path.closed {
            "◯"
          } else {
            "◠"
          },
          on_press=emit(path.nodes, !path.closed, true),
          variant="ghost",
          width=20.0,
          tooltip=if path.closed { "Open path" } else { "Close path" },
          testid=testid(panel.id, c.path, suffix=":close"),
          class="text-xs px-1 \{pal().text}",
        ),
        reset_button(panel.id, c.path, modified),
      ],
    ),
    editor,
  ])
}

// ---------------------------------------------------------------------------
// Color formats and gradient fills

///|
fn[R] color_format_menu(
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  value : String,
) -> @Ui.ViewNode[DialsMsg, R] {
  let fmt = @dials.detect_color_format(value)
  @UiNative.menu_button(
    fmt.label(),
    @dials.color_formats().map(fn(f) { (f.id(), f.label()) })[:],
    on_select=fn(id) {
      match @dials.DialColorFormat::from_id(id) {
        Some(f) =>
          match @dials.convert_css_color(value, f) {
            Some(s) => SetStr(panel.id, c.path, s)
            None => Noop
          }
        None => Noop
      }
    },
    selected=fmt.id(),
    variant="ghost",
    testid=testid(panel.id, c.path, suffix=":format"),
    class="text-[10px] px-1",
  )
}

///|
/// Hex for the native color well; edits keep the value's notation.
fn well_hex(value : String) -> String {
  match @dials.convert_css_color(value, Hex) {
    Some(h) =>
      if h.length() == 9 {
        h.clamped_view(end=7).to_owned()
      } else {
        h
      }
    None => "#000000"
  }
}

///|
fn from_well(hex : String, previous : String) -> String {
  let (_, _, _, a) = @dials.parse_css_color(previous).unwrap_or(
    (0.0, 0.0, 0.0, 1.0),
  )
  let (r, g, b, _) = @dials.parse_css_color(hex).unwrap_or((0.0, 0.0, 0.0, 1.0))
  @dials.format_css_color(r, g, b, a, @dials.detect_color_format(previous))
}

///|
fn gradient_kind_id(value : String) -> String {
  match @dials.parse_css_gradient(value) {
    Some(g) => g.kind.id()
    None => "solid"
  }
}

///|
fn[R] fill_swatch(
  value : String,
  w : Double,
  h : Double,
  tid : String,
) -> @Ui.ViewNode[DialsMsg, R] {
  paint(w, h, tid, fn(b) {
    match @dials.parse_css_gradient(value) {
      Some(g) => {
        let n = (w / 2.0).ceil().to_int().max(1)
        let seg = w / n.to_double()
        for i in 0..<n {
          let (r, gg, bl, a) = g.sample((i.to_double() + 0.5) / n.to_double())
          b.fill_rect(i.to_double() * seg, 0.0, seg + 0.5, h, r, gg, bl, a~)
        }
      }
      None =>
        match @dials.parse_css_color(value) {
          Some((r, g, bl, a)) => b.fill_rect(0.0, 0.0, w, h, r, g, bl, a~)
          None => ()
        }
    }
    let (ir, ig, ib) = ink()
    b.stroke_rect(0.5, 0.5, w - 1.0, h - 1.0, 1.0, ir, ig, ib, a=0.3)
  })
}

///|
fn[R] color_row_rich(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  depth : Int32,
) -> @Ui.ViewNode[DialsMsg, R] {
  let value = str_of(panel, c.path)
  let modified = panel.is_modified(c.path)
  let allow_gradient = c.attr_bool("gradient")
  let gradient = if allow_gradient {
    @dials.parse_css_gradient(value)
  } else {
    None
  }
  let row : Array[@Ui.ViewNode[DialsMsg, R]] = [
    caption(c.label, modified~, grow=true, tooltip=c.description),
  ]
  match gradient {
    Some(_) =>
      row.push(
        fill_swatch(
          value,
          36.0,
          20.0,
          testid(panel.id, c.path, suffix=":swatch"),
        ),
      )
    None => {
      row.push(
        @UiKitSystem.color_well(
          hex=@Ui.Bind::of(well_hex(value), fn(h) {
            (active_dispatch.val)(SetStr(panel.id, c.path, from_well(h, value)))
          }),
          width=36.0,
          height=20.0,
          testid=testid(panel.id, c.path),
        ),
      )
      row.push(color_format_menu(panel, c, value))
    }
  }
  if allow_gradient {
    let kind = gradient_kind_id(value)
    row.push(
      @UiNative.menu_button(
        match kind {
          "linear" => "Linear"
          "radial" => "Radial"
          "conic" => "Angular"
          _ => "Solid"
        },
        [
          ("solid", "Solid"),
          ("linear", "Linear"),
          ("radial", "Radial"),
          ("conic", "Angular"),
        ][:],
        on_select=fn(id) {
          let next = match (id, gradient) {
            ("solid", Some(g)) => {
              let i = m.stops.get(fold_key(panel.id, c.path)).unwrap_or(0)
              match g.stops.get(i) {
                Some(s) => s.color
                None => g.stops[0].color
              }
            }
            ("solid", None) => value
            (k, Some(g)) =>
              match @dials.DialGradientKind::from_id(k) {
                Some(gk) => { ..g, kind: gk, }.to_css()
                None => value
              }
            (k, None) =>
              match @dials.DialGradientKind::from_id(k) {
                Some(gk) => @dials.gradient_from_color(value, kind=gk).to_css()
                None => value
              }
          }
          if next == value {
            Noop
          } else {
            SetStr(panel.id, c.path, next)
          }
        },
        selected=kind,
        variant="ghost",
        testid=testid(panel.id, c.path, suffix=":kind"),
        class="text-[10px] px-1",
      ),
    )
  }
  let long_value = gradient is None && @dials.detect_color_format(value) != Hex
  if gradient is None && !long_value {
    row.push(value_cell(m, panel.id, c.path, value, width=74.0))
  }
  row.push(reset_button(panel.id, c.path, modified))
  let head = @UiNative.hstack(
    spacing=6.0,
    align=Center,
    class="w-full items-center gap-1.5",
    row[:],
  )
  match gradient {
    Some(g) =>
      @UiNative.vstack(
        spacing=4.0,
        fill_cross=true,
        class="w-full gap-1",
        [head, ..gradient_editor(m, panel, c, g, depth)],
      )
    None =>
      if long_value {
        @UiNative.vstack(spacing=4.0, fill_cross=true, class="w-full gap-1", [
          head,
          value_cell(m, panel.id, c.path, value, width=row_width(depth)),
        ])
      } else {
        head
      }
  }
}

///|
fn[R] gradient_editor(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  g : @dials.DialGradient,
  depth : Int32,
) -> Array[@Ui.ViewNode[DialsMsg, R]] {
  let key = fold_key(panel.id, c.path)
  let stops = g.stops.copy()
  stops.sort_by(fn(a, b) { a.position.compare(b.position) })
  let sel = m.stops.get(key).unwrap_or(0).min(stops.length() - 1).max(0)
  let w = row_width(depth)
  let h = 22.0
  let inset = 6.0
  let fx = fn(t : Double) { inset + t * (w - inset * 2.0) }
  let set_css = fn(next : @dials.DialGradient, commit : Bool) {
    SetText(panel.id, c.path, next.to_css(), commit)
  }
  let pick = fn(px : Double) {
    let mut best = 0
    let mut best_d = 1.0e9
    for i, s in stops {
      let d = (fx(s.position) - px).abs()
      if d < best_d {
        best_d = d
        best = i
      }
    }
    best
  }
  let move_stop = fn(i : Int32, px : Double, commit : Bool) {
    let lo = if i > 0 { stops[i - 1].position } else { 0.0 }
    let hi = if i + 1 < stops.length() { stops[i + 1].position } else { 1.0 }
    let t = clamp((px - inset) / (w - inset * 2.0), lo, hi)
    let next = stops.mapi(fn(j, s) {
      if j == i {
        { ..s, position: t, }
      } else {
        s
      }
    })
    set_css({ ..g, stops: next, }, commit)
  }
  let ramp = paint(w, h, testid(panel.id, c.path, suffix=":ramp"), fn(b) {
    let n = ((w - inset * 2.0) / 2.0).ceil().to_int().max(1)
    let seg = (w - inset * 2.0) / n.to_double()
    for i in 0..<n {
      let (r, gg, bl, a) = g.sample((i.to_double() + 0.5) / n.to_double())
      b.fill_rect(
        inset + i.to_double() * seg,
        3.0,
        seg + 0.5,
        h - 10.0,
        r,
        gg,
        bl,
        a~,
      )
    }
    let (ir, ig, ib) = ink()
    b.stroke_rect(inset, 3.0, w - inset * 2.0, h - 10.0, 1.0, ir, ig, ib, a=0.3)
    for i, s in stops {
      let (r, gg, bl, _) = @dials.parse_css_color(s.color).unwrap_or(
        (0.0, 0.0, 0.0, 1.0),
      )
      let x = fx(s.position)
      let (ar, ag, ab) = accent()
      if i == sel {
        b.fill_circle(x, h - 5.0, 5.5, ar, ag, ab)
      } else {
        b.fill_circle(x, h - 5.0, 5.5, ir, ig, ib, a=0.8)
      }
      b.fill_circle(x, h - 5.0, 3.5, r, gg, bl)
    }
  })
  let ramp_node = draggable(
    ramp,
    on_start=fn(gest) { Some(DragStart(panel.id, c.path, pick(gest.x0), [])) },
    on_move=fn(gest) {
      move_stop(
        drag_part(m, panel.id, c.path).unwrap_or(pick(gest.x0)),
        gest.move_x,
        false,
      )
    },
    on_end=fn(gest) {
      move_stop(
        drag_part(m, panel.id, c.path).unwrap_or(pick(gest.x0)),
        gest.move_x,
        true,
      )
    },
  )
  let cur = stops[sel]
  let set_stop_color = fn(hex : String) {
    let next = stops.mapi(fn(j, s) {
      if j == sel {
        { ..s, color: from_well(hex, s.color), }
      } else {
        s
      }
    })
    set_css({ ..g, stops: next, }, true)
  }
  let add_stop = fn() {
    let next_pos = if sel + 1 < stops.length() {
      (cur.position + stops[sel + 1].position) / 2.0
    } else if sel > 0 {
      (cur.position + stops[sel - 1].position) / 2.0
    } else {
      0.5
    }
    let (r, gg, bl, a) = g.sample(next_pos)
    let added = stops.copy()
    added.push({
      color: @dials.format_css_color(r, gg, bl, a, Hex),
      position: next_pos,
    })
    set_css({ ..g, stops: added, }, true)
  }
  let remove_stop = fn() {
    if stops.length() <= 2 {
      Noop
    } else {
      let next = stops.copy()
      ignore(next.remove(sel))
      set_css({ ..g, stops: next, }, true)
    }
  }
  let stop_row : Array[@Ui.ViewNode[DialsMsg, R]] = [
    mini_label("stop \{sel + 1}/\{stops.length()}"),
    @UiKitSystem.color_well(
      hex=@Ui.Bind::of(well_hex(cur.color), fn(h) {
        (active_dispatch.val)(set_stop_color(h))
      }),
      width=30.0,
      height=18.0,
      testid=testid(panel.id, c.path, suffix=":stop-color"),
    ),
    mini_label(@dials.fmt_decimal(cur.position * 100.0, 1) + "%"),
    @UiNative.spacer(grow=true),
    @UiNative.button(
      "+",
      on_press=add_stop(),
      variant="ghost",
      width=20.0,
      tooltip="Add stop",
      testid=testid(panel.id, c.path, suffix=":stop-add"),
      class="text-xs px-1 \{pal().text}",
    ),
    @UiNative.button(
      "−",
      on_press=remove_stop(),
      variant="ghost",
      width=20.0,
      disabled=stops.length() <= 2,
      tooltip="Delete stop",
      testid=testid(panel.id, c.path, suffix=":stop-remove"),
      class="text-xs px-1 \{pal().text}",
    ),
  ]
  let out : Array[@Ui.ViewNode[DialsMsg, R]] = [
    ramp_node,
    @UiNative.hstack(
      spacing=6.0,
      align=Center,
      class="w-full items-center gap-1.5",
      stop_row[:],
    ),
  ]
  let geo : Array[@Ui.ViewNode[DialsMsg, R]] = []
  match g.kind {
    Linear | Conic => {
      geo.push(mini_label(if g.kind == Linear { "angle" } else { "from" }))
      geo.push(
        knob(g.angle, testid(panel.id, c.path, suffix=":angle"), fn(
          deg,
          commit,
        ) {
          set_css({ ..g, angle: deg, }, commit)
        }),
      )
      geo.push(mini_label(@dials.fmt_decimal(g.angle, 0) + "°", width=34.0))
    }
    Radial => ()
  }
  match g.kind {
    Radial | Conic => {
      geo.push(mini_label("x"))
      geo.push(
        @UiNative.slider(
          value=g.cx,
          on_change=fn(v) { set_css({ ..g, cx: v, }, false) },
          min=0.0,
          max=1.0,
          step=0.01,
          grow=true,
          testid=testid(panel.id, c.path, suffix=":cx"),
          class="flex-1 min-w-0 w-0",
        ),
      )
      geo.push(mini_label("y"))
      geo.push(
        @UiNative.slider(
          value=g.cy,
          on_change=fn(v) { set_css({ ..g, cy: v, }, false) },
          min=0.0,
          max=1.0,
          step=0.01,
          grow=true,
          testid=testid(panel.id, c.path, suffix=":cy"),
          class="flex-1 min-w-0 w-0",
        ),
      )
    }
    Linear => ()
  }
  if geo.length() > 0 {
    out.push(
      @UiNative.hstack(
        spacing=6.0,
        align=Center,
        class="w-full items-center gap-1.5",
        geo[:],
      ),
    )
  }
  out
}

///|
fn color_height(panel : @dials.DialPanel, c : @dials.DialControlMeta) -> Double {
  let value = str_of(panel, c.path)
  if c.attr_bool("gradient") && @dials.parse_css_gradient(value) is Some(_) {
    26.0 + 4.0 + 22.0 + 4.0 + 22.0 + 4.0 + 30.0
  } else if @dials.detect_color_format(value) != Hex {
    26.0 + 4.0 + 24.0
  } else {
    26.0
  }
}

// ---------------------------------------------------------------------------
// Dispatch helpers used by \`control_row\` / \`estimate_rows\`

///|
fn vector_height(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  default_open : Bool,
  forced_open : Bool,
) -> Double {
  let open = forced_open || is_open(m, fold_key(panel.id, c.path), default_open)
  if open {
    24.0 + c.children().length().to_double() * 32.0
  } else {
    24.0
  }
}

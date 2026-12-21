///|
/// Rendering: one card per panel, a header menu (reset / undo / redo / copy /
/// presets), and one row per control mapped onto native widgets.

///|
let label_width : Double = 84.0

///|
let value_width : Double = 48.0

///|
/// Resolved class fragments for one appearance.
priv struct DialsPalette {
  strong : String
  text : String
  muted : String
  faint : String
  field : String
  button : String
  rule : String
  accent : String
  ok : String
  warn : String
  surface : String
}

///|
fn DialsAppearance::palette(self : DialsAppearance) -> DialsPalette {
  match self {
    System =>
      {
        strong: "text-foreground",
        text: "text-foreground",
        muted: "text-muted-foreground",
        faint: "text-muted-foreground",
        field: "bg-background text-foreground border border-border",
        button: "bg-card text-foreground border border-border",
        rule: "border-border",
        accent: "text-primary",
        ok: "text-emerald-500",
        warn: "text-amber-500",
        surface: "bg-card border border-border text-foreground",
      }
    Overlay =>
      {
        strong: "text-white",
        text: "text-white/85",
        muted: "text-white/70",
        faint: "text-white/60",
        field: "bg-black/30 text-white",
        button: "bg-white/10 text-white",
        rule: "border-white/10",
        accent: "text-sky-300",
        ok: "text-emerald-300",
        warn: "text-amber-300",
        surface: "bg-[#0b1220d9] border border-white/15 backdrop-blur-md text-white",
      }
  }
}

///|
/// Palette of the panel being rendered. Set at the top of \`dials_view\`; every
/// row helper runs synchronously inside that call.
let active_palette : Ref[DialsPalette] = { val: System.palette(), }

///|
let active_dispatch : Ref[(DialsMsg) -> Unit] = { val: fn(_) { () }, }

///|
fn pal() -> DialsPalette {
  active_palette.val
}

///|
fn testid(panel_id : String, path : String, suffix~ : String = "") -> String {
  "dial:" + panel_id + "/" + path + suffix
}

///|
fn[R] caption(
  text : String,
  modified~ : Bool = false,
  width? : Double,
  grow~ : Bool = false,
  tooltip? : String,
) -> @Ui.ViewNode[DialsMsg, R] {
  let tip = match tooltip {
    Some("") => None
    t => t
  }
  @UiNative.label(
    text,
    role=Caption,
    color=if modified { Primary } else { Secondary },
    weight=if modified { Medium } else { Regular },
    width?,
    grow~,
    tooltip?=tip,
    class=if modified {
      "text-xs \{pal().strong} truncate"
    } else {
      "text-xs \{pal().muted} truncate"
    },
  )
}

///|
fn[R] reset_button(
  panel_id : String,
  path : String,
  modified : Bool,
) -> @Ui.ViewNode[DialsMsg, R] {
  if modified {
    @UiNative.button(
      "↺",
      on_press=ResetValue(panel_id, path),
      variant="ghost",
      width=20.0,
      height=20.0,
      tooltip="Reset to default",
      testid=testid(panel_id, path, suffix=":reset"),
      class="text-xs px-1 \{pal().muted}",
    )
  } else {
    // same box as the button so rows keep their height when it appears
    @UiNative.spacer(grow=false, width=20.0, height=20.0)
  }
}

///|
fn editing_here(m : DialsModel, panel_id : String, path : String) -> String? {
  match m.editing {
    Some(e) if e.panel_id == panel_id && e.path == path => Some(e.text)
    _ => None
  }
}

///|
/// Click-to-edit value cell: a ghost button showing the value, swapped for a
/// text field while editing (Enter commits, Esc cancels, ↑/↓ step).
fn[R] value_cell(
  m : DialsModel,
  panel_id : String,
  path : String,
  shown : String,
  width~ : Double = value_width,
) -> @Ui.ViewNode[DialsMsg, R] {
  match editing_here(m, panel_id, path) {
    Some(text) =>
      @UiNative.text_field(
        value=text,
        on_edit=fn(t) { EditText(panel_id, path, t) },
        on_submit=fn(_) { CommitEdit },
        on_key_down=fn(k) {
          match k {
            "Escape" | "ArrowUp" | "ArrowDown" | "PageUp" | "PageDown" =>
              Some(EditKey(k))
            _ => None
          }
        },
        width~,
        testid=testid(panel_id, path, suffix=":edit"),
        class="text-xs font-mono px-1 rounded \{pal().field}",
      )
    None =>
      @UiNative.button(
        shown,
        on_press=BeginEdit(panel_id, path, shown),
        variant="ghost",
        width~,
        tooltip="Click to type a value",
        testid=testid(panel_id, path, suffix=":value"),
        class="text-xs font-mono tabular-nums px-1 \{pal().text}",
      )
  }
}

///|
fn[R] slider_row(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  min : Double,
  max : Double,
  step : Double,
) -> @Ui.ViewNode[DialsMsg, R] {
  let v = match panel.value(c.path) {
    Some(Num(n)) => n
    _ => min
  }
  let modified = panel.is_modified(c.path)
  let shown = @dials.format_dial_number(v, step) +
    (if c.unit == "" { "" } else { c.unit })
  let control : @Ui.ViewNode[DialsMsg, R] = if c.widget == "stepper" {
    @UiNative.hstack(grow=true, justify=End, align=Center, [
      @UiKitSystem.stepper(
        value=@Ui.Bind::of(v, fn(x) {
          (active_dispatch.val)(SetNum(panel.id, c.path, x))
        }),
        min~,
        max~,
        step~,
        testid=testid(panel.id, c.path),
      ),
    ])
  } else {
    @UiNative.slider(
      value=v,
      on_change=fn(x) { SetNum(panel.id, c.path, x) },
      min~,
      max~,
      step~,
      grow=true,
      testid=testid(panel.id, c.path),
      class="flex-1 min-w-0 w-0",
    )
  }
  @UiNative.hstack(
    spacing=6.0,
    align=Center,
    fill_cross=false,
    class="w-full items-center gap-1.5",
    [
      caption(c.label, modified~, width=label_width, tooltip=c.description),
      control,
      value_cell(m, panel.id, c.path, shown),
      reset_button(panel.id, c.path, modified),
    ],
  )
}

///|
fn[R] toggle_row(
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
) -> @Ui.ViewNode[DialsMsg, R] {
  let on = match panel.value(c.path) {
    Some(BoolVal(b)) => b
    _ => false
  }
  let modified = panel.is_modified(c.path)
  @UiNative.hstack(
    spacing=6.0,
    align=Center,
    class="w-full items-center gap-1.5",
    [
      caption(c.label, modified~, grow=true, tooltip=c.description),
      @UiNative.switch(
        checked=on,
        on_change=fn(b) { SetBool(panel.id, c.path, b) },
        testid=testid(panel.id, c.path),
      ),
      reset_button(panel.id, c.path, modified),
    ],
  )
}

///|
/// Segmented when the options are few and short; native menu otherwise.
pub fn use_segmented(
  c : @dials.DialControlMeta,
  options : Array[@dials.DialOption],
) -> Bool {
  match c.widget {
    "segmented" => true
    "menu" | "origin" | "shape3d" => false
    _ => {
      let mut chars = 0
      for o in options {
        chars += o.label.length()
      }
      options.length() <= 4 && chars <= 26
    }
  }
}

///|
fn[R] select_row(
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  options : Array[@dials.DialOption],
) -> @Ui.ViewNode[DialsMsg, R] {
  let cur = match panel.value(c.path) {
    Some(StrVal(s)) => s
    _ => ""
  }
  let modified = panel.is_modified(c.path)
  let items = options.map(fn(o) { (o.value, o.label) })
  if use_segmented(c, options) {
    @UiNative.vstack(spacing=4.0, fill_cross=true, class="w-full gap-1", [
      @UiNative.hstack(align=Center, class="w-full items-center", [
        caption(c.label, modified~, grow=true, tooltip=c.description),
        reset_button(panel.id, c.path, modified),
      ]),
      @UiNative.segmented(
        items[:],
        selected=cur,
        on_change=fn(v) { SetStr(panel.id, c.path, v) },
        grow=true,
        testid=testid(panel.id, c.path),
      ),
    ])
  } else {
    let mut cur_label = cur
    for o in options {
      if o.value == cur {
        cur_label = o.label
      }
    }
    @UiNative.hstack(
      spacing=6.0,
      align=Center,
      class="w-full items-center gap-1.5",
      [
        caption(c.label, modified~, width=label_width, tooltip=c.description),
        @UiNative.hstack(grow=true, justify=End, [
          @UiNative.menu_button(
            cur_label,
            items[:],
            on_select=fn(v) { SetStr(panel.id, c.path, v) },
            selected=cur,
            testid=testid(panel.id, c.path),
            class="text-xs",
          ),
        ]),
        reset_button(panel.id, c.path, modified),
      ],
    )
  }
}

///|
fn[R] color_row(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
) -> @Ui.ViewNode[DialsMsg, R] {
  let hex = match panel.value(c.path) {
    Some(StrVal(s)) => s
    _ => "#000000"
  }
  let modified = panel.is_modified(c.path)
  @UiNative.hstack(
    spacing=6.0,
    align=Center,
    class="w-full items-center gap-1.5",
    [
      caption(c.label, modified~, grow=true, tooltip=c.description),
      @UiKitSystem.color_well(
        hex=@Ui.Bind::of(hex, fn(h) {
          (active_dispatch.val)(SetStr(panel.id, c.path, h))
        }),
        width=36.0,
        height=20.0,
        testid=testid(panel.id, c.path),
      ),
      value_cell(m, panel.id, c.path, hex, width=74.0),
      reset_button(panel.id, c.path, modified),
    ],
  )
}

///|
fn[R] text_row(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  placeholder : String,
) -> @Ui.ViewNode[DialsMsg, R] {
  let cur = match panel.value(c.path) {
    Some(StrVal(s)) => s
    _ => ""
  }
  let modified = panel.is_modified(c.path)
  let draft = editing_here(m, panel.id, c.path)
  let dirty = match draft {
    Some(t) => t != cur
    None => false
  }
  @UiNative.vstack(spacing=4.0, fill_cross=true, class="w-full gap-1", [
    @UiNative.hstack(align=Center, class="w-full items-center", [
      caption(
        if dirty {
          c.label + "  · ↵ to apply"
        } else {
          c.label
        },
        modified~,
        grow=true,
        tooltip=c.description,
      ),
      reset_button(panel.id, c.path, modified),
    ]),
    @UiNative.text_field(
      value=draft.unwrap_or(cur),
      on_edit=fn(t) { EditText(panel.id, c.path, t) },
      on_submit=fn(_) { CommitEdit },
      on_key_down=fn(k) { if k == "Escape" { Some(EditKey(k)) } else { None } },
      placeholder~,
      grow=true,
      testid=testid(panel.id, c.path),
      class="text-xs font-mono px-1.5 py-0.5 rounded \{pal().field} w-full",
    ),
  ])
}

///|
fn[R] action_row(
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
) -> @Ui.ViewNode[DialsMsg, R] {
  @UiNative.button(
    c.label,
    on_press=Trigger(panel.id, c.path),
    variant="secondary",
    grow=true,
    tooltip?=if c.description == "" { None } else { Some(c.description) },
    testid=testid(panel.id, c.path),
    class="text-xs px-2 py-1 rounded-md \{pal().button} w-full",
  )
}

///|
fn widget_badge(widget : String) -> String {
  match widget {
    "spring" => "spring"
    "point2d" => "xy"
    "vec3" => "xyz"
    _ => ""
  }
}

///|
fn[R] folder_row(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  children : Array[@dials.DialControlMeta],
  default_open : Bool,
  depth : Int32,
  forced_open : Bool,
) -> @Ui.ViewNode[DialsMsg, R] {
  let key = fold_key(panel.id, c.path)
  let open = forced_open || is_open(m, key, default_open)
  let changed = panel.modified_count(controls=children)
  let badge = widget_badge(c.widget)
  let title = c.label +
    (if badge == "" { "" } else { "  ·  " + badge }) +
    (if changed > 0 { "  (\{changed})" } else { "" })
  let header : @Ui.ViewNode[DialsMsg, R] = @UiNative.hstack(
    align=Center,
    class="w-full items-center",
    [
      @UiNative.button(
        if open {
          "▾"
        } else {
          "▸"
        },
        on_press=ToggleFold(key),
        variant="ghost",
        width=18.0,
        testid=testid(panel.id, c.path, suffix=":fold"),
        class="text-xs \{pal().muted} px-0",
      ),
      @UiNative.label(
        title,
        role=Caption,
        weight=Medium,
        color=Primary,
        grow=true,
        tooltip?=if c.description == "" { None } else { Some(c.description) },
        class="text-xs font-medium \{pal().text}",
      ),
      if changed > 0 {
        @UiNative.button(
          "↺",
          on_press=PanelMenu(panel.id, "reset-folder:" + c.path),
          variant="ghost",
          width=20.0,
          tooltip="Reset group",
          testid=testid(panel.id, c.path, suffix=":reset"),
          class="text-xs px-1 \{pal().muted}",
        )
      } else {
        @UiNative.label("", width=20.0, class="w-5 shrink-0")
      },
    ],
  )
  if !open {
    return header
  }
  let rows = controls_view(m, panel, children, depth + 1, forced_open)
  @UiNative.vstack(spacing=6.0, fill_cross=true, class="w-full gap-1.5", [
    header,
    @UiNative.vstack(
      spacing=6.0,
      fill_cross=true,
      padding=@UiHostCore.Insets::make(left=10.0),
      class="w-full gap-1.5 pl-2.5 border-l \{pal().rule}",
      rows[:],
    ),
  ])
}

///|
fn[R] control_row(
  m : DialsModel,
  panel : @dials.DialPanel,
  c : @dials.DialControlMeta,
  depth : Int32,
  forced_open : Bool,
) -> @Ui.ViewNode[DialsMsg, R] {
  match (c.kind, c.widget) {
    (Slider(min~, max~, step~), "angle") =>
      angle_row(m, panel, c, min, max, step)
    (Slider(min~, max~, ..), "seed") => seed_row(m, panel, c, min, max)
    (Slider(..), "progress") => progress_row(m, panel, c)
    (Slider(min~, max~, step~), _) => slider_row(m, panel, c, min, max, step)
    (Toggle, _) => toggle_row(panel, c)
    (Select(options), "anchor" | "origin") =>
      match anchor_row(panel, c, options) {
        Some(v) => v
        None => select_row(panel, c, options)
      }
    (Select(options), "image") => image_row(m, panel, c, options)
    (Select(options), _) => select_row(panel, c, options)
    (Color(..), _) =>
      if c.attr_bool("gradient") ||
        @dials.detect_color_format(str_of(panel, c.path)) != Hex {
        color_row_rich(m, panel, c, depth)
      } else {
        color_row(m, panel, c)
      }
    (Text(..), "path") => path_row(m, panel, c, depth)
    (Text(placeholder~), _) => text_row(m, panel, c, placeholder)
    (Action, _) => action_row(panel, c)
    (Monitor(min~, max~), _) => monitor_row(panel, c, min, max, depth)
    (Folder(children, default_open~), w) => {
      let rich = match w {
        "point2d" => pad_row(m, panel, c, depth)
        "range" => range_row(m, panel, c, depth)
        "vec2" | "vec3" | "vec4" =>
          vector_row(m, panel, c, default_open, forced_open)
        "spring" | "easing" | "transition" =>
          Some(transition_row(m, panel, c, default_open, depth, forced_open))
        _ => None
      }
      match rich {
        Some(v) => v
        None =>
          folder_row(m, panel, c, children, default_open, depth, forced_open)
      }
    }
  }
}

///|
fn[R] controls_view(
  m : DialsModel,
  panel : @dials.DialPanel,
  controls : Array[@dials.DialControlMeta],
  depth : Int32,
  forced_open : Bool,
) -> Array[@Ui.ViewNode[DialsMsg, R]] {
  controls.map(fn(c) { control_row(m, panel, c, depth, forced_open) })
}

///|
fn panel_menu_items(panel : @dials.DialPanel) -> Array[(String, String)] {
  let dis = fn(id : String, enabled : Bool) {
    if enabled {
      id
    } else {
      "__disabled:" + id
    }
  }
  let items : Array[(String, String)] = [
    (dis("undo", panel.can_undo), "Undo"),
    (dis("redo", panel.can_redo), "Redo"),
    (dis("reset", panel.modified_count() > 0), "Reset all"),
    ("---", ""),
    ("copy-mbt", "Copy as MoonBit"),
    ("copy-json", "Copy values as JSON"),
    ("---", ""),
    ("save-preset", "Save preset"),
  ]
  for name in panel.presets {
    items.push(("apply:" + name, "Apply “\{name}”"))
  }
  for name in panel.presets {
    items.push(("delete:" + name, "Delete “\{name}”"))
  }
  items
}

///|
fn[R] panel_block(
  m : DialsModel,
  panel : @dials.DialPanel,
  searching : Bool,
) -> @Ui.ViewNode[DialsMsg, R] {
  let key = fold_key(panel.id, "")
  let open = searching || is_open(m, key, true)
  let changed = panel.modified_count()
  // uppercase here, not via CSS, so native text measuring sees the real width
  let title = panel.name.to_upper()
  let header : @Ui.ViewNode[DialsMsg, R] = @UiNative.hstack(
    spacing=4.0,
    align=Center,
    class="w-full items-center gap-1",
    [
      @UiNative.button(
        if open {
          "▾"
        } else {
          "▸"
        },
        on_press=ToggleFold(key),
        variant="ghost",
        width=18.0,
        testid="dials-panel:" + panel.id + ":fold",
        class="text-xs \{pal().muted} px-0",
      ),
      @UiNative.label(
        title,
        role=SectionHeader,
        weight=Semibold,
        color=Primary,
        grow=true,
        class="text-xs font-semibold uppercase tracking-wide \{pal().text}",
      ),
      if changed > 0 {
        @UiNative.label(
          "\{changed} changed",
          role=Caption,
          color=Accent,
          testid="dials-panel:" + panel.id + ":changed",
          class="text-[10px] \{pal().accent}",
        )
      } else {
        @UiNative.spacer(grow=false, width=1.0)
      },
      if panel_has_progress(panel) {
        @UiNative.button(
          time_scale_label(active_time_scale.val),
          on_press=SetTimeScale(next_time_scale(active_time_scale.val)),
          variant="ghost",
          tooltip="Playback speed",
          testid="dials-panel:" + panel.id + ":speed",
          class="text-[10px] px-1 font-mono \{pal().muted}",
        )
      } else {
        @UiNative.spacer(grow=false, width=1.0)
      },
      @UiNative.menu_button(
        "⋯",
        panel_menu_items(panel)[:],
        on_select=fn(item) { PanelMenu(panel.id, item) },
        variant="ghost",
        testid="dials-panel:" + panel.id + ":menu",
        class="text-xs px-1.5 \{pal().text}",
      ),
    ],
  )
  if !open {
    return header
  }
  let rows = controls_view(m, panel, panel.controls, 0, searching)
  @UiNative.vstack(
    spacing=7.0,
    fill_cross=true,
    testid="dials-panel:" + panel.id,
    class="w-full gap-2",
    [header, ..rows],
  )
}

///|
/// Approximate rendered height of a control list. Native scroll views have no
/// intrinsic height, so the panel sizes its scroll area from this estimate.
fn estimate_rows(
  m : DialsModel,
  panel : @dials.DialPanel,
  controls : Array[@dials.DialControlMeta],
  forced_open : Bool,
) -> Double {
  let mut h = 0.0
  for c in controls {
    h += 7.0 +
      (match (c.kind, c.widget) {
        (Select(options), "anchor" | "origin") if options.length() == 9 => 50.0
        (Select(options), "image") => image_height(panel, c, options)
        (Select(options), _) =>
          if use_segmented(c, options) {
            54.0
          } else {
            26.0
          }
        (Text(..), "path") => 26.0 + path_canvas_size(c, 0).1
        (Text(..), _) => 50.0
        (Action, _) => 28.0
        (Color(..), _) => color_height(panel, c)
        (Folder(children, ..), "point2d") if children.length() == 2 =>
          pad_height(c, 0)
        (Folder(children, ..), "range") if children.length() == 2 => 54.0
        (Folder(_, default_open~), "vec2" | "vec3" | "vec4") =>
          vector_height(m, panel, c, default_open, forced_open)
        (Folder(_, default_open~), "spring" | "easing" | "transition") =>
          transition_height(m, panel, c, default_open, forced_open)
        (Folder(children, default_open~), _) => {
          let open = forced_open ||
            is_open(m, fold_key(panel.id, c.path), default_open)
          24.0 +
          (if open {
            6.0 + estimate_rows(m, panel, children, forced_open)
          } else {
            0.0
          })
        }
        _ => 26.0
      })
  }
  h
}

///|
fn estimate_blocks(
  m : DialsModel,
  panels : Array[@dials.DialPanel],
  searching : Bool,
) -> Double {
  let mut h = 0.0
  for panel in panels {
    h += 12.0 + 26.0
    if searching || is_open(m, fold_key(panel.id, ""), true) {
      h += estimate_rows(m, panel, panel.controls, searching)
    }
  }
  h
}

///|
fn count_controls(panels : Array[@dials.DialPanel]) -> Int32 {
  let mut n = 0
  for p in panels {
    n += @dials.flatten_controls(p.controls).length()
  }
  n
}

///|
/// Stateless render of the panel list (used by the component and by hosts that
/// embed dials inside their own TEA view with `DialsMsg` mapping).
pub fn[R] dials_view(
  p : DialsProps,
  m : DialsModel,
  dispatch? : (DialsMsg) -> Unit,
) -> @Ui.ViewNode[DialsMsg, R] {
  active_palette.val = p.appearance.palette()
  active_dispatch.val = dispatch.unwrap_or(fn(_) { () })
  active_appearance.val = p.appearance
  // card padding (2 × 10) plus the scroll view's inset
  active_width.val = p.width - 24.0
  active_time_scale.val = (p.source.time_scale)()
  let all = visible_panels(p)
  let searching = m.query.trim().to_owned() != ""
  let shown = all.filter_map(fn(panel) { @dials.filter_panel(panel, m.query) })
  let header_items : Array[@Ui.ViewNode[DialsMsg, R]] = [
    @UiNative.label(
      p.title,
      role=SectionHeader,
      weight=Semibold,
      color=Primary,
      grow=true,
      class="text-xs font-semibold \{pal().strong}",
    ),
  ]
  if (p.source.remote_attached)() {
    header_items.push(
      @UiNative.label(
        "● remote",
        role=Caption,
        color=Green,
        tooltip="A devtools console is attached and can edit these values",
        testid="dials-remote",
        class="text-[10px] \{pal().ok}",
      ),
    )
  }
  if p.source.label != "" {
    header_items.push(
      @UiNative.label(
        p.source.label,
        role=Caption,
        color=Secondary,
        class="text-[10px] \{pal().faint}",
      ),
    )
  }
  let body : Array[@Ui.ViewNode[DialsMsg, R]] = []
  if p.subtitle != "" {
    body.push(
      @UiNative.label(
        p.subtitle,
        role=Caption,
        color=Secondary,
        wrap=Wrap,
        testid="dials-subtitle",
        class="text-xs \{pal().muted} leading-snug",
      ),
    )
  }
  if p.searchable && count_controls(all) > 6 {
    body.push(
      @UiNative.text_field(
        value=m.query,
        on_edit=fn(q) { SetQuery(q) },
        placeholder="Filter dials…",
        testid="dials-search",
        class="text-xs px-2 py-1 rounded-md \{pal().field} w-full",
      ),
    )
  }
  if shown.length() == 0 {
    body.push(
      @UiNative.label(
        if all.length() == 0 {
          "No dials registered"
        } else {
          "No matching dials"
        },
        role=Caption,
        color=Secondary,
        testid="dials-empty",
        class="text-xs \{pal().faint}",
      ),
    )
  }
  let blocks = shown.map(fn(panel) { panel_block(m, panel, searching) })
  let chrome = 44.0 +
    (if p.subtitle == "" { 0.0 } else { 22.0 }) +
    (if p.searchable && count_controls(all) > 6 { 34.0 } else { 0.0 })
  let scroll_h = estimate_blocks(m, shown, searching)
    .min((p.max_height - chrome).max(80.0))
    .max(1.0)
  if m.notice != "" {
    body.push(
      @UiNative.label(
        m.notice,
        role=Caption,
        color=Orange,
        wrap=Wrap,
        testid="dials-notice",
        class="text-[11px] \{pal().warn}",
      ),
    )
  }
  @UiNative.vstack(
    spacing=8.0,
    fill_cross=true,
    padding=@UiHostCore.Insets::all(10.0),
    width=p.width,
    max_height=p.max_height,
    surface=Card,
    corner_radius=12.0,
    border=true,
    testid="dials-root",
    class="pointer-events-auto rounded-xl \{pal().surface} p-2.5 gap-2",
    [
      @UiNative.hstack(
        spacing=6.0,
        align=Center,
        class="w-full items-center gap-1.5",
        header_items[:],
      ),
      ..body,
      @UiNative.scroll(
        spacing=12.0,
        grow=true,
        height=scroll_h,
        testid="dials-scroll",
        class="w-full flex-1 gap-3",
        blocks[:],
      ),
    ],
  )
}

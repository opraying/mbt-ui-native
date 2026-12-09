/// - **Overlay**: builder-values — Native gestures (`pan`, `on_hover`), enhanced `pressable`, `drawer`, `refresh_control`, `keyboard_avoiding_view`, and `custom_view` registration builders.

///|
pub using @UiHostCore {
  type PanPhase,
  type PanGesture,
  type PanConfig,
  type PanRecognizer,
}

///|
/// Attach a `Pan` gesture recognizer to `node` (or wrap `children` inside a `vstack` if using `pan_container`).
/// Reconciler coordinates threshold, axis lock, velocity rest reset, and touch takeover against `pressable`/`scroll`.
pub fn[Msg, R] pan(
  node : @Ui.ViewNode[Msg, R],
  threshold~ : Double = 10.0,
  axis~ : PanAxis = Any,
  capture~ : Bool = false,
  cancelable~ : Bool = true,
  on_start? : (PanGesture) -> Msg?,
  on_move? : (PanGesture) -> Msg,
  on_end? : (PanGesture) -> Msg,
  on_end_opt? : (PanGesture) -> Msg?,
  on_cancel? : (PanGesture) -> Msg,
) -> @Ui.ViewNode[Msg, R] {
  let props : Array[(String, @Ui.PropValue)] = [
    ("pan_enabled", Bool(true)),
    ("pan_threshold", Num(threshold)),
    ("pan_axis", Str(axis.to_token())),
    ("pan_capture", Bool(capture)),
    ("pan_cancelable", Bool(cancelable)),
  ]
  let events : Array[(String, (@Ui.DomEventPayload) -> Msg?)] = []
  match on_start {
    Some(f) =>
      events.push(
        (
          "pan_start",
          fn(ev : @Ui.DomEventPayload) {
            match PanGesture::decode(ev.value()) {
              Some(g) => f(g)
              Option::None => Option::None
            }
          },
        ),
      )
    Option::None => ()
  }
  match on_move {
    Some(f) =>
      events.push(
        (
          "pan_move",
          fn(ev : @Ui.DomEventPayload) {
            match PanGesture::decode(ev.value()) {
              Some(g) => Some(f(g))
              Option::None => Option::None
            }
          },
        ),
      )
    Option::None => ()
  }
  match on_end {
    Some(f) =>
      events.push(
        (
          "pan_end",
          fn(ev : @Ui.DomEventPayload) {
            match PanGesture::decode(ev.value()) {
              Some(g) => Some(f(g))
              Option::None => Option::None
            }
          },
        ),
      )
    Option::None => ()
  }
  match on_end_opt {
    Some(f) =>
      events.push(
        (
          "pan_end",
          fn(ev : @Ui.DomEventPayload) {
            match PanGesture::decode(ev.value()) {
              Some(g) => f(g)
              Option::None => Option::None
            }
          },
        ),
      )
    Option::None => ()
  }
  match on_cancel {
    Some(f) =>
      events.push(
        (
          "pan_cancel",
          fn(ev : @Ui.DomEventPayload) {
            match PanGesture::decode(ev.value()) {
              Some(g) => Some(f(g))
              Option::None => Option::None
            }
          },
        ),
      )
    Option::None => ()
  }
  with_props_and_events(node, props, events)
}

///|
/// Attach a pointer hover listener (`on_hover(entered : Bool) -> Msg`) to any native `ViewNode`.
pub fn[Msg, R] on_hover(
  node : @Ui.ViewNode[Msg, R],
  handler : (Bool) -> Msg,
) -> @Ui.ViewNode[Msg, R] {
  with_props_and_events(node, [("hover_enabled", Bool(true))], [
    ("hover", fn(ev : @Ui.DomEventPayload) { Some(handler(ev.checked())) }),
  ])
}

///|
/// Enhanced pressable container (`@effect/ui-native/kit/Pressable`) with pressed/hover visual tokens,
/// `on_press_in`, `on_press_out`, `on_hover`, and full flex/surface layout props.
pub fn[Msg, R] pressable(
  on_press~ : Msg,
  on_press_in? : Msg,
  on_press_out? : Msg,
  on_hover? : (Bool) -> Msg,
  selected~ : Bool = false,
  disabled~ : Bool = false,
  pressed_surface? : SurfaceToken,
  hover_surface? : SurfaceToken,
  pressed_opacity? : Double,
  spacing? : Double,
  padding? : Insets,
  align? : Align,
  justify? : Justify,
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
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  let base = row_button(
    on_press~,
    selected~,
    spacing?,
    padding?,
    align?,
    justify?,
    surface?,
    corner_radius?,
    border?,
    width?,
    height?,
    min_width?,
    max_width?,
    min_height?,
    max_height?,
    grow?,
    disabled~,
    key?,
    testid?,
    ref_?,
    tooltip?,
    children,
  )
  let extra_props : Array[(String, @Ui.PropValue)] = []
  let extra_events : Array[(String, (@Ui.DomEventPayload) -> Msg?)] = []
  match pressed_surface {
    Some(tok) => extra_props.push(("pressed_surface", Str(tok.to_token())))
    Option::None => ()
  }
  match hover_surface {
    Some(tok) => extra_props.push(("hover_surface", Str(tok.to_token())))
    Option::None => ()
  }
  match pressed_opacity {
    Some(op) => extra_props.push(("pressed_opacity", Num(op)))
    Option::None => ()
  }
  match on_press_in {
    Some(m) => extra_events.push(("press_in", fn(_) { Some(m) }))
    Option::None => ()
  }
  match on_press_out {
    Some(m) => extra_events.push(("press_out", fn(_) { Some(m) }))
    Option::None => ()
  }
  match on_hover {
    Some(f) => {
      extra_props.push(("hover_enabled", Bool(true)))
      extra_events.push(
        ("hover", fn(ev : @Ui.DomEventPayload) { Some(f(ev.checked())) }),
      )
    }
    Option::None => ()
  }
  if extra_props.is_empty() && extra_events.is_empty() {
    base
  } else {
    with_props_and_events(base, extra_props, extra_events)
  }
}

///|
/// Edge slide-over drawer container (`@effect/ui-native/kit/Drawer`) with backdrop click dismissal
/// and horizontal swipe dismissal (`Pan` gesture).
pub fn[Msg, R] drawer(
  open~ : Bool,
  on_dismiss~ : Msg,
  drawer_content~ : @Ui.ViewNode[Msg, R],
  edge~ : DrawerEdge = Left,
  drawer_width~ : Double = 280.0,
  swipe_enabled~ : Bool = true,
  backdrop_dismiss~ : Bool = true,
  surface~ : SurfaceToken = Sidebar,
  key? : String,
  testid? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  let main_layer = vstack(grow=true, key="__drawer_main", children)
  if !open {
    return zstack(align=Stretch, grow=true, key?, testid?, [main_layer])
  }
  let backdrop : @Ui.ViewNode[Msg, R] = if backdrop_dismiss {
    with_opacity(
      row_button(
        on_press=on_dismiss,
        grow=true,
        surface=SubtleCard,
        key="__drawer_backdrop",
        testid="drawer-backdrop",
        [],
      ),
      0.35,
    )
  } else {
    with_opacity(
      vstack(grow=true, surface=SubtleCard, key="__drawer_backdrop", []),
      0.35,
    )
  }
  let raw_panel = vstack(
    width=drawer_width,
    grow=false,
    surface~,
    border=true,
    key="__drawer_panel",
    testid="drawer-panel",
    [drawer_content],
  )
  let panel : @Ui.ViewNode[Msg, R] = if swipe_enabled {
    pan(raw_panel, threshold=12.0, axis=Horizontal, on_end_opt=fn(g) {
      let should_close = match edge {
        Left => g.dx <= -(drawer_width * 0.3) || g.vx < -0.35
        Right => g.dx >= drawer_width * 0.3 || g.vx > 0.35
      }
      if should_close {
        Some(on_dismiss)
      } else {
        Option::None
      }
    })
  } else {
    raw_panel
  }
  let overlay_row = match edge {
    Left =>
      hstack(grow=true, align=Stretch, key="__drawer_overlay", [panel, backdrop])
    Right =>
      hstack(grow=true, align=Stretch, key="__drawer_overlay", [backdrop, panel])
  }
  zstack(align=Stretch, grow=true, key?, testid?, [main_layer, overlay_row])
}

///|
/// Pull-to-refresh control (`@effect/ui-native/kit/RefreshControl`) placed as a child of `scroll`.
/// Pulling past the threshold emits `on_refresh`; displays a native refresh indicator while `refreshing == true`.
pub fn[Msg, R] refresh_control(
  refreshing~ : Bool,
  on_refresh~ : Msg,
  title? : String,
  tint? : ColorToken,
  key? : String,
  testid? : String,
) -> @Ui.ViewNode[Msg, R] {
  let mut b : @Ui.ViewBuilder[Msg, R] = @Ui.ViewBuilder::make(
      NativeKind::RefreshControl.tag(),
    )
    .prop_bool("checked", refreshing)
    .on("refresh", on_refresh)
  match title {
    Some(t) => b = b.prop_str("title", t)
    Option::None => ()
  }
  match tint {
    Some(c) => b = b.prop_str("color", c.to_token())
    Option::None => ()
  }
  b = apply_identity(b, key, testid, Option::None, Option::None, Option::None)
  b.children([])
}

///|
/// Container that adjusts its bottom inset / offset from `KeyboardState` metrics
/// (`@effect/ui-native/kit/KeyboardAvoidingView`).
pub fn[Msg, R] keyboard_avoiding_view(
  keyboard~ : KeyboardState,
  behavior~ : KeyboardAvoidingBehavior = Padding,
  enabled~ : Bool = true,
  vertical_offset~ : Double = 0.0,
  spacing? : Double,
  padding? : Insets,
  align? : Align,
  justify? : Justify,
  grow~ : Bool = true,
  surface? : SurfaceToken,
  key? : String,
  testid? : String,
  children : ArrayView[@Ui.ViewNode[Msg, R]],
) -> @Ui.ViewNode[Msg, R] {
  let base_pad = padding.unwrap_or(Insets::zero())
  let extra_h = if enabled && keyboard.visible {
    (keyboard.height - vertical_offset).max(0.0)
  } else {
    0.0
  }
  match behavior {
    Padding =>
      vstack(
        spacing?,
        padding={ ..base_pad, bottom: base_pad.bottom + extra_h, },
        align?,
        justify?,
        grow~,
        surface?,
        key?,
        testid?,
        children,
      )
    Height =>
      vstack(
        spacing?,
        padding=base_pad,
        align?,
        justify?,
        grow~,
        surface?,
        key?,
        testid?,
        if extra_h > 0.0 {
          let out : Array[@Ui.ViewNode[Msg, R]] = Array(
            capacity=children.length() + 1,
          )
          for c in children {
            out.push(c)
          }
          out.push(
            spacer(grow=false, height=extra_h, key="__keyboard_avoiding_spacer"),
          )
          out
        } else {
          let out : Array[@Ui.ViewNode[Msg, R]] = Array(
            capacity=children.length(),
          )
          for c in children {
            out.push(c)
          }
          out
        },
      )
    Position => {
      let inner = vstack(
        spacing?,
        padding=base_pad,
        align?,
        justify?,
        grow~,
        surface?,
        key?,
        testid?,
        children,
      )
      if extra_h > 0.0 {
        with_transform(inner, translate_y=-extra_h)
      } else {
        inner
      }
    }
  }
}

///|
/// Build a custom native widget element (`NativeKind::Custom(name)`) backed by a host registration
/// via `HostOps::define_view` (`@effect/ui-native/Native.defineView`).
pub fn[Msg, R] custom_view(
  name : String,
  props~ : ArrayView[(String, @Ui.PropValue)] = [],
  spacing? : Double,
  padding? : Insets,
  align? : Align,
  justify? : Justify,
  width? : Double,
  height? : Double,
  min_width? : Double,
  max_width? : Double,
  min_height? : Double,
  max_height? : Double,
  grow? : Bool,
  surface? : SurfaceToken,
  corner_radius? : Double,
  border? : Bool,
  key? : String,
  testid? : String,
  ref_? : @Ui.ElemRef[Unit],
  tooltip? : String,
  children~ : ArrayView[@Ui.ViewNode[Msg, R]] = [],
) -> @Ui.ViewNode[Msg, R] {
  let mut b = @Ui.ViewBuilder::make(NativeKind::Custom(name).tag())
  for pair in props {
    match pair.1 {
      Str(s) => b = b.prop_str(pair.0, s)
      Bool(flag) => b = b.prop_bool(pair.0, flag)
      Num(n) => b = b.prop_num(pair.0, n)
    }
  }
  b = apply_identity(
    apply_layout(
      b,
      spacing?,
      padding?,
      align?,
      justify?,
      grow?,
      width?,
      height?,
      min_width?,
      max_width?,
      min_height?,
      max_height?,
      surface?,
      corner_radius?,
      border?,
    ),
    key,
    testid,
    ref_,
    tooltip,
    Option::None,
  )
  b.children(children)
}

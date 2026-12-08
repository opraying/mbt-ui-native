///|
/// UIKit (iOS / iPadOS / visionOS) UI Motion compositor bridge (`UIKitMotion`)
/// implementing `@UiNativeReconciler.MotionOps[Int32]` over `@MotionCa.CABackend`
/// with `centered_anchor = true` matching UIKit's default `anchorPoint = (0.5, 0.5)`.
///
/// Mount via `@UiUIKit.mount_window(window, app, props, setup=fn(s) {
///   ignore(@UiMotionUIKit.UIKitMotion::attach(s))
/// })`. Once attached, `UiNativeReconciler` writes instant final model values
/// and delegates layout FLIP residuals (in centered `position` + `bounds.size`
/// coordinates), visual transitions, `matched_geometry`, and delayed `retire`
/// subtrees directly to Core Animation with 0 main-thread `advance_frame` ticks.

///|
/// Telemetry counters recorded by `UIKitMotion`.
#derive(Eq, Debug)
pub(all) struct UIKitMotionStats {
  frame_anims : Int32
  visual_anims : Int32
  enter_anims : Int32
  retire_anims : Int32
}

///|
pub impl Show for UIKitMotionStats with fn output(self, logger) {
  logger.write_string(
    "UIKitMotionStats(frame=\{self.frame_anims}, visual=\{self.visual_anims}, enter=\{self.enter_anims}, retire=\{self.retire_anims})",
  )
}

///|
/// Live Core Animation `MotionOps[Int32]` bridge for UIKit surfaces.
pub struct UIKitMotion {
  surface : @UiUIKit.UIKitSurface?
  backend : @MotionCa.CABackend
  priv mut frame_anims : Int32
  priv mut visual_anims : Int32
  priv mut enter_anims : Int32
  priv mut retire_anims : Int32
}

///|
fn resolve_surface_layer(
  surface : @UiUIKit.UIKitSurface,
  node_id : Int32,
  channel : @MotionLower.Channel,
) -> @QuartzCore.CALayer? {
  let target_view = match channel {
    BackgroundColor | CornerRadius | BorderWidth | BorderColor =>
      surface.surface_view_of(node_id)
    _ => surface.view_of(node_id)
  }
  match target_view {
    Some(v) => Some(v.layer())
    None => None
  }
}

///|
/// Convert `@UiNative.AnimTransition` into `@MotionCurve.Curve`.
pub fn curve_of_transition(tr : @UiNative.AnimTransition) -> @MotionCurve.Curve {
  match tr {
    Immediate => Instant
    Timing(duration_ms~, easing~, delay_ms~) => {
      let dur = duration_ms / 1000.0
      let delay = (delay_ms / 1000.0).max(0.0)
      if dur <= 0.0 && delay <= 0.0 {
        return Instant
      }
      match easing {
        Linear => @MotionCurve.Curve::timing(dur, ease=Linear, delay~)
        EaseIn => @MotionCurve.Curve::timing(dur, ease=InCubic, delay~)
        EaseOut => @MotionCurve.Curve::timing(dur, ease=OutCubic, delay~)
        EaseInOut => @MotionCurve.Curve::timing(dur, ease=InOutCubic, delay~)
        CubicBezier(x1, y1, x2, y2) =>
          @MotionCurve.Curve::timing(dur, ease=Bezier(x1, y1, x2, y2), delay~)
        Spring(stiffness~, damping~, mass~) =>
          @MotionCurve.Curve::spring(
            @MotionCore.Spring::new(stiffness~, damping~, mass~),
            play_in=dur,
            delay~,
          )
      }
    }
    Spring(stiffness~, damping~, mass~, velocity~) =>
      @MotionCurve.Curve::spring(
        @MotionCore.Spring::new(stiffness~, damping~, mass~, velocity~),
      )
  }
}

///|
fn rgba_sample(c : @TailwindTokens.RgbaColor) -> @MotionLower.Sample {
  Rgba(
    c.r().to_double() / 255.0,
    c.g().to_double() / 255.0,
    c.b().to_double() / 255.0,
    c.a().to_double() / 255.0,
  )
}

///|
fn corner_radius_of(cr : @TailwindTokens.CornerRadiiSpec?) -> Double {
  match cr {
    Some(spec) if spec.curve != Square =>
      spec.tl.max(spec.tr).max(spec.br).max(spec.bl).max(0.0)
    _ => 0.0
  }
}

///|
fn uniform_border_of(
  bs : @TailwindTokens.BorderSides?,
) -> (Double, @MotionLower.Sample)? {
  match bs {
    None => Some((0.0, Rgba(0.0, 0.0, 0.0, 0.0)))
    Some(s) if !s.is_visible() => Some((0.0, Rgba(0.0, 0.0, 0.0, 0.0)))
    Some(s) =>
      if s.top_width == s.right_width &&
        s.top_width == s.bottom_width &&
        s.top_width == s.left_width &&
        s.top_color == s.right_color &&
        s.top_color == s.bottom_color &&
        s.top_color == s.left_color {
        Some(
          (
            s.top_width,
            rgba_sample(@TailwindTokens.RgbaColor::from_u32(s.top_color)),
          ),
        )
      } else {
        None
      }
  }
}

///|
/// UIKit layers already have `anchorPoint = (0.5, 0.5)`, so scale and rotation
/// pivot around the layer center directly without a `(w/2, h/2)` offset.
fn centered_uikit_affine(tr : @FabricStyle.Transform2D) -> @MotionLower.Sample {
  Affine(
    @MotionUi.centered_affine(
      0.0,
      0.0,
      tx=tr.tx,
      ty=tr.ty,
      sx=tr.sx,
      sy=tr.sy,
      rotate_deg=tr.rotate_deg,
    ),
  )
}

///|
fn presence_changes(
  effect : @UiNative.PresenceEffect,
  curve : @MotionCurve.Curve,
  entering : Bool,
) -> Array[@MotionUi.Change] {
  let out : Array[@MotionUi.Change] = []
  let (op_a, op_b) = if entering { (0.0, 1.0) } else { (1.0, 0.0) }
  match effect {
    None => ()
    Fade =>
      out.push(
        @MotionUi.Change::new(
          Opacity,
          from=Scalar(op_a),
          to=Scalar(op_b),
          curve~,
        ),
      )
    Grow(scale~) => {
      out.push(
        @MotionUi.Change::new(
          Opacity,
          from=Scalar(op_a),
          to=Scalar(op_b),
          curve~,
        ),
      )
      let scaled = @MotionLower.Sample::Affine(
        @MotionUi.centered_affine(0.0, 0.0, sx=scale, sy=scale),
      )
      let rest = @MotionLower.Sample::Affine(
        @MotionUi.centered_affine(0.0, 0.0),
      )
      let (from_m, to_m) = if entering {
        (scaled, rest)
      } else {
        (rest, scaled)
      }
      out.push(
        @MotionUi.Change::new(AffineTransform, from=from_m, to=to_m, curve~),
      )
    }
    Pop(scale~) => {
      let pop_curve = if entering && curve is Timing(..) {
        @MotionCurve.Curve::pop(seconds=curve.duration().max(0.22))
      } else {
        curve
      }
      out.push(
        @MotionUi.Change::new(
          Opacity,
          from=Scalar(op_a),
          to=Scalar(op_b),
          curve=pop_curve,
        ),
      )
      let scaled = @MotionLower.Sample::Affine(
        @MotionUi.centered_affine(0.0, 0.0, sx=scale, sy=scale),
      )
      let rest = @MotionLower.Sample::Affine(
        @MotionUi.centered_affine(0.0, 0.0),
      )
      let (from_m, to_m) = if entering {
        (scaled, rest)
      } else {
        (rest, scaled)
      }
      out.push(
        @MotionUi.Change::new(
          AffineTransform,
          from=from_m,
          to=to_m,
          curve=pop_curve,
        ),
      )
    }
    Slide(dx~, dy~) => {
      out.push(
        @MotionUi.Change::new(
          Opacity,
          from=Scalar(op_a),
          to=Scalar(op_b),
          curve~,
        ),
      )
      if entering {
        out.push(
          @MotionUi.Change::new(
            Position,
            from=Point(dx, dy),
            to=Point(0.0, 0.0),
            curve~,
            mode=Residual,
          ),
        )
      } else {
        let shifted = @MotionLower.Sample::Affine(
          @MotionUi.centered_affine(0.0, 0.0, tx=dx, ty=dy),
        )
        let rest = @MotionLower.Sample::Affine(
          @MotionUi.centered_affine(0.0, 0.0),
        )
        out.push(
          @MotionUi.Change::new(AffineTransform, from=rest, to=shifted, curve~),
        )
      }
    }
  }
  out
}

///|
/// Construct a `UIKitMotion` over a custom layer resolver (useful for headless
/// Core Animation tests with centered `anchorPoint = (0.5, 0.5)` layers).
pub fn UIKitMotion::new(
  resolve_layer : (Int32, @MotionLower.Channel) -> @QuartzCore.CALayer?,
  clock_origin? : Double,
) -> UIKitMotion {
  let backend = @MotionCa.CABackend::new(
    resolve_layer,
    clock_origin?,
    centered_anchor=true,
  )
  {
    surface: None,
    backend,
    frame_anims: 0,
    visual_anims: 0,
    enter_anims: 0,
    retire_anims: 0,
  }
}

///|
/// Attach a Core Animation `UIKitMotion` compositor driver to `surface`,
/// registering `MotionOps[Int32]` via `surface.set_motion_ops(...)`.
pub fn UIKitMotion::attach(
  surface : @UiUIKit.UIKitSurface,
  clock_origin? : Double,
) -> UIKitMotion {
  let backend = @MotionCa.CABackend::new(
    fn(id, ch) { resolve_surface_layer(surface, id, ch) },
    clock_origin?,
    centered_anchor=true,
  )
  let host : UIKitMotion = {
    surface: Some(surface),
    backend,
    frame_anims: 0,
    visual_anims: 0,
    enter_anims: 0,
    retire_anims: 0,
  }
  surface.set_motion_ops(Some(host.motion_ops()))
  host
}

///|
/// Set the Core Animation playback speed on the surface's window layer
/// (`1.0` = real time, `0.35` = slow-motion inspection).
pub fn UIKitMotion::set_speed(self : UIKitMotion, speed : Double) -> Unit {
  if self.surface is Some(surface) {
    surface
    .window()
    .as_uiview()
    .layer()
    .as_camediatiming()
    .set_speed(speed.max(0.0))
  }
}

///|
/// Snapshot cumulative compositor delegation counters on `self`.
pub fn UIKitMotion::stats(self : UIKitMotion) -> UIKitMotionStats {
  {
    frame_anims: self.frame_anims,
    visual_anims: self.visual_anims,
    enter_anims: self.enter_anims,
    retire_anims: self.retire_anims,
  }
}

///|
/// Build the `@UiNativeReconciler.MotionOps[Int32]` vtable backed by `self`.
pub fn UIKitMotion::motion_ops(
  self : UIKitMotion,
) -> @UiNativeReconciler.MotionOps[Int32] {
  @UiNativeReconciler.MotionOps::make(
    animate_frame=fn(node_id, from_rect, to_rect, tr) {
      let curve = curve_of_transition(tr)
      if curve.is_instant() {
        return
      }
      let changes : Array[@MotionUi.Change] = []
      let from_cx = from_rect.x + from_rect.w * 0.5
      let from_cy = from_rect.y + from_rect.h * 0.5
      let to_cx = to_rect.x + to_rect.w * 0.5
      let to_cy = to_rect.y + to_rect.h * 0.5
      if from_cx != to_cx || from_cy != to_cy {
        changes.push(
          @MotionUi.Change::new(
            Position,
            from=Point(from_cx, from_cy),
            to=Point(to_cx, to_cy),
            curve~,
            mode=Residual,
          ),
        )
      }
      if from_rect.w != to_rect.w || from_rect.h != to_rect.h {
        changes.push(
          @MotionUi.Change::new(
            Bounds,
            from=Point(from_rect.w, from_rect.h),
            to=Point(to_rect.w, to_rect.h),
            curve~,
            mode=Residual,
          ),
        )
      }
      if !changes.is_empty() {
        self.frame_anims += 1
        self.backend.apply(node_id, changes)
      }
    },
    animate_visuals=fn(node_id, prev_vis, next_vis, patch, tr) {
      let curve = curve_of_transition(tr)
      if curve.is_instant() {
        return
      }
      let changes : Array[@MotionUi.Change] = []
      if !(patch.opacity is Keep) &&
        prev_vis.view.opacity != next_vis.view.opacity {
        changes.push(
          @MotionUi.Change::new(
            Opacity,
            from=Scalar(prev_vis.view.opacity),
            to=Scalar(next_vis.view.opacity),
            curve~,
          ),
        )
      }
      if !(patch.transform is Keep) &&
        prev_vis.view.transform != next_vis.view.transform {
        changes.push(
          @MotionUi.Change::new(
            AffineTransform,
            from=centered_uikit_affine(prev_vis.view.transform),
            to=centered_uikit_affine(next_vis.view.transform),
            curve~,
          ),
        )
      }
      if next_vis.chrome_mode is Styled {
        if !(patch.background is Keep) &&
          prev_vis.view.background != next_vis.view.background {
          changes.push(
            @MotionUi.Change::new(
              BackgroundColor,
              from=rgba_sample(prev_vis.view.background),
              to=rgba_sample(next_vis.view.background),
              curve~,
            ),
          )
        }
        if !(patch.corner_radii is Keep) {
          let r0 = corner_radius_of(prev_vis.view.corner_radii)
          let r1 = corner_radius_of(next_vis.view.corner_radii)
          if r0 != r1 {
            changes.push(
              @MotionUi.Change::new(
                CornerRadius,
                from=Scalar(r0),
                to=Scalar(r1),
                curve~,
              ),
            )
          }
        }
        if !(patch.border_sides is Keep) {
          match
            (
              uniform_border_of(prev_vis.view.border_sides),
              uniform_border_of(next_vis.view.border_sides),
            ) {
            (Some((w0, c0)), Some((w1, c1))) => {
              if w0 != w1 {
                changes.push(
                  @MotionUi.Change::new(
                    BorderWidth,
                    from=Scalar(w0),
                    to=Scalar(w1),
                    curve~,
                  ),
                )
              }
              if c0 != c1 {
                changes.push(
                  @MotionUi.Change::new(BorderColor, from=c0, to=c1, curve~),
                )
              }
            }
            _ => ()
          }
        }
      }
      if !changes.is_empty() {
        self.visual_anims += 1
        self.backend.apply(node_id, changes)
      }
    },
    animate_presence_enter=fn(node_id, effect, tr) {
      let curve = curve_of_transition(tr)
      if curve.is_instant() {
        return
      }
      let changes = presence_changes(effect, curve, true)
      if !changes.is_empty() {
        self.enter_anims += 1
        self.backend.apply(node_id, changes)
      }
    },
    retire_node=fn(node_id, effect, tr, finalize) {
      let curve = curve_of_transition(tr)
      if curve.is_instant() {
        return false
      }
      let changes = presence_changes(effect, curve, false)
      if changes.is_empty() {
        return false
      }
      let accepted = self.backend.retire(node_id, changes, finalize)
      if accepted {
        self.retire_anims += 1
      }
      accepted
    },
    presentation_frame=fn(node_id) {
      match self.backend.presentation_rect(node_id) {
        Some((x, y, w, h)) => Some(@Taffy.Rect::new(x~, y~, w~, h~))
        None => None
      }
    },
    cancel_node=fn(node_id) { self.backend.cancel(node_id) },
  )
}

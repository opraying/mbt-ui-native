/// - **Overlay**: raii-async — Native animation engine (`AnimValue`, `timing`, `spring`, repeated-knot safe `interpolate`, `LayoutAnimation`, and O(1) reactive `opacity`/`transform` bindings).

///|
/// Easing curve for timing animations (`@effect/ui-native/kit/Animation`).
#derive(Eq, Debug)
pub(all) enum Easing {
  Linear
  EaseIn
  EaseOut
  EaseInOut
  CubicBezier(Double, Double, Double, Double)
  /// Damped harmonic spring, normalized over its own settling time: progress
  /// `t` in `[0, 1]` maps to `t * spring_settle_ms`. A timing animation whose
  /// `duration_ms` equals `spring_settle_ms(...)` plays the spring at natural
  /// speed; any other duration plays the same shape time-compressed.
  Spring(stiffness~ : Double, damping~ : Double, mass~ : Double)
}

///|
pub impl Show for Easing with fn output(self, logger) {
  match self {
    Linear => logger.write_string("Linear")
    EaseIn => logger.write_string("EaseIn")
    EaseOut => logger.write_string("EaseOut")
    EaseInOut => logger.write_string("EaseInOut")
    CubicBezier(x1, y1, x2, y2) =>
      logger.write_string("CubicBezier(\{x1}, \{y1}, \{x2}, \{y2})")
    Spring(stiffness~, damping~, mass~) =>
      logger.write_string(
        "Spring(stiffness=\{stiffness}, damping=\{damping}, mass=\{mass})",
      )
  }
}

///|
fn cubic_bezier_sample(p1 : Double, p2 : Double, t : Double) -> Double {
  let inv = 1.0 - t
  3.0 * inv * inv * t * p1 + 3.0 * inv * t * t * p2 + t * t * t
}

///|
fn cubic_bezier_slope(p1 : Double, p2 : Double, t : Double) -> Double {
  let inv = 1.0 - t
  3.0 * inv * inv * p1 + 6.0 * inv * t * (p2 - p1) + 3.0 * t * t * (1.0 - p2)
}

///|
fn solve_cubic_bezier(
  x1 : Double,
  y1 : Double,
  x2 : Double,
  y2 : Double,
  x : Double,
) -> Double {
  if x <= 0.0 {
    return 0.0
  }
  if x >= 1.0 {
    return 1.0
  }
  let mut t = x
  for _i in 0..<8 {
    let err = cubic_bezier_sample(x1, x2, t) - x
    if err.abs() < 1.0e-6 {
      return cubic_bezier_sample(y1, y2, t)
    }
    let slope = cubic_bezier_slope(x1, x2, t)
    if slope.abs() < 1.0e-6 {
      break
    }
    t = t - err / slope
  }
  let mut lo = 0.0
  let mut hi = 1.0
  let mut mid = x
  for _i in 0..<16 {
    mid = (lo + hi) * 0.5
    let v = cubic_bezier_sample(x1, x2, mid)
    if (v - x).abs() < 1.0e-6 {
      break
    }
    if v < x {
      lo = mid
    } else {
      hi = mid
    }
  }
  cubic_bezier_sample(y1, y2, mid)
}

///|
/// Evaluate `self` at normalized progress `t` in `[0.0, 1.0]`.
pub fn Easing::eval(self : Easing, t : Double) -> Double {
  let clamped = if t <= 0.0 { 0.0 } else if t >= 1.0 { 1.0 } else { t }
  match self {
    Linear => clamped
    EaseIn => clamped * clamped * clamped
    EaseOut => {
      let inv = 1.0 - clamped
      1.0 - inv * inv * inv
    }
    EaseInOut =>
      if clamped < 0.5 {
        4.0 * clamped * clamped * clamped
      } else {
        let inv = 2.0 - 2.0 * clamped
        1.0 - inv * inv * inv * 0.5
      }
    CubicBezier(x1, y1, x2, y2) => solve_cubic_bezier(x1, y1, x2, y2, clamped)
    Spring(stiffness~, damping~, mass~) =>
      if clamped >= 1.0 {
        1.0
      } else {
        spring_progress_sec(
          stiffness,
          damping,
          mass,
          clamped * spring_settle_ms(stiffness~, damping~, mass~) / 1000.0,
        )
      }
  }
}

///|
/// Closed-form spring progress (0 at release, settling at 1, may overshoot)
/// `t_sec` seconds after release from rest; exact in all damping regimes.
/// Same math as `@FabricStyle.spring_progress` / `opraying/motion`.
fn spring_progress_sec(
  stiffness : Double,
  damping : Double,
  mass : Double,
  t_sec : Double,
) -> Double {
  if t_sec <= 0.0 {
    return 0.0
  }
  let m = if mass > 0.0 { mass } else { 1.0 }
  let k = if stiffness > 0.0 { stiffness } else { 180.0 }
  let c = if damping > 0.0 { damping } else { 0.0 }
  let w0 = (k / m).sqrt()
  let zeta = c / (2.0 * (k * m).sqrt())
  let y = if zeta < 1.0 - 1.0e-9 {
    let wd = w0 * (1.0 - zeta * zeta).sqrt()
    @math.exp(-zeta * w0 * t_sec) *
    (@math.cos(wd * t_sec) + zeta * w0 / wd * @math.sin(wd * t_sec))
  } else if zeta <= 1.0 + 1.0e-9 {
    @math.exp(-w0 * t_sec) * (1.0 + w0 * t_sec)
  } else {
    let s = (zeta * zeta - 1.0).sqrt()
    let r1 = -w0 * (zeta - s)
    let r2 = -w0 * (zeta + s)
    let a = -r2 / (r1 - r2)
    a * @math.exp(r1 * t_sec) + (1.0 - a) * @math.exp(r2 * t_sec)
  }
  1.0 - y
}

///|
/// Milliseconds until a spring's envelope decays to 1/1000 of its travel
/// (clamped to `[50, 4000]`): the natural duration of `Easing::Spring`.
pub fn spring_settle_ms(
  stiffness~ : Double,
  damping~ : Double,
  mass~ : Double = 1.0,
) -> Double {
  let m = if mass > 0.0 { mass } else { 1.0 }
  let k = if stiffness > 0.0 { stiffness } else { 180.0 }
  let w0 = (k / m).sqrt()
  let zeta = damping / (2.0 * (k * m).sqrt())
  if zeta <= 0.0 {
    return 4000.0
  }
  let (amp, decay) = if zeta < 1.0 {
    let a = 1.0 / (1.0 - zeta * zeta).sqrt()
    (if a > 10.0 { 10.0 } else { a }, zeta * w0)
  } else {
    let s = (zeta * zeta - 1.0).sqrt()
    let a = if s < 0.05 { 10.0 } else { (zeta + s) / (2.0 * s) }
    (if a > 10.0 { 10.0 } else { a }, w0 * (zeta - s))
  }
  let ms = @math.ln(amp * 1000.0) / decay * 1000.0
  if ms > 4000.0 {
    4000.0
  } else if ms < 50.0 {
    50.0
  } else {
    ms
  }
}

///|
/// Out-of-range behavior for `interpolate`.
#derive(Eq, Debug)
pub(all) enum Extrapolate {
  Extend
  Clamp
  Identity
}

///|
pub impl Show for Extrapolate with fn output(self, logger) {
  logger.write_string(
    match self {
      Extend => "Extend"
      Clamp => "Clamp"
      Identity => "Identity"
    },
  )
}

///|
/// Piecewise-linear interpolation mapping `value` across `input_range` -> `output_range`.
/// Safe for repeated input knots (step discontinuities) without dividing by zero or producing `NaN`.
pub fn interpolate(
  value : Double,
  input_range : ArrayView[Double],
  output_range : ArrayView[Double],
  extrapolate~ : Extrapolate = Extend,
) -> Double {
  let n = input_range.length().min(output_range.length())
  if n == 0 {
    return value
  }
  if n == 1 {
    return match extrapolate {
      Identity => value
      Clamp | Extend => output_range[0]
    }
  }
  let first_x = input_range[0]
  let last_x = input_range[n - 1]
  if value < first_x {
    match extrapolate {
      Clamp => return output_range[0]
      Identity => return value
      Extend => {
        for i in 0..<(n - 1) {
          let dx = input_range[i + 1] - input_range[i]
          if dx != 0.0 {
            let slope = (output_range[i + 1] - output_range[i]) / dx
            return output_range[0] + (value - first_x) * slope
          }
        }
        return output_range[0]
      }
    }
  }
  if value > last_x {
    match extrapolate {
      Clamp => return output_range[n - 1]
      Identity => return value
      Extend => {
        let mut i = n - 2
        while i >= 0 {
          let dx = input_range[i + 1] - input_range[i]
          if dx != 0.0 {
            let slope = (output_range[i + 1] - output_range[i]) / dx
            return output_range[n - 1] + (value - last_x) * slope
          }
          i -= 1
        }
        return output_range[n - 1]
      }
    }
  }
  // Inside [first_x, last_x]: handle repeated knots cleanly without division by zero.
  let mut matched_knot : Int32? = Option::None
  for i in 0..<(n - 1) {
    let x0 = input_range[i]
    let x1 = input_range[i + 1]
    if x0 == x1 {
      if value == x0 {
        matched_knot = Some(i + 1)
      }
      continue
    }
    if value >= x0 && value <= x1 {
      if value == x1 {
        let mut k = i + 1
        while k + 1 < n && input_range[k + 1] == x1 {
          k += 1
        }
        return output_range[k]
      }
      match matched_knot {
        Some(idx) if value == x0 => return output_range[idx]
        _ => ()
      }
      let ratio = (value - x0) / (x1 - x0)
      return output_range[i] + ratio * (output_range[i + 1] - output_range[i])
    }
  }
  match matched_knot {
    Some(idx) => output_range[idx]
    Option::None => output_range[n - 1]
  }
}

///|
/// How an `AnimValue` transitions to a new target value.
#derive(Eq, Debug)
pub(all) enum AnimTransition {
  Immediate
  Timing(duration_ms~ : Double, easing~ : Easing, delay_ms~ : Double)
  Spring(
    stiffness~ : Double,
    damping~ : Double,
    mass~ : Double,
    velocity~ : Double,
  )
}

///|
pub impl Show for AnimTransition with fn output(self, logger) {
  match self {
    Immediate => logger.write_string("Immediate")
    Timing(duration_ms~, easing~, delay_ms~) =>
      logger.write_string(
        "Timing(duration_ms=\{duration_ms}, easing=\{easing}, delay_ms=\{delay_ms})",
      )
    Spring(stiffness~, damping~, mass~, velocity~) =>
      logger.write_string(
        "Spring(stiffness=\{stiffness}, damping=\{damping}, mass=\{mass}, velocity=\{velocity})",
      )
  }
}

///|
/// Construct an immediate (zero-duration) animation transition.
pub fn anim_immediate() -> AnimTransition {
  Immediate
}

///|
/// Construct a timing animation transition (`duration_ms=300.0`, `easing=EaseInOut`, `delay_ms=0.0`).
pub fn anim_timing(
  duration_ms~ : Double = 300.0,
  easing~ : Easing = EaseInOut,
  delay_ms~ : Double = 0.0,
) -> AnimTransition {
  Timing(duration_ms~, easing~, delay_ms~)
}

///|
/// Construct a damped harmonic spring transition (`stiffness=180.0`, `damping=22.0`, `mass=1.0`).
pub fn anim_spring(
  stiffness~ : Double = 180.0,
  damping~ : Double = 22.0,
  mass~ : Double = 1.0,
  velocity~ : Double = 0.0,
) -> AnimTransition {
  Spring(stiffness~, damping~, mass~, velocity~)
}

///|
priv enum ActiveAnim {
  Idle
  TimingRun(
    from~ : Double,
    to~ : Double,
    elapsed_ms~ : Double,
    duration_ms~ : Double,
    delay_ms~ : Double,
    easing~ : Easing,
  )
  SpringRun(
    to~ : Double,
    stiffness~ : Double,
    damping~ : Double,
    mass~ : Double,
  )
}

///|
/// Reactive animated scalar value (`@effect/ui-native/kit/Animation`).
/// Reading `get()` inside a reactive prop binding updates native widgets in O(1) without VDOM re-renders.
pub struct AnimValue {
  priv id : Int32
  priv signal : @Reactive.Signal[Double]
  priv mut current : Double
  priv mut target_val : Double
  priv mut vel : Double
  priv mut state : ActiveAnim
  priv mut on_complete : (() -> Unit)?
}

///|
let active_anim_registry : Map[Int32, AnimValue] = Map([])

///|
let anim_wakeup_listeners : Map[Int32, () -> Unit] = Map([])

///|
let next_anim_id_ref : Ref[Int32] = Ref(1)

///|
fn notify_anim_wakeup() -> Unit {
  let snap : Array[() -> Unit] = []
  for _, cb in anim_wakeup_listeners {
    snap.push(cb)
  }
  for cb in snap {
    cb()
  }
}

///|
/// Register a callback invoked whenever an `AnimValue` starts running (used by `UiNativeReconciler` to start native frame timers).
/// Returns an unsubscribe closure.
pub fn on_animation_wakeup(cb : () -> Unit) -> () -> Unit {
  let id = next_anim_id_ref.val
  next_anim_id_ref.val += 1
  anim_wakeup_listeners[id] = cb
  () => anim_wakeup_listeners.remove(id)
}

///|
/// Whether any registered `AnimValue` is currently animating.
pub fn has_active_animations() -> Bool {
  !active_anim_registry.is_empty()
}

///|
/// Advance all active `AnimValue`s by `dt_ms` milliseconds. Returns `true` if any remain running.
pub fn advance_animations_ms(dt_ms : Double) -> Bool {
  if active_anim_registry.is_empty() {
    return false
  }
  let snap : Array[AnimValue] = []
  for _, av in active_anim_registry {
    snap.push(av)
  }
  for av in snap {
    ignore(av.step(dt_ms))
  }
  !active_anim_registry.is_empty()
}

///|
/// Create a new `AnimValue` initialized at `initial`.
pub fn AnimValue::new(initial : Double, graph? : @Reactive.Graph) -> AnimValue {
  let g = graph.unwrap_or(@Reactive.Graph::default_graph())
  let id = next_anim_id_ref.val
  next_anim_id_ref.val += 1
  {
    id,
    signal: g.signal(initial),
    current: initial,
    target_val: initial,
    vel: 0.0,
    state: Idle,
    on_complete: Option::None,
  }
}

///|
/// Read the current value with reactive dependency tracking.
pub fn AnimValue::get(self : AnimValue) -> Double {
  self.signal.get()
}

///|
/// Read the current value without tracking a reactive dependency.
pub fn AnimValue::peek(self : AnimValue) -> Double {
  self.current
}

///|
/// Read the current target value.
pub fn AnimValue::target(self : AnimValue) -> Double {
  self.target_val
}

///|
/// Read the current spring velocity (units per second).
pub fn AnimValue::velocity(self : AnimValue) -> Double {
  self.vel
}

///|
/// Return `true` while an active timing or spring animation is in flight.
pub fn AnimValue::is_running(self : AnimValue) -> Bool {
  match self.state {
    Idle => false
    _ => true
  }
}

///|
fn AnimValue::write_value(self : AnimValue, next : Double) -> Unit {
  self.current = next
  ignore(self.signal.try_set(next))
}

///|
/// Jump immediately to `value`, stopping any running animation.
pub fn AnimValue::set(self : AnimValue, value : Double) -> Unit {
  self.state = Idle
  self.target_val = value
  self.vel = 0.0
  self.on_complete = Option::None
  active_anim_registry.remove(self.id)
  self.write_value(value)
}

///|
/// Stop any active animation at its current value without jumping to target.
pub fn AnimValue::stop(self : AnimValue) -> Unit {
  self.state = Idle
  self.target_val = self.current
  self.vel = 0.0
  self.on_complete = Option::None
  active_anim_registry.remove(self.id)
}

///|
/// Animate this value toward `to` using `transition`.
pub fn AnimValue::animate(
  self : AnimValue,
  to : Double,
  transition : AnimTransition,
  on_complete? : () -> Unit,
) -> Unit {
  self.target_val = to
  match transition {
    Immediate => {
      self.state = Idle
      self.vel = 0.0
      self.on_complete = Option::None
      active_anim_registry.remove(self.id)
      self.write_value(to)
      match on_complete {
        Some(f) => f()
        Option::None => ()
      }
    }
    Timing(duration_ms~, easing~, delay_ms~) =>
      if duration_ms <= 0.0 && delay_ms <= 0.0 {
        self.animate(to, Immediate, on_complete?)
      } else {
        self.vel = 0.0
        self.on_complete = on_complete
        self.state = TimingRun(
          from=self.current,
          to~,
          elapsed_ms=0.0,
          duration_ms=duration_ms.max(0.0),
          delay_ms=delay_ms.max(0.0),
          easing~,
        )
        active_anim_registry[self.id] = self
        notify_anim_wakeup()
      }
    Spring(stiffness~, damping~, mass~, velocity~) => {
      let eff_mass = if mass <= 0.0 { 1.0 } else { mass }
      let eff_stiffness = if stiffness <= 0.0 { 180.0 } else { stiffness }
      let eff_damping = if damping < 0.0 { 0.0 } else { damping }
      if velocity != 0.0 {
        self.vel = velocity
      }
      self.on_complete = on_complete
      self.state = SpringRun(
        to~,
        stiffness=eff_stiffness,
        damping=eff_damping,
        mass=eff_mass,
      )
      active_anim_registry[self.id] = self
      notify_anim_wakeup()
    }
  }
}

///|
/// Convenience method to start a timing animation to `to`.
pub fn AnimValue::timing(
  self : AnimValue,
  to : Double,
  duration_ms~ : Double = 300.0,
  easing~ : Easing = EaseInOut,
  delay_ms~ : Double = 0.0,
  on_complete? : () -> Unit,
) -> Unit {
  self.animate(to, Timing(duration_ms~, easing~, delay_ms~), on_complete?)
}

///|
/// Convenience method to start a spring animation to `to`.
pub fn AnimValue::spring(
  self : AnimValue,
  to : Double,
  stiffness~ : Double = 180.0,
  damping~ : Double = 22.0,
  mass~ : Double = 1.0,
  velocity~ : Double = 0.0,
  on_complete? : () -> Unit,
) -> Unit {
  self.animate(to, Spring(stiffness~, damping~, mass~, velocity~), on_complete?)
}

///|
/// Advance this animation by `dt_ms` milliseconds. Returns `true` while still running.
pub fn AnimValue::step(self : AnimValue, dt_ms : Double) -> Bool {
  if dt_ms <= 0.0 {
    return self.is_running()
  }
  match self.state {
    Idle => false
    TimingRun(from~, to~, elapsed_ms~, duration_ms~, delay_ms~, easing~) => {
      let next_elapsed = elapsed_ms + dt_ms
      if next_elapsed < delay_ms {
        self.state = TimingRun(
          from~,
          to~,
          elapsed_ms=next_elapsed,
          duration_ms~,
          delay_ms~,
          easing~,
        )
        return true
      }
      let active_t = next_elapsed - delay_ms
      if duration_ms <= 0.0 || active_t >= duration_ms {
        self.state = Idle
        self.vel = 0.0
        active_anim_registry.remove(self.id)
        self.write_value(to)
        let cb = self.on_complete
        self.on_complete = Option::None
        match cb {
          Some(f) => f()
          Option::None => ()
        }
        return false
      }
      let eased = easing.eval(active_t / duration_ms)
      let next_val = from + (to - from) * eased
      self.state = TimingRun(
        from~,
        to~,
        elapsed_ms=next_elapsed,
        duration_ms~,
        delay_ms~,
        easing~,
      )
      self.write_value(next_val)
      true
    }
    SpringRun(to~, stiffness~, damping~, mass~) => {
      // Sub-step integration at <= 8ms slices for unconditionally stable high-stiffness springs.
      let mut rem_s = dt_ms / 1000.0
      let mut x = self.current
      let mut v = self.vel
      let max_step_s = 0.008
      while rem_s > 0.0 {
        let h = if rem_s > max_step_s { max_step_s } else { rem_s }
        let force = -stiffness * (x - to) - damping * v
        let acc = force / mass
        v = v + acc * h
        x = x + v * h
        rem_s = rem_s - h
      }
      let disp_err = (x - to).abs()
      let vel_err = v.abs()
      if disp_err < 0.001 && vel_err < 0.001 {
        self.state = Idle
        self.vel = 0.0
        active_anim_registry.remove(self.id)
        self.write_value(to)
        let cb = self.on_complete
        self.on_complete = Option::None
        match cb {
          Some(f) => f()
          Option::None => ()
        }
        return false
      }
      self.vel = v
      self.write_value(x)
      true
    }
  }
}

///|
/// Return a reactive interpolated getter derived from `self`.
pub fn AnimValue::interpolate(
  self : AnimValue,
  input_range : ArrayView[Double],
  output_range : ArrayView[Double],
  extrapolate~ : Extrapolate = Extend,
) -> () -> Double {
  let inputs : Array[Double] = Array(capacity=input_range.length())
  for v in input_range {
    inputs.push(v)
  }
  let outputs : Array[Double] = Array(capacity=output_range.length())
  for v in output_range {
    outputs.push(v)
  }
  fn() { interpolate(self.get(), inputs, outputs, extrapolate~) }
}

///|
/// Set static `opacity` (`0.0` .. `1.0`) on a `ViewNode`.
pub fn[Msg, R] with_opacity(
  node : @Ui.ViewNode[Msg, R],
  opacity : Double,
) -> @Ui.ViewNode[Msg, R] {
  with_props_and_events(node, [("opacity", @Ui.PropValue::Num(opacity))], [])
}

///|
/// Set static 2D transform properties (`translate_x`, `translate_y`, `scale`, `scale_x`, `scale_y`) on a `ViewNode`.
pub fn[Msg, R] with_transform(
  node : @Ui.ViewNode[Msg, R],
  translate_x? : Double,
  translate_y? : Double,
  scale? : Double,
  scale_x? : Double,
  scale_y? : Double,
) -> @Ui.ViewNode[Msg, R] {
  let extra : Array[(String, @Ui.PropValue)] = []
  match translate_x {
    Some(v) => extra.push(("translate_x", @Ui.PropValue::Num(v)))
    Option::None => ()
  }
  match translate_y {
    Some(v) => extra.push(("translate_y", @Ui.PropValue::Num(v)))
    Option::None => ()
  }
  match scale {
    Some(v) => {
      extra.push(("scale_x", @Ui.PropValue::Num(v)))
      extra.push(("scale_y", @Ui.PropValue::Num(v)))
    }
    Option::None => ()
  }
  match scale_x {
    Some(v) => extra.push(("scale_x", @Ui.PropValue::Num(v)))
    Option::None => ()
  }
  match scale_y {
    Some(v) => extra.push(("scale_y", @Ui.PropValue::Num(v)))
    Option::None => ()
  }
  if extra.is_empty() {
    node
  } else {
    with_props_and_events(node, extra, [])
  }
}

///|
/// Bind a reactive `opacity` thunk (`() -> Double`) directly onto `node` for O(1) animated updates.
pub fn[Msg, R] bind_opacity(
  node : @Ui.ViewNode[Msg, R],
  compute : () -> Double,
) -> @Ui.ViewNode[Msg, R] {
  with_dyn_prop(node, "opacity", fn() { compute().to_string() })
}

///|
/// Bind a reactive `translate_x` thunk (`() -> Double`) directly onto `node` for O(1) animated updates.
pub fn[Msg, R] bind_translate_x(
  node : @Ui.ViewNode[Msg, R],
  compute : () -> Double,
) -> @Ui.ViewNode[Msg, R] {
  with_dyn_prop(node, "translate_x", fn() { compute().to_string() })
}

///|
/// Bind a reactive `translate_y` thunk (`() -> Double`) directly onto `node` for O(1) animated updates.
pub fn[Msg, R] bind_translate_y(
  node : @Ui.ViewNode[Msg, R],
  compute : () -> Double,
) -> @Ui.ViewNode[Msg, R] {
  with_dyn_prop(node, "translate_y", fn() { compute().to_string() })
}

///|
/// Bind a reactive `scale_x` thunk (`() -> Double`) directly onto `node`.
pub fn[Msg, R] bind_scale_x(
  node : @Ui.ViewNode[Msg, R],
  compute : () -> Double,
) -> @Ui.ViewNode[Msg, R] {
  with_dyn_prop(node, "scale_x", fn() { compute().to_string() })
}

///|
/// Bind a reactive `scale_y` thunk (`() -> Double`) directly onto `node`.
pub fn[Msg, R] bind_scale_y(
  node : @Ui.ViewNode[Msg, R],
  compute : () -> Double,
) -> @Ui.ViewNode[Msg, R] {
  with_dyn_prop(node, "scale_y", fn() { compute().to_string() })
}

///|
/// Bind a reactive uniform `scale` (`scale_x` and `scale_y`) thunk (`() -> Double`) directly onto `node`.
pub fn[Msg, R] bind_scale(
  node : @Ui.ViewNode[Msg, R],
  compute : () -> Double,
) -> @Ui.ViewNode[Msg, R] {
  let n1 = bind_scale_x(node, compute)
  bind_scale_y(n1, compute)
}

///|
/// Bind reactive `opacity` and/or `transform` getters onto `node` in one call.
pub fn[Msg, R] bind_anim_style(
  node : @Ui.ViewNode[Msg, R],
  opacity? : () -> Double,
  translate_x? : () -> Double,
  translate_y? : () -> Double,
  scale? : () -> Double,
  scale_x? : () -> Double,
  scale_y? : () -> Double,
) -> @Ui.ViewNode[Msg, R] {
  let mut out = node
  match opacity {
    Some(f) => out = bind_opacity(out, f)
    Option::None => ()
  }
  match translate_x {
    Some(f) => out = bind_translate_x(out, f)
    Option::None => ()
  }
  match translate_y {
    Some(f) => out = bind_translate_y(out, f)
    Option::None => ()
  }
  match scale {
    Some(f) => out = bind_scale(out, f)
    Option::None => ()
  }
  match scale_x {
    Some(f) => out = bind_scale_x(out, f)
    Option::None => ()
  }
  match scale_y {
    Some(f) => out = bind_scale_y(out, f)
    Option::None => ()
  }
  out
}

///|
/// Configuration for `LayoutAnimation` (`@effect/ui-native/kit/LayoutAnimation`)
/// smoothly interpolating `@Taffy.LayoutTree` frames on the next layout pass.
#derive(Eq, Debug)
pub(all) struct LayoutAnimationConfig {
  duration_ms : Double
  easing : Easing
  animate_opacity : Bool
}

///|
pub impl Show for LayoutAnimationConfig with fn output(self, logger) {
  logger.write_string(
    "LayoutAnimationConfig(duration_ms=\{self.duration_ms}, easing=\{self.easing}, animate_opacity=\{self.animate_opacity})",
  )
}

///|
/// Preset easing layout animation (`300ms` cubic `EaseInOut`).
pub fn LayoutAnimationConfig::ease_in_ease_out(
  duration_ms~ : Double = 300.0,
) -> LayoutAnimationConfig {
  { duration_ms, easing: EaseInOut, animate_opacity: true, }
}

///|
/// Preset linear layout animation (`500ms` `Linear`).
pub fn LayoutAnimationConfig::linear(
  duration_ms~ : Double = 500.0,
) -> LayoutAnimationConfig {
  { duration_ms, easing: Linear, animate_opacity: true, }
}

///|
/// Preset spring layout animation: a real damped spring (closed form), by
/// default lightly under-damped (damping ratio 0.85, settles in ~425 ms).
/// Without `duration_ms` it plays at natural speed; with it the same spring
/// shape is time-compressed into that duration.
pub fn LayoutAnimationConfig::spring(
  stiffness~ : Double = 438.65,
  damping~ : Double = 35.6,
  mass~ : Double = 1.0,
  duration_ms? : Double,
) -> LayoutAnimationConfig {
  {
    duration_ms: duration_ms.unwrap_or(
      spring_settle_ms(stiffness~, damping~, mass~),
    ),
    easing: Spring(stiffness~, damping~, mass~),
    animate_opacity: true,
  }
}

///|
/// Encode `LayoutAnimationConfig` into a wire string for host effects.
pub fn LayoutAnimationConfig::encode(self : LayoutAnimationConfig) -> String {
  let curve = match self.easing {
    Linear => "linear"
    EaseIn => "ease_in"
    EaseOut => "ease_out"
    EaseInOut => "ease_in_out"
    CubicBezier(x1, y1, x2, y2) => "bezier:\{x1}:\{y1}:\{x2}:\{y2}"
    Spring(stiffness~, damping~, mass~) =>
      "spring:\{stiffness}:\{damping}:\{mass}"
  }
  let op = if self.animate_opacity { "1" } else { "0" }
  "\{self.duration_ms};\{curve};\{op}"
}

///|
/// Decode `LayoutAnimationConfig` from its wire string representation.
pub fn LayoutAnimationConfig::decode(raw : String) -> LayoutAnimationConfig? {
  let parts : Array[StringView] = []
  for part in raw.split(";") {
    parts.push(part)
  }
  if parts.length() != 3 {
    return Option::None
  }
  let duration_ms = match parse_double_wire(parts[0]) {
    Some(v) if v >= 0.0 => v
    _ => return Option::None
  }
  let curve_raw = parts[1].to_owned()
  let easing : Easing = if curve_raw == "linear" {
    Linear
  } else if curve_raw == "ease_in" {
    EaseIn
  } else if curve_raw == "ease_out" {
    EaseOut
  } else if curve_raw == "ease_in_out" {
    EaseInOut
  } else if curve_raw.has_prefix("bezier:") {
    let bparts : Array[StringView] = []
    for bp in curve_raw.split(":") {
      bparts.push(bp)
    }
    match bparts {
      [_, sx1, sy1, sx2, sy2] =>
        match
          (
            parse_double_wire(sx1),
            parse_double_wire(sy1),
            parse_double_wire(sx2),
            parse_double_wire(sy2),
          ) {
          (Some(x1), Some(y1), Some(x2), Some(y2)) =>
            CubicBezier(x1, y1, x2, y2)
          _ => EaseInOut
        }
      _ => EaseInOut
    }
  } else if curve_raw.has_prefix("spring:") {
    let sparts : Array[StringView] = []
    for sp in curve_raw.split(":") {
      sparts.push(sp)
    }
    match sparts {
      [_, sk, sc, sm] =>
        match
          (parse_double_wire(sk), parse_double_wire(sc), parse_double_wire(sm)) {
          (Some(stiffness), Some(damping), Some(mass)) =>
            Spring(stiffness~, damping~, mass~)
          _ => EaseInOut
        }
      _ => EaseInOut
    }
  } else {
    EaseInOut
  }
  let animate_opacity = parts[2] == "1"
  Some({ duration_ms, easing, animate_opacity, })
}

///|
/// Issue a pure TEA command arming `LayoutAnimation` for the next layout pass.
pub fn[Msg, R] configure_next_layout_animation(
  config : LayoutAnimationConfig,
) -> @Ui.IssuedCmd[Msg, R] {
  @Ui.IssuedCmd::host_effect(kind="layout_animation", arg=config.encode())
}

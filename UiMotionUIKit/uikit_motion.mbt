/// - **Overlay**: host-facade — Thin Effect UI facade over `@HostMotionUIKit`.

///|
pub using @HostMotionUIKit {type UIKitMotionStats, curve_of_transition}

///|
pub struct UIKitMotion {
  surface : @UiUIKit.UIKitSurface?
  backend : @MotionCa.CABackend
  priv raw : @HostMotionUIKit.UIKitMotion
}

///|
pub fn UIKitMotion::new(
  resolve_layer : (Int32, @MotionLower.Channel) -> @QuartzCore.CALayer?,
  clock_origin? : Double,
) -> UIKitMotion {
  let raw = @HostMotionUIKit.UIKitMotion::new(resolve_layer, clock_origin?)
  { surface: None, backend: raw.backend, raw, }
}

///|
pub fn UIKitMotion::attach(
  surface : @UiUIKit.UIKitSurface,
  clock_origin? : Double,
) -> UIKitMotion {
  let raw = @HostMotionUIKit.UIKitMotion::attach(surface.raw(), clock_origin?)
  { surface: Some(surface), backend: raw.backend, raw, }
}

///|
pub fn UIKitMotion::set_speed(self : UIKitMotion, speed : Double) -> Unit {
  self.raw.set_speed(speed)
}

///|
pub fn UIKitMotion::stats(self : UIKitMotion) -> UIKitMotionStats {
  self.raw.stats()
}

///|
pub fn UIKitMotion::motion_ops(
  self : UIKitMotion,
) -> @UiNativeReconciler.MotionOps[Int32] {
  self.raw.motion_ops()
}

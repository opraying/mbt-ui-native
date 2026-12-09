/// - **Overlay**: host-facade — Thin Effect UI facade over `@HostMotionAppKit`.

///|
pub using @HostMotionAppKit {type MotionStats, curve_of_transition}

///|
pub struct AppKitMotion {
  surface : @UiAppKit.AppKitSurface
  backend : @MotionCa.CABackend
  priv raw : @HostMotionAppKit.AppKitMotion
}

///|
pub fn AppKitMotion::attach(
  surface : @UiAppKit.AppKitSurface,
  clock_origin? : Double,
) -> AppKitMotion {
  let raw = @HostMotionAppKit.AppKitMotion::attach(surface.raw(), clock_origin?)
  { surface, backend: raw.backend, raw, }
}

///|
pub fn AppKitMotion::set_speed(self : AppKitMotion, speed : Double) -> Unit {
  self.raw.set_speed(speed)
}

///|
pub fn AppKitMotion::stats(self : AppKitMotion) -> MotionStats {
  self.raw.stats()
}

///|
pub fn AppKitMotion::motion_ops(
  self : AppKitMotion,
) -> @UiNativeReconciler.MotionOps[Int32] {
  self.raw.motion_ops()
}

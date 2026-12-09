/// - **Overlay**: host-facade — Thin Effect UI facade over `@HostMotionDom`.

///|
pub using @HostMotionDom {type DomMotionStats, curve_of_transition}

///|
pub struct DomMotion {
  backend : @MotionWaapi.WaapiBackend
  priv raw : @HostMotionDom.DomMotion
}

///|
pub fn DomMotion::new(
  resolve_element : (Int32, @MotionLower.Channel) -> @Dom.Element?,
  resolve_frame? : (Int32) -> @Taffy.Rect?,
) -> DomMotion {
  let raw = @HostMotionDom.DomMotion::new(resolve_element, resolve_frame?)
  { backend: raw.backend, raw, }
}

///|
pub fn DomMotion::set_playback_rate(self : DomMotion, rate : Double) -> Unit {
  self.raw.set_playback_rate(rate)
}

///|
pub fn DomMotion::playback_rate(self : DomMotion) -> Double {
  self.raw.playback_rate()
}

///|
pub fn DomMotion::attach(surface : @UiNativeDom.DomNativeSurface) -> DomMotion {
  let raw = @HostMotionDom.DomMotion::attach(surface.raw())
  { backend: raw.backend, raw, }
}

///|
pub fn DomMotion::stats(self : DomMotion) -> DomMotionStats {
  self.raw.stats()
}

///|
pub fn DomMotion::motion_ops(
  self : DomMotion,
) -> @UiNativeReconciler.MotionOps[Int32] {
  self.raw.motion_ops()
}

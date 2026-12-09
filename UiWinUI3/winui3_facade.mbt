/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostWinUI3`.

///|
pub struct WinUI3Surface {
  priv raw : @HostWinUI3.WinUI3Surface
}

///|
pub fn WinUI3Surface::new(
  window : @Microsoft_UI_Xaml.IWindow,
  width~ : Double = 1180.0,
  height~ : Double = 780.0,
  dark~ : Bool = false,
) -> WinUI3Surface raise @Win32Runtime.Win32Failure {
  { raw: @HostWinUI3.WinUI3Surface::new(window, width~, height~, dark~), }
}

///|
pub fn WinUI3Surface::raw(self : WinUI3Surface) -> @HostWinUI3.WinUI3Surface {
  self.raw
}

///|
pub fn WinUI3Surface::set_motion_ops(
  self : WinUI3Surface,
  motion : @UiNativeReconciler.MotionOps[Int32]?,
) -> Unit {
  self.raw.set_motion_ops(motion)
}

///|
pub fn WinUI3Surface::set_viewport_size(
  self : WinUI3Surface,
  width : Double,
  height : Double,
) -> Unit {
  self.raw.set_viewport_size(width, height)
}

///|
pub fn WinUI3Surface::set_dark_theme(self : WinUI3Surface, dark : Bool) -> Unit {
  self.raw.set_dark_theme(dark)
}

///|
pub fn WinUI3Surface::host_ops(
  self : WinUI3Surface,
) -> @UiNativeReconciler.HostOps[Int32] {
  @UiNativeReconciler.from_host_ops(self.raw.host_ops())
}

///|
pub fn WinUI3Surface::close(self : WinUI3Surface) -> Unit {
  self.raw.close()
}

///|
pub fn[Props, Model, Msg] mount_window(
  window : @Microsoft_UI_Xaml.IWindow,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  width~ : Double = 1180.0,
  height~ : Double = 780.0,
  dark~ : Bool = false,
  initial_url~ : String = "/",
  hydrated_state? : @json.Json,
  device_hub? : @UiNative.DeviceHub,
  setup? : (WinUI3Surface) -> Unit,
) -> (WinUI3Surface, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) raise @Win32Runtime.Win32Failure {
  let surface = WinUI3Surface::new(window, width~, height~, dark~)
  match setup {
    Some(f) => f(surface)
    None => ()
  }
  let mounted = @UiNativeReconciler.mount_root_host(
    surface.raw.host_ops(),
    comp,
    props,
    initial_url~,
    hydrated_state?,
    device?=device_hub,
  )
  mounted.set_safe_area(@UiNative.Insets::zero())
  mounted.relayout()
  (surface, mounted)
}

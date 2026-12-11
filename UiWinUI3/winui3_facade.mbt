/// - **Overlay**: host-facade — Thin Effect UI / `@Ui.UiComp` facade over `@HostWinUI3`.

///|
pub using @HostWinUI3 {type WinUI3Surface}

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
  setup? : (@HostWinUI3.WinUI3Surface) -> Unit,
  setup_session? : (@HostWinUI3.WinUI3Surface, @UiHost.UiHostSession[Int32]) -> Unit,
) -> (
  @HostWinUI3.WinUI3Surface,
  @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg],
) raise @Win32Runtime.Win32Failure {
  let surface = @HostWinUI3.WinUI3Surface::new(window, width~, height~, dark~)
  match setup {
    Some(f) => f(surface)
    None => ()
  }
  let mounted = @UiNativeReconciler.mount_root_host(
    surface.host_ops(),
    comp,
    props,
    initial_url~,
    hydrated_state?,
    device?=device_hub,
    setup_session?=setup_session.map(fn(cb) { fn(sess) { cb(surface, sess) } }),
  )
  mounted.set_safe_area(@UiNative.Insets::zero())
  mounted.relayout()
  (surface, mounted)
}

/// - **Overlay**: host-facade — Headless test host wrapping `@HostTesting.MockNativeHost`.

///|
pub using @HostTesting {type MockGpuSurfaceEvent}

///|
pub struct MockNativeHost {
  priv inner : @HostTesting.MockNativeHost
}

///|
pub fn MockNativeHost::new(
  echo_controlled~ : Bool = false,
  viewport_w~ : Double = 1280.0,
  viewport_h~ : Double = 820.0,
  scale~ : Double = 1.0,
  titlebar_safe_left~ : Double = 0.0,
) -> MockNativeHost {
  {
    inner: @HostTesting.MockNativeHost::new(
      echo_controlled~,
      viewport_w~,
      viewport_h~,
      scale~,
      titlebar_safe_left~,
    ),
  }
}

///|
pub fn MockNativeHost::root_id(self : MockNativeHost) -> Int32 {
  self.inner.root_id()
}

///|
pub fn MockNativeHost::set_motion_ops(
  self : MockNativeHost,
  motion : @UiNativeReconciler.MotionOps[Int32]?,
) -> Unit {
  self.inner.set_motion_ops(motion)
}

///|
pub fn MockNativeHost::host_ops(
  self : MockNativeHost,
) -> @UiNativeReconciler.HostOps[Int32] {
  @UiNativeReconciler.from_host_ops(self.inner.host_ops())
}

///|
pub fn MockNativeHost::host_ops_with(
  self : MockNativeHost,
  schedule_flush? : (() -> Unit) -> Unit,
  schedule_frame? : ((Double) -> Unit) -> Unit,
) -> @UiNativeReconciler.HostOps[Int32] {
  @UiNativeReconciler.from_host_ops(
    self.inner.host_ops_with(schedule_flush?, schedule_frame?),
  )
}

///|
pub fn MockNativeHost::visuals_of(
  self : MockNativeHost,
  id : Int32,
) -> @FabricStyle.NodeVisuals? {
  self.inner.visuals_of(id)
}

///|
pub fn MockNativeHost::tracked_states_of(
  self : MockNativeHost,
  id : Int32,
) -> UInt32 {
  self.inner.tracked_states_of(id)
}

///|
pub fn MockNativeHost::visual_patch_count(self : MockNativeHost) -> Int32 {
  self.inner.visual_patch_count()
}

///|
pub fn MockNativeHost::define_view(
  self : MockNativeHost,
  name : String,
  spec : @UiNativeReconciler.CustomViewSpec[Int32],
) -> Unit {
  self.inner.define_view(name, @UiNativeReconciler.to_host_custom_view(spec))
}

///|
pub fn MockNativeHost::alloc_custom_node(
  self : MockNativeHost,
  name : String,
) -> Int32 {
  self.inner.alloc_custom_node(name)
}

///|
pub fn MockNativeHost::register_canvas_view(
  self : MockNativeHost,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  @HostTesting.register_canvas_view(self.inner, session)
}

///|
pub fn MockNativeHost::register_gpu_view(
  self : MockNativeHost,
  session : @UiHost.UiHostSession[Int32],
  on_surface_ready? : (@HostTesting.MockGpuSurfaceEvent) -> Unit,
  on_surface_resize? : (@HostTesting.MockGpuSurfaceEvent) -> Unit,
  on_surface_destroy? : (Int32, Int32) -> Unit,
) -> Unit {
  @HostTesting.register_gpu_view(
    self.inner,
    session,
    on_surface_ready?=on_surface_ready,
    on_surface_resize?=on_surface_resize,
    on_surface_destroy?=on_surface_destroy,
  )
}

///|
pub fn MockNativeHost::register_webview_view(
  self : MockNativeHost,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  @HostTesting.register_webview_view(self.inner, session)
}

///|
pub fn MockNativeHost::register_video_view(
  self : MockNativeHost,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  @HostTesting.register_video_view(self.inner, session)
}

///|
pub fn MockNativeHost::register_default_plugins(
  self : MockNativeHost,
  session : @UiHost.UiHostSession[Int32],
) -> Unit {
  @HostTesting.register_default_plugins(self.inner, session)
}

///|
/// Mount `comp` onto a fresh `MockNativeHost` and return `(host, root)`.
pub fn[Props, Model, Msg] mount_root(
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  initial_url~ : String = "/",
  hydrated_state? : @json.Json,
  echo_controlled~ : Bool = false,
  viewport_w~ : Double = 1280.0,
  viewport_h~ : Double = 820.0,
  scale~ : Double = 1.0,
  titlebar_safe_left~ : Double = 0.0,
  setup_session? : (MockNativeHost, @UiHost.UiHostSession[Int32]) -> Unit,
) -> (MockNativeHost, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  let host = MockNativeHost::new(
    echo_controlled~,
    viewport_w~,
    viewport_h~,
    scale~,
    titlebar_safe_left~,
  )
  let root = @UiNativeReconciler.mount_root_host(
    host.inner.host_ops(),
    comp,
    props,
    initial_url~,
    hydrated_state?,
    setup_session?=setup_session.map(fn(cb) { fn(sess) { cb(host, sess) } }),
  )
  (host, root)
}

///|
pub fn MockNativeHost::frame_of(
  self : MockNativeHost,
  node_id : Int32,
) -> @Taffy.Rect? {
  self.inner.frame_of(node_id)
}

///|
pub fn MockNativeHost::scroll_content_size_of(
  self : MockNativeHost,
  node_id : Int32,
) -> (Double, Double)? {
  self.inner.scroll_content_size_of(node_id)
}

///|
pub fn MockNativeHost::scroll_offset_of(
  self : MockNativeHost,
  node_id : Int32,
) -> (Double, Double) {
  self.inner.scroll_offset_of(node_id)
}

///|
pub fn MockNativeHost::front_child_of(
  self : MockNativeHost,
  node_id : Int32,
) -> Int32? {
  self.inner.front_child_of(node_id)
}

///|
pub fn MockNativeHost::popover_size_of(
  self : MockNativeHost,
  node_id : Int32,
) -> (Double, Double)? {
  self.inner.popover_size_of(node_id)
}

///|
pub fn MockNativeHost::set_viewport(
  self : MockNativeHost,
  width : Double,
  height : Double,
  scale? : Double,
) -> Unit {
  self.inner.set_viewport(width, height, scale?)
}

///|
pub fn MockNativeHost::live_node_count(self : MockNativeHost) -> Int32 {
  self.inner.live_node_count()
}

///|
pub fn MockNativeHost::node_by_testid(
  self : MockNativeHost,
  testid : String,
) -> Int32? {
  self.inner.node_by_testid(testid)
}

///|
pub fn MockNativeHost::kind_of(
  self : MockNativeHost,
  node_id : Int32,
) -> @UiNative.NativeKind? {
  self.inner.kind_of(node_id)
}

///|
pub fn MockNativeHost::text_of(
  self : MockNativeHost,
  node_id : Int32,
) -> String {
  self.inner.text_of(node_id)
}

///|
pub fn MockNativeHost::prop_of(
  self : MockNativeHost,
  node_id : Int32,
  key : String,
) -> @UiNativeReconciler.NativeProp? {
  self.inner.prop_of(node_id, key).map(@UiNativeReconciler.from_host_prop)
}

///|
pub fn MockNativeHost::children_of(
  self : MockNativeHost,
  node_id : Int32,
) -> Array[Int32] {
  self.inner.children_of(node_id)
}

///|
pub fn MockNativeHost::window_title(self : MockNativeHost) -> String {
  self.inner.window_title()
}

///|
pub fn MockNativeHost::clipboard_text(self : MockNativeHost) -> String {
  self.inner.clipboard_text()
}

///|
pub fn MockNativeHost::selection_of(
  self : MockNativeHost,
  node_id : Int32,
) -> (Int32, Int32)? {
  self.inner.selection_of(node_id)
}

///|
pub fn MockNativeHost::focused_node(self : MockNativeHost) -> Int32? {
  self.inner.focused_node()
}

///|
pub fn MockNativeHost::created_count(self : MockNativeHost) -> Int32 {
  self.inner.created_count()
}

///|
pub fn MockNativeHost::destroyed_count(self : MockNativeHost) -> Int32 {
  self.inner.destroyed_count()
}

///|
pub fn MockNativeHost::insert_count(self : MockNativeHost) -> Int32 {
  self.inner.insert_count()
}

///|
pub fn MockNativeHost::set_prop_count(self : MockNativeHost) -> Int32 {
  self.inner.set_prop_count()
}

///|
pub fn MockNativeHost::commit_count(self : MockNativeHost) -> Int32 {
  self.inner.commit_count()
}

///|
pub fn MockNativeHost::measure_count(self : MockNativeHost) -> Int32 {
  self.inner.measure_count()
}

///|
pub fn MockNativeHost::set_frame_count(self : MockNativeHost) -> Int32 {
  self.inner.set_frame_count()
}

///|
pub fn MockNativeHost::frame_updates_of(
  self : MockNativeHost,
  node_id : Int32,
) -> Int32 {
  self.inner.frame_updates_of(node_id)
}

///|
pub fn MockNativeHost::reset_counters(self : MockNativeHost) -> Unit {
  self.inner.reset_counters()
}

///|
pub fn MockNativeHost::snapshot_json(self : MockNativeHost) -> @json.Json {
  self.inner.snapshot_json()
}

///|
pub fn MockNativeHost::click(self : MockNativeHost, node_id : Int32) -> Unit {
  self.inner.click(node_id)
}

///|
pub fn MockNativeHost::edit_text(
  self : MockNativeHost,
  node_id : Int32,
  value : String,
) -> Unit {
  self.inner.edit_text(node_id, value)
}

///|
pub fn MockNativeHost::toggle_bool(
  self : MockNativeHost,
  node_id : Int32,
  checked : Bool,
) -> Unit {
  self.inner.toggle_bool(node_id, checked)
}

///|
pub fn MockNativeHost::select_item(
  self : MockNativeHost,
  node_id : Int32,
  item_id : String,
) -> Unit {
  self.inner.select_item(node_id, item_id)
}

///|
pub fn MockNativeHost::change_num(
  self : MockNativeHost,
  node_id : Int32,
  value : Double,
) -> Unit {
  self.inner.change_num(node_id, value)
}

///|
pub fn MockNativeHost::dismiss_popover(
  self : MockNativeHost,
  node_id : Int32,
) -> Unit {
  self.inner.dismiss_popover(node_id)
}

///|
pub fn MockNativeHost::press_key(
  self : MockNativeHost,
  node_id : Int32,
  key : String,
) -> Unit {
  self.inner.press_key(node_id, key)
}

///|
pub fn MockNativeHost::scroll_to(
  self : MockNativeHost,
  node_id : Int32,
  x : Double,
  y : Double,
) -> Unit {
  self.inner.scroll_to(node_id, x, y)
}

///|
pub fn MockNativeHost::hover(
  self : MockNativeHost,
  node_id : Int32,
  entered : Bool,
) -> Unit {
  self.inner.hover(node_id, entered)
}

///|
pub fn MockNativeHost::focus(
  self : MockNativeHost,
  node_id : Int32,
  focused : Bool,
) -> Unit {
  self.inner.focus(node_id, focused)
}

///|
pub fn MockNativeHost::press_in(self : MockNativeHost, node_id : Int32) -> Unit {
  self.inner.press_in(node_id)
}

///|
pub fn MockNativeHost::press_out(
  self : MockNativeHost,
  node_id : Int32,
) -> Unit {
  self.inner.press_out(node_id)
}

///|
pub fn MockNativeHost::pointer_down(
  self : MockNativeHost,
  node_id : Int32,
  x : Double,
  y : Double,
  time_ms~ : Double = 0.0,
) -> Unit {
  self.inner.pointer_down(node_id, x, y, time_ms~)
}

///|
pub fn MockNativeHost::pointer_move(
  self : MockNativeHost,
  node_id : Int32,
  x : Double,
  y : Double,
  time_ms~ : Double = 16.0,
) -> Unit {
  self.inner.pointer_move(node_id, x, y, time_ms~)
}

///|
pub fn MockNativeHost::pointer_up(
  self : MockNativeHost,
  node_id : Int32,
  x : Double,
  y : Double,
  time_ms~ : Double = 32.0,
) -> Unit {
  self.inner.pointer_up(node_id, x, y, time_ms~)
}

///|
pub fn MockNativeHost::pointer_cancel(
  self : MockNativeHost,
  node_id : Int32,
) -> Unit {
  self.inner.pointer_cancel(node_id)
}

///|
pub fn MockNativeHost::trigger_refresh(
  self : MockNativeHost,
  node_id : Int32,
) -> Unit {
  self.inner.trigger_refresh(node_id)
}

///|
pub fn MockNativeHost::opacity_of(
  self : MockNativeHost,
  node_id : Int32,
) -> Double {
  self.inner.opacity_of(node_id)
}

///|
pub fn MockNativeHost::transform_of(
  self : MockNativeHost,
  node_id : Int32,
) -> (Double, Double, Double, Double) {
  self.inner.transform_of(node_id)
}

///|
pub fn MockNativeHost::vibrate_count(self : MockNativeHost) -> Int32 {
  self.inner.vibrate_count()
}

///|
pub fn MockNativeHost::last_opened_url(self : MockNativeHost) -> String {
  self.inner.last_opened_url()
}

///|
pub fn MockNativeHost::last_shared(self : MockNativeHost) -> String {
  self.inner.last_shared()
}

///|
pub fn MockNativeHost::last_status_bar(self : MockNativeHost) -> String {
  self.inner.last_status_bar()
}

///|
pub fn MockNativeHost::last_announcement(self : MockNativeHost) -> String {
  self.inner.last_announcement()
}

///|
pub fn MockNativeHost::back_exit_count(self : MockNativeHost) -> Int32 {
  self.inner.back_exit_count()
}

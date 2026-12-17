///|
/// Remote Dials for UiNative consoles: wraps a `DevtoolsDialsClient` as a
/// `DialsSource`, so `@UiNativeDials.dials_panel()` renders and edits a
/// running app's dials exactly like a local store.

///|
pub fn remote_dials_source(
  client : @devtools.DevtoolsDialsClient,
  id~ : String = "remote",
  label~ : String = "",
) -> @UiNativeDials.DialsSource {
  @UiNativeDials.DialsSource::new(
    id~,
    label~,
    panels=fn() { client.panels() },
    send=fn(cmd) { client.send(cmd) },
    watch=fn(f) { client.on_change(f) },
    remote_attached=fn() { client.is_connected() },
    time_scale=fn() {
      match client.snapshot() {
        Some(s) => s.time_scale
        None => 1.0
      }
    },
  )
}

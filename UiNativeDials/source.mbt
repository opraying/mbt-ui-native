///|
/// Where a dials view reads panels and sends commands. `DialsSource::from_store`
/// wraps an in-process store; remote consoles build one over their transport
/// with `DialsSource::new` so the same view renders both.
pub struct DialsSource {
  id : String
  label : String
  panels : () -> Array[@dials.DialPanel]
  send : (@dials.DialCommand) -> Result[Bool, String]
  watch : (() -> Unit) -> () -> Unit
  remote_attached : () -> Bool
  /// Store-wide playback speed for progress dials (1 when unknown).
  time_scale : () -> Double
}

///|
pub fn DialsSource::new(
  id~ : String,
  label~ : String = "",
  panels~ : () -> Array[@dials.DialPanel],
  send~ : (@dials.DialCommand) -> Result[Bool, String],
  watch~ : (() -> Unit) -> () -> Unit,
  remote_attached~ : () -> Bool = fn() { false },
  time_scale~ : () -> Double = fn() { 1.0 },
) -> DialsSource {
  { id, label, panels, send, watch, remote_attached, time_scale, }
}

///|
/// Source backed by an in-process `DialStore`.
pub fn DialsSource::from_store(
  store : @dials.DialStore,
  id~ : String = "local",
  label~ : String = "",
) -> DialsSource {
  {
    id,
    label,
    panels: fn() { store.panels() },
    send: fn(cmd) { store.apply_command(cmd) },
    watch: fn(f) { store.subscribe(fn(_) { f() }) },
    remote_attached: fn() { store.remote_attached() },
    time_scale: fn() { store.time_scale() },
  }
}

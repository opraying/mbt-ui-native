///|
/// Portable `opraying/ui-native` DevTools WebSocket host integrating
/// `DevtoolsWsHost`, `WorkMeter`, Effect UI timeline & time-travel, and
/// optional after-flush auto-notification.

///|
pub let default_port : Int32 = @devtools.default_devtools_port

///|
pub fn requested_port(
  args : ArrayView[String],
  get_env : (String) -> String?,
) -> Int32? {
  @devtools.requested_devtools_port(args, get_env)
}

///|
fn[Node] notify_host_flush(
  ws_host : @devtools.DevtoolsWsHost[Node],
  work_meter : @Fabric.WorkMeter,
  now_ms : Double,
) -> Unit {
  work_meter.begin_seg()
  work_meter.record_layout_frame(rebuilt=false, repainted=true)
  ignore(work_meter.end_seg())
  ignore(ws_host.agent().step_frame(dt_ms=16.0))
  ws_host.notify_frame(now_ms~)
}

///|
pub struct UiNativeDevtools[Node] {
  host : @devtools.DevtoolsWsHost[Node]
  recorder : EffectUiRecorder
  work_meter : @Fabric.WorkMeter
  priv flush_unsub : (() -> Unit)?
  priv on_close : (() -> Unit)?
  priv mut closed : Bool
}

///|
pub fn[Node, Model, Msg] UiNativeDevtools::start(
  root : @UiNativeReconciler.MountedNativeRoot[Node, Model, Msg],
  host~ : String = "127.0.0.1",
  port~ : Int32 = default_port,
  app_id~ : String,
  app_name~ : String,
  platform~ : String,
  target~ : String = "primary",
  contract_fingerprint~ : String = "",
  serve_frames~ : &@devtools.ServeFrameSource? = None,
  capture_rgba~ : (() -> Result[(Int32, Int32, Double, Bytes), String])? = None,
  capture_png~ : (() -> Result[(Int32, Int32, Double, Bytes), String])? = None,
  publish_surface~ : ((Int32, Int32, Double, Bytes) -> @devtools.DevtoolsSurfaceFrame?)? = None,
  surface_throttle_ms~ : Double = 200.0,
  announce~ : Bool = true,
  on_env_override~ : ((@devtools.DevtoolsEnvState) -> Bool)? = None,
  work_meter~ : @Fabric.WorkMeter? = None,
  graph~ : @Reactive.Graph? = None,
  causal~ : @Reactive.CausalRing? = None,
  enable_effect_ui~ : Bool = true,
  auto_notify_flush~ : Bool = false,
  dials~ : @dials.DialStore? = None,
  now_ms~ : Double = 0.0,
  now_ms_fn~ : (() -> Double)? = None,
  on_close~ : (() -> Unit)? = None,
) -> Result[UiNativeDevtools[Node], String] {
  let effective_meter = match work_meter {
    Some(m) => m
    None => {
      let m = @Fabric.WorkMeter::new(enabled=true)
      m.begin_seg()
      m.record_layout_frame(rebuilt=true, repainted=true)
      ignore(m.end_seg())
      m
    }
  }
  let effective_frames : &@devtools.ServeFrameSource? = match serve_frames {
    Some(sf) => Some(sf)
    None =>
      match (capture_rgba, capture_png) {
        (Some(cap_rgba), Some(cap_png)) =>
          Some(
            @devtools.FnServeFrameSource::new(
              capture_rgba=cap_rgba,
              capture_png=cap_png,
            ),
          )
        _ => None
      }
  }
  let recorder = EffectUiRecorder::new()
  let effect_ui_cb : (() -> Array[@devtools.EffectUiNodeSnapshot])? = if enable_effect_ui {
    Some(fn() { effect_ui_snapshots(root) })
  } else {
    None
  }
  let effect_ui_entries_cb : (() -> Array[@devtools.EffectUiEntrySnapshot])? = if enable_effect_ui {
    Some(fn() { effect_ui_entries(root, recorder) })
  } else {
    None
  }
  let effect_ui_restore_cb : ((Int32) -> Bool)? = if enable_effect_ui {
    Some(fn(seq) { effect_ui_restore(root, recorder, seq) })
  } else {
    None
  }
  let ws_host = match
    @devtools.DevtoolsWsHost::start(
      root.session(),
      host~,
      port~,
      app_id~,
      app_name~,
      platform~,
      target~,
      contract_fingerprint~,
      serve_frames=effective_frames,
      capture_rgba~,
      publish_surface~,
      surface_throttle_ms~,
      announce~,
      on_env_override~,
      work_meter=Some(effective_meter),
      graph~,
      causal~,
      effect_ui=effect_ui_cb,
      effect_ui_entries=effect_ui_entries_cb,
      effect_ui_restore=effect_ui_restore_cb,
      dials~,
      now_ms~,
    ) {
    Ok(h) => h
    Err(e) => {
      match on_close {
        Some(f) => f()
        None => ()
      }
      return Err(e)
    }
  }
  ignore(ws_host.agent().step_frame(dt_ms=16.0))
  let flush_unsub : (() -> Unit)? = if auto_notify_flush {
    Some(
      root
      .session()
      .add_after_flush_hook(fn() {
        let ts = match now_ms_fn {
          Some(f) => f()
          None => 0.0
        }
        notify_host_flush(ws_host, effective_meter, ts)
      }),
    )
  } else {
    None
  }
  Ok({
    host: ws_host,
    recorder,
    work_meter: effective_meter,
    flush_unsub,
    on_close,
    closed: false,
  })
}

///|
pub fn[Node] UiNativeDevtools::host(
  self : UiNativeDevtools[Node],
) -> @devtools.DevtoolsWsHost[Node] {
  self.host
}

///|
pub fn[Node] UiNativeDevtools::agent(
  self : UiNativeDevtools[Node],
) -> @devtools.UiHostDevtools[Node] {
  self.host.agent()
}

///|
pub fn[Node] UiNativeDevtools::bound_port(
  self : UiNativeDevtools[Node],
) -> Int32 {
  self.host.bound_port()
}

///|
pub fn[Node] UiNativeDevtools::work_meter(
  self : UiNativeDevtools[Node],
) -> @Fabric.WorkMeter {
  self.work_meter
}

///|
pub fn[Node] UiNativeDevtools::recorder(
  self : UiNativeDevtools[Node],
) -> EffectUiRecorder {
  self.recorder
}

///|
pub fn[Node] UiNativeDevtools::poll(
  self : UiNativeDevtools[Node],
  now_ms~ : Double = 0.0,
) -> Int32 {
  self.host.poll(now_ms~)
}

///|
pub fn[Node] UiNativeDevtools::notify_frame(
  self : UiNativeDevtools[Node],
  now_ms~ : Double = 0.0,
) -> Unit {
  self.host.notify_frame(now_ms~)
}

///|
pub fn[Node] UiNativeDevtools::on_flush(
  self : UiNativeDevtools[Node],
  now_ms~ : Double = 0.0,
) -> Unit {
  if self.closed {
    return
  }
  notify_host_flush(self.host, self.work_meter, now_ms)
}

///|
pub fn[Node] UiNativeDevtools::close(self : UiNativeDevtools[Node]) -> Unit {
  if self.closed {
    return
  }
  self.closed = true
  match self.flush_unsub {
    Some(unsub) => unsub()
    None => ()
  }
  self.host.close()
  match self.on_close {
    Some(f) => f()
    None => ()
  }
}

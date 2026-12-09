///|
/// Native half of the Tailwind fidelity probe (see `spec.mjs` / `gen.mjs` / `compare.mjs`).
/// Mounts the generated probe tree on AppKit and prints one `RECT id x y w h` line per
/// probe node (window coordinates, top-left origin), optionally capturing a PNG.

///|
fn probe_app() -> @Ui.UiComp[Unit, Unit, Unit, @Ui.NoEnv] {
  @Ui.UiComp::make(
    "FidelityProbe",
    init=fn(ctx) { ctx.set(()) },
    update=fn(ctx, _msg) { ctx.set(()) },
    view=fn(_ctx, _m) {
      @UiNative.scroll(
        class="flex flex-col gap-6 p-4 items-start w-full h-full bg-white",
        testid="probe-root",
        probe_cases(),
      )
    },
  )
}

///|
fn main {
  @UiAppKit.set_text_font_smoothing(false)
  let args = @env.args()
  let mut screenshot_path : String? = None
  let mut scroll_y = 0.0
  let mut hold = 0.0
  let mut i = 1
  while i < args.length() {
    if args[i] == "--screenshot" && i + 1 < args.length() {
      i += 1
      screenshot_path = Some(args[i])
    } else if args[i] == "--hold" && i + 1 < args.length() {
      i += 1
      hold = @UiNative.parse_double_wire(args[i]).unwrap_or(0.0)
    } else if args[i] == "--scroll-y" && i + 1 < args.length() {
      i += 1
      scroll_y = @UiNative.parse_double_wire(args[i]).unwrap_or(0.0)
    }
    i += 1
  }
  let app = @AppKit.ns_app()
  ignore(
    app.set_activation_policy(@AppKit.NSApplicationActivationPolicy::regular()),
  )
  let window = @UiAppKit.make_vibrant_window(
    title="Fidelity Probe",
    width=1280.0,
    height=900.0,
    chromeless=true,
  )
  let (surface, root) = @UiAppKit.mount_window(window, probe_app(), ())
  window.make_key_and_order_front()
  let timers : Array[@Foundation.NSTimer] = []
  let timer = @Foundation.NSTimer::scheduled_timer_with_time_interval_repeats(
    0.1,
    false,
    block=fn(_t) {
      root.relayout()
      if scroll_y > 0.0 {
        ignore(surface.scroll_testid("probe-root", 0.0, scroll_y))
      }
      let base = surface.root_nsview()
      for id in probe_ids {
        match surface.node_by_testid(id) {
          Some(nid) =>
            match surface.view_of(nid) {
              Some(v) => {
                let r = v.convert_rect_to_view(v.bounds(), view=base)
                println(
                  "RECT \{id} \{r.origin.x} \{r.origin.y} \{r.size.width} \{r.size.height}",
                )
              }
              None => println("MISSING \{id}")
            }
          None => println("MISSING \{id}")
        }
      }
      match screenshot_path {
        Some(p) =>
          if !surface.capture_window_composited_png(p) {
            println("NOTE composited capture unavailable; using layer render")
            ignore(surface.capture_window_png(p))
          }
        None => ()
      }
      // `--hold N`: stay on screen for N seconds so an external WindowServer capture
      // (`screencapture -l <WINDOW id>`) can grab the real composited pixels.
      println("WINDOW \{window.window_number()}")
      let quit = fn() {
        root.dispose()
        surface.close()
        app.stop_and_wake()
      }
      if hold > 0.0 {
        timers.push(
          @Foundation.NSTimer::scheduled_timer_with_time_interval_repeats(
            hold,
            false,
            block=fn(_t) { quit() },
          ),
        )
      } else {
        quit()
      }
    },
  )
  timers.push(timer)
  app.run()
  ignore(timers)
}

///|
/// Full `UiNativeReconciler` Windows 11 WinUI 3 Fluent 2 host for the
/// Kestrel Travel Notebook (`@app.notebook_app()`).
///
/// Consumes `opraying/win32@0.1.12` from the local registry with zero `.xaml`
/// files, zero MSIX packaging, and zero `Bootstrap.dll`.

///|
#borrow(rect_path)
extern "C" fn c_place_and_record(
  hwnd : UInt64,
  x : Int32,
  y : Int32,
  w : Int32,
  h : Int32,
  dark : Int32,
  rect_path : Bytes,
  rect_path_len : Int32,
) -> Unit = "uin_winui3_place_and_record"

///|
extern "C" fn c_client_w_dip(hwnd : UInt64) -> Double = "uin_winui3_client_width_dip"

///|
extern "C" fn c_client_h_dip(hwnd : UInt64) -> Double = "uin_winui3_client_height_dip"

///|
extern "C" fn c_schedule_exit(app_raw : UInt64, ms : Int32) -> Unit = "uin_winui3_schedule_exit"

///|
fn main {
  let args = @env.args()
  let mut rect_file = ""
  let mut quit_ms = 0
  // `--dark` / `--light` force a theme; otherwise the window follows the OS.
  let mut dark : Bool? = None
  let mut i = 1
  while i < args.length() {
    if args[i] == "--rect-file" && i + 1 < args.length() {
      rect_file = args[i + 1]
      i += 2
    } else if args[i] == "--quit-ms" && i + 1 < args.length() {
      quit_ms = 5500
      i += 2
    } else if args[i] == "--dark" {
      dark = Some(true)
      i += 1
    } else if args[i] == "--light" {
      dark = Some(false)
      i += 1
    } else {
      i += 1
    }
  }

  let win_holder : Ref[@Microsoft_UI_Xaml.IWindow?] = { val: None, }
  let surf_holder : Ref[@UiWinUI3.WinUI3Surface?] = { val: None, }
  let keep_alive : Array[() -> Unit] = []
  let win_w = 1260
  let win_h = 820
  let client_w = 1244.0
  let client_h = 780.0

  @Microsoft_UI_Xaml.run_application(fn(app) {
    try {
      let win_raw = @Roapi.ro_activate_instance("Microsoft.UI.Xaml.Window")
      let win = @Microsoft_UI_Xaml.IWindow::query(win_raw)
      win.set_title("Kestrel Travel Notebook — Windows 11 WinUI 3")
      let (surface, mounted) = @UiWinUI3.mount_window(
        win,
        @app.notebook_app(),
        (),
        width=client_w,
        height=client_h,
        dark?,
      )
      keep_alive.push(fn() { mounted.relayout() })
      win.activate()
      let hwnd = win.hwnd()
      if hwnd != 0UL {
        let path_bytes = Bytes::makei(rect_file.length(), fn(idx) {
          rect_file[idx].to_byte()
        })
        c_place_and_record(
          hwnd,
          16,
          12,
          win_w,
          win_h,
          if surface.is_dark_mode() {
            1
          } else {
            0
          },
          path_bytes,
          path_bytes.length(),
        )
        let cw = c_client_w_dip(hwnd)
        let ch = c_client_h_dip(hwnd)
        if cw > 100.0 && ch > 100.0 {
          surface.set_viewport_size(cw, ch)
          mounted.relayout()
        }
      }
      if quit_ms > 0 {
        c_schedule_exit(app.as_com().raw(), quit_ms)
      }
      win_holder.val = Some(win)
      surf_holder.val = Some(surface)
    } catch {
      e => println("notebook-winui3 on_launched error: \{e}")
    }
  }) catch {
    @Win32Runtime.Win32Failure::RequiresWindows(api, _, _) =>
      println("notebook-winui3: host skip (\{api} requires Windows 11+)")
    e => println("notebook-winui3 failed: \{e}")
  }
}

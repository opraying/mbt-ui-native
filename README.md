# Effect UI Native (`opraying/ui-native` v0.4.0)

Pure-MoonBit declarative native UI built on `opraying/ui@0.4.0`, `opraying/reactive@0.1.0`, `opraying/reconciler@0.1.0`, and `opraying/taffy@0.3.0` — running the **exact same MoonBit application** natively across **6 real platform backends**: **macOS (AppKit)**, **iOS / iPadOS / visionOS (UIKit)**, **Linux (GTK4)**, **Android (`android.view` / `android.widget` JNI)**, **Windows (Win32 `HWND` / Common Controls)**, and **Web (HTML5 DOM)**, plus **headless tests**, with **zero JavaScript engine** (`JavaScriptCore` / Hermes / V8), **zero WebView**, and **deterministic cross-platform Flexbox + CSS Grid layout** (`LayoutTree` + shared `@Ui.Virtualizer` + `OverlayBook` popover placement).

## What's New in v0.4.0

- **`UiUIKit` — Native iOS / iPadOS / visionOS Backend** (`opraying/objc2@0.1.4`): Full `UIKitSurface` implementing `HostOps[Int32]` (`engine_layout = true`) over native `UIView`, `UIScrollView` + `UIRefreshControl`, `UILabel` (`sizeThatFits:`), `UIImageView` (SF Symbols / `FilePath` / `RawBytes`), `UIButton`, `UISwitch`, `UISegmentedControl`, `UIMenu`/`UIAction`, `UITextField` with IME `markedTextRange` controlled-widget guards, `UISlider`, `UIProgressView`/`UIActivityIndicatorView`, `bringSubviewToFront:` sticky headers, `CGAffineTransform`/`CALayer` transforms & borders, Light/Dark `UIUserInterfaceStyle`, 60fps `NSTimer` ticks, `UIPanGestureRecognizer`, haptics, `DeviceHub` safe-area/keyboard sync, `define_view`, and 3x Retina PNG capture (`UIGraphicsImageRenderer`). Verified live in iPhone 18 Pro Simulator (`examples/notebook/ios`).
- **`UiAndroid` — Native Android JNI Backend** (`opraying/jni@0.1.5`): Full `AndroidSurface` implementing `HostOps[Int32]` (`engine_layout = true`) over `@AndroidApp.Activity` + `@JniRuntime` (every flush wrapped in `with_local_frame(512, ...)`), `FrameLayout` dp-to-px absolute layout, `View::bring_to_front` sticky headers, `ScrollView`/`HorizontalScrollView`, `TextView` (`MeasureSpec`), `Button`, `EditText` (`TextWatcher` + `syncing` guard + `set_selection`), `CheckBox`/`Switch`/`PopupMenu`/`PopupWindow`/`SeekBar`/`ProgressBar`/`ImageView` (`BitmapFactory`), `GradientDrawable` Light/Dark palettes, 16ms `View::post_delayed` ticks, `View_OnTouchListener` (`MotionEvent`), `ClipboardManager`/`HapticFeedbackConstants`/`Intent`/`WindowInsets`/`OnBackInvokedDispatcher` wired to `DeviceHub`, and `define_view`. Cross-compiled with Android NDK 29 into `arm64-v8a` `libmbt_notebook.arm64-v8a.so` (`examples/notebook/android`).
- **`UiWin32` — Native Windows Desktop Backend** (`opraying/win32@0.1.5`): Full `Win32Surface` implementing `HostOps[Int32]` (`engine_layout = true`) over Win32 `Window`/`Control` `HWND`s, per-monitor DPI scaling (`dpi_scale_px`/`px_to_dp`), `SetWindowPos(HWND_TOP)` sticky headers, `WM_MOUSEWHEEL` scroll containers, Segoe Fluent / Unicode icons, controlled `TextField`/`SearchField`, `Checkbox`/`Switch`/`Segmented`/`MenuButton` (`popup_menu_tree`), `msctls_trackbar32`/`msctls_progress32`, BMP/PNG `MemoryDC` `Image`, 16ms animation timer tick, `Pan` mouse-drag tracking, DWM immersive dark mode, clipboard/`open_url`, `DeviceHub` sync, and `define_view`. Cross-compiled into x86-64 `PE32+` `windows.exe` (`examples/notebook/windows`).

## Package Matrix

| Package                     | Targets     | Role                                                                                                                                                                                                 |
| --------------------------- | ----------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `UiNative`                  | `native+js` | Semantic native widget DSL (25 `NativeKind`s incl. `Grid`, `Image`, `RefreshControl`, `Custom(String)`), `Animation`/`LayoutAnimation`, `Pan`/`Drawer`/`KeyboardAvoidingView`, `NativeRouter`/`Stack`, `DeviceHub`, `@Ui.Virtualizer`-backed `VirtualList`, `HostEffect` commands |
| `UiNativeReconciler`        | `native+js` | Platform-agnostic LIS keyed reconciler + persistent incremental `@Taffy.LayoutTree` engine, `LayoutAnimation` frame interpolation, sticky header pinning, gesture takeover, `define_view` hooks, blur-on-unmount, O(1) `@Reactive.Owner` prop patching, JSON state reload |
| `UiNativeTesting`           | `native+js` | Deterministic headless `MockNativeHost` + `TestDevice` with `advance_frame_ms`, gesture simulation, sticky header frame & z-order assertions, `define_view`, and `@Ui.Virtualizer` verification      |
| `UiAppKit`                  | `native`    | Pure frame-driven macOS AppKit backend (`opraying/objc2@0.1.4`, `FlippedContainerView`, `NSImageView`, 60fps `NSTimer`, sticky z-ordering, Light/Dark Aqua, Retina PNG capture)                     |
| `UiUIKit`                   | `native`    | Pure frame-driven iOS / iPadOS / visionOS UIKit backend (`opraying/objc2@0.1.4`, `UIView`/`UIScrollView`/`CALayer`, SF Symbols, haptics, `DeviceHub` safe-area/keyboard, 3x Retina PNG capture)      |
| `UiGtk`                     | `native`    | Pure frame-driven Linux GTK4 backend (`opraying/linux@0.1.5`, `@Gtk.Fixed`, `@Gtk.Picture`, `@Gtk.Spinner`, `add_tick_callback`, sticky z-ordering, `ScrolledWindow`, CSS themes)                    |
| `UiAndroid`                 | `native`    | Pure frame-driven Android JNI backend (`opraying/jni@0.1.5`, `FrameLayout`, `with_local_frame`, `TextWatcher` controlled guards, `GradientDrawable`, `WindowInsets`/`BackHandler`, `BitmapFactory`)   |
| `UiWin32`                   | `native`    | Pure frame-driven Windows Win32 backend (`opraying/win32@0.1.5`, `HWND` + Common Controls, per-monitor DPI scaling, `SetWindowPos(HWND_TOP)` sticky headers, DWM dark mode, `MemoryDC`)              |
| `UiNativeDom`               | `js`        | Browser HTML5 DOM compatibility backend (`engine_layout = false` native CSS Flexbox + CSS Grid, semantic ARIA roles, CSS sticky/transforms)                                                          |
| `examples/notebook/app`     | `native+js` | Full 3-pane **Kestrel Travel Notebook ("From Naples to the Alps")** shared verbatim across all 6 platform entrypoints                                                                                |
| `examples/notebook/macos`   | `native`    | Thin macOS AppKit executable (zero `JavaScriptCore`, `--smoke-test`, Light/Dark Retina PNG capture)                                                                                                  |
| `examples/notebook/ios`     | `native`    | Thin iOS UIKit executable (live iOS Simulator `--smoke-test` + Light/Dark 3x Retina PNG capture)                                                                                                     |
| `examples/notebook/linux`   | `native`    | Thin Linux GTK4 executable (`Gtk.Application`)                                                                                                                                                       |
| `examples/notebook/android` | `native`    | Thin Android JNI Activity entrypoint (`AndroidSurface::mount_activity`, `AndroidManifest.xml`, NDK `arm64-v8a` `.so`)                                                                                |
| `examples/notebook/windows` | `native`    | Thin Windows Win32 executable (`Win32Surface`, `--smoke-test`, cross-compiles to x86-64 `PE32+`)                                                                                                     |
| `examples/notebook/web`     | `js`        | Thin Web DOM executable mounting into `#app` (`examples/notebook/web/index.html`)                                                                                                                    |

## Quick Commands

All commands automatically source `scripts/setup-env.sh` (using an isolated `_cache/moon-home` pointing at the local registry when `MOON_HOME` is unset).

```bash
# Type-check all packages on native (macOS), ios-sim (UiUIKit), and js targets (--deny-warn)
./scripts/ui-native.sh check

# Run full test suite (debug + release) on native (incl. UiAppKit/UiUIKit/UiAndroid/UiWin32) and js targets
./scripts/ui-native.sh test

# Build release macOS binary and run automated real-NSWindow E2E smoke test + Light/Dark Retina screenshots
./scripts/ui-native.sh smoke-macos \
  --screenshot /tmp/ui-native-macos-light.png \
  --screenshot-dark /tmp/ui-native-macos-dark.png

# Build & run UiUIKit unit tests + iOS Notebook smoke test + Light/Dark 3x Retina screenshots inside booted iOS Simulator
./scripts/ui-native.sh smoke-ios \
  --screenshot /tmp/ui-native-ios-light.png \
  --screenshot-dark /tmp/ui-native-ios-dark.png

# Cross-compile Android arm64-v8a shared library via Android NDK
./scripts/ui-native.sh build-android

# Cross-compile Windows x86-64 PE32+ executable
./scripts/ui-native.sh build-windows

# Verify otool -L has zero JavaScriptCore across all 6 backends and all upstream repos are clean
./scripts/ui-native.sh verify-isolation
```

See [DESIGN.md](DESIGN.md) for the `LayoutTree` engine, `@Ui.Virtualizer` & sticky header architecture, `Animation`/`LayoutAnimation` driver, gesture takeover, and all 6 platform backends.

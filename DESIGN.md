# Effect UI Native (`opraying/ui-native` v0.4.0) — Architecture & Design

`opraying/ui-native` brings MoonBit's TEA + fine-grained reactive component architecture (`opraying/ui@0.4.0` + `opraying/reactive@0.1.0` + `opraying/reconciler@0.1.0`) and deterministic Flexbox + CSS Grid layout engine (`opraying/taffy@0.3.0`) directly to **6 native & web OS toolkits** — **macOS AppKit**, **iOS/iPadOS/visionOS UIKit**, **Linux GTK4**, **Android (`android.view` / `android.widget` JNI)**, **Windows Win32**, and **Web HTML5 DOM** — with **zero JavaScript engine**, **zero WebView**, and **zero handwritten C/ObjC bridge glue** in application code.

## 1. Architecture Overview

```
                     ┌────────────────────────────────────────────┐
                     │   Pure-MoonBit Application (`@Ui.UiComp`)  │
                     │   e.g. `examples/notebook/app`             │
                     │   supported_targets = "native+js"          │
                     └─────────────────────┬──────────────────────┘
                                           │ returns @Ui.ViewNode[Msg, R]
                                           ▼
                     ┌────────────────────────────────────────────┐
                     │         `UiNative` (Semantic DSL)          │
                     │   • 25 `NativeKind`s (`Image`, `Custom`)   │
                     │   • `Animation` & `LayoutAnimation`        │
                     │   • `Pan`/`Pressable`/`Drawer`/`Refresh`   │
                     │   • `NativeRouter` + `StackTransition`     │
                     │   • `DeviceHub` + `@Ui.Virtualizer` list   │
                     └─────────────────────┬──────────────────────┘
                                           │ renders @Ui.RenderedNode
                                           ▼
                     ┌────────────────────────────────────────────┐
                     │      `UiNativeReconciler` (Core Engine)    │
                     │   • Persistent `@Taffy.LayoutTree` pass    │
                     │   • `Scroll` sticky pinning & `Popover`    │
                     │   • `LayoutAnimation` frame interpolation  │
                     │   • `Pan`/`Pressable`/`Scroll` takeover    │
                     │   • `define_view` custom widget hooks      │
                     │   • Keyed LIS moves + O(1) `@Reactive`     │
                     │   • Controlled guards + blur-on-unmount    │
                     └──┬───────┬───────┬───────┬───────┬───────┬─┘
                        │       │       │       │       │       │
   HostOps[Int32]       ▼       ▼       ▼       ▼       ▼       ▼
   (measure_leaf/   ┌───────┐┌───────┐┌─────┐┌───────┐┌─────┐┌────────┐
    set_frame/      │AppKit ││UIKit  ││GTK4 ││Android││Win32││Dom /   │
    schedule_frame) │macOS  ││iOS    ││Linux││JNI    ││HWND ││Testing │
                    └───────┘└───────┘└─────┘└───────┘└─────┘└────────┘
```

## 2. Core Design Decisions

### A. Semantic Native DSL (`UiNative`)

- **25 Portable `NativeKind` Primitives**: `Root`, `VStack`, `HStack`, `ZStack`, `Grid`, `Scroll`, `Spacer`, `Divider`, `Popover`, `Label`, `Paragraph`, `Icon`, `Image`, `Button`, `RowButton`, `Checkbox`, `Switch`, `Segmented`, `MenuButton`, `SearchField`, `TextField`, `Slider`, `Progress`, `RefreshControl`, and extensible `Custom(String)` (`"ui:custom:<name>"`).
- **Native `Animation` & `LayoutAnimation` (`UiNative/animation.mbt`)**:
  - `AnimValue` wraps a `@Reactive.Signal[Double]` with `timing` (`Linear`/`EaseIn`/`EaseOut`/`EaseInOut`/`CubicBezier`), sub-stepped harmonic `spring`, and repeated-knot step-safe `interpolate`.
  - Reactive bindings (`bind_opacity`, `bind_translate_x`, `bind_translate_y`, `bind_scale`, `bind_anim_style`) patch native views in O(1) with zero VDOM re-renders.
  - `configure_next_layout_animation(config)` arms smooth `@Taffy.LayoutTree` frame interpolation across moved/resized nodes on the next commit.
- **Gestures & Native Containers (`UiNative/gestures.mbt`)**:
  - `PanRecognizer` + `pan` implement configurable movement thresholds, axis lock (`Horizontal`/`Vertical`/`Any`), `(x0, y0, move_x, move_y, dx, dy, vx, vy)` payloads, 100ms rest velocity reset, and touch takeover against `pressable` and `scroll`.
  - Enhanced `pressable` (`on_press_in`/`on_press_out`/`on_hover`, pressed/hover visual tokens), `drawer` (backdrop click + horizontal swipe dismissal), `refresh_control` (pull-to-refresh on `scroll`), `keyboard_avoiding_view` (`Padding`/`Height`/`Position`), and `custom_view` for `HostOps::define_view`.
- **`Image` & `ImageBackground` (`UiNative/image.mbt`)**:
  - Supports `FilePath(String)`, zero-copy process-local `RawBytes(Bytes)`, and `Symbol(String)` with `ImageFit` (`Contain`/`Cover`/`Fill`/`Center`), `corner_radius`, `tint`, and `image_background` overlay composition.
- **`NativeRouter` + `Stack` + `StackTransition` + `StackSwipe` + `BackHandler` (`UiNative/router.mbt`)**:
  - Connects `@Ui.TypedRoutes[Route]` and `RouteStack[Route]` to `DeviceHub` deep links (`path_of` prefix boundary validation + `deep_link_sub`) and bottom-priority LIFO `back_sub` (screen-level `back_handler_sub` intercepts before router pop before app exit).
  - `stack` supports `StackTransition::Slide` (horizontal slide + parallax) and `Fade`, plus left-edge `stack_swipe` drag-to-pop with velocity commit evaluation.
- **Complete Native `DeviceHub` Services (`UiNative/device.mbt`, `UiNative/effects.mbt`)**:
  - Reactive subscriptions for `Appearance`, `Dimensions`, `AppState`, `Linking`, `KeyboardState`, `AccessibilityState`, `LayoutDirection` (`Ltr`/`Rtl`), and LIFO `BackHandler`.
  - `PlatformColor` resolver (`Semantic`/`Adaptive`/`Token`) and host commands (`set_window_title`, `copy_clipboard`, `focus`, `blur`, `set_selection`, `clear_text`, `dismiss_keyboard`, `open_url`, `alert`, `set_status_bar_style`, `share`, `vibrate`, `announce_accessibility`, `back_exit`).
- **Shared `@Ui.Virtualizer` `VirtualList` (`UiNative/virtual_list.mbt`)**:
  - `VirtualListState`, `virtual_list_view`, and `virtual_list_component` delegate windowing, sticky selection, and scroll target reconciliation to `opraying/ui@0.4.0`'s `@Ui.Virtualizer`.
  - Feeds `@Taffy.LayoutTree` measured item sizes (`on_layout`) back into `Virtualizer::update(..., MeasuredItemSize)`, supports `ScrollTo` (`Index`/`Key`/`Offset`/`End` + `Align`) with native pixel-rounded landing (`native_scroll_landed`), `maintainVisibleContentPosition` via `keys`, `follow_end`, horizontal & vertical axes, and automatic `with_sticky` marking on sticky indices.
  - Preserves legacy Fenwick `compute_virtual_window` / `virtual_scroll` for static callers.

### B. Platform-Independent Reconciler & `LayoutTree` Engine (`UiNativeReconciler`)

- **Extended `HostOps[Node]`**: Adds `schedule_frame`, `set_scroll_offset`, `bring_to_front`, and `custom_views` (`HostOps::define_view`) alongside widget lifecycle and `LayoutTree` geometry hooks.
- **Pinned Sticky Section Headers**: `layout_scroll_subpass` and live `NativeEvent::Scroll` updates pin direct `Sticky(true)` children flush at the scroll viewport start, smoothly pushing them off when the next sticky header approaches, and raise pinned headers to the front z-order via `HostOps::bring_to_front` with zero VDOM re-renders.
- **Event/Send Effect Batching & Blur-on-Unmount**: Batches synchronous `HostEffect`s (like `layout_animation`) before flushing layout so animations arm deterministically across both sync and async hosts, and explicitly blurs focused `TextField`/`SearchField` widgets on unmount.

### C. Platform Backends (6 Toolkits + Headless Testing)

- **`UiAppKit` (`supported_targets = "native"`)**: Direct Objective-C FFI via `opraying/objc2@0.1.4` (`AppKit`, `Foundation`, `CoreFoundation`). Supports `NSImageView` (`FilePath`/`RawBytes`/`Symbol` + `ImageFit` + tint), 60fps `NSTimer` animation frame ticks, `Opacity` & `Translate`/`Scale` frames, `FlippedContainerView` z-ordered pinned sticky headers, `NSSharingServicePicker` (+ test share hook), `NSHapticFeedbackManager`, `set_selection`/`clear_text`, and TCC-free Retina PNG capture. Links **zero `JavaScriptCore`**.
- **`UiUIKit` (`supported_targets = "native"`)**: Direct Objective-C FFI via `opraying/objc2@0.1.4` (`UIKit`, `QuartzCore`, `CoreGraphics`, `Foundation`). Native top-left `UIView`/`UIScrollView`/`UIRefreshControl`, `UILabel::sizeThatFits:`, SF Symbols & `UIImageView`, `UITextField` IME `markedTextRange` guarded controlled editing, `bringSubviewToFront:` sticky headers, `CGAffineTransform` + `CALayer` borders/corners, `UIUserInterfaceStyle` Light/Dark tokens, `UIPanGestureRecognizer`, haptics, `DeviceHub` safe-area/keyboard sync, `define_view`, and 3x Retina PNG capture via `UIGraphicsImageRenderer`. Compiles cleanly on both `macos` host stubs and `ios-sim` / iOS targets.
- **`UiGtk` (`supported_targets = "native"`)**: Direct GTK4 FFI via `opraying/linux@0.1.5` (`Gtk`, `Gdk`, `GLib`, `Pango`). Supports `@Gtk.Picture` (`FilePath` + `@Gdk.Texture::new_from_bytes` + `ContentFit`), `@Gtk.Spinner` for `RefreshControl`, `Widget::add_tick_callback` frame ticks, `Widget::set_opacity`, `@Gtk.Fixed` sticky z-order raising (`insert_after`), and `Editable::select_region`.
- **`UiAndroid` (`supported_targets = "native"`)**: Direct JNI FFI via `opraying/jni@0.1.5` (`AndroidApp`, `AndroidView`, `AndroidWidget`, `AndroidGraphics`, `AndroidGraphicsDrawable`, `AndroidContent`, `AndroidOs`, `JniRuntime`). Wraps JNI passes in `@JniRuntime.with_local_frame(512, ...)`, positions children inside `FrameLayout` via dp-to-px `FrameLayout_LayoutParams`, raises sticky headers with `View::bring_to_front`, measures text via `MeasureSpec`, guards `EditText` `TextWatcher` with `Ref[Bool]` `syncing`, styles surfaces with `GradientDrawable`, drives 60fps frames via `View::post_delayed(..., 16L)`, wires `View_OnTouchListener`/`WindowInsets`/`OnBackInvokedDispatcher` to `DeviceHub`, and cross-compiles with Android NDK into `arm64-v8a` `.so`.
- **`UiWin32` (`supported_targets = "native"`)**: Direct Win32 FFI via `opraying/win32@0.1.5` (`Winuser`, `Wingdi`, `Commctrl`, `Shellapi`, `Win32Runtime`). Positions `Window`/`Control` `HWND`s in DPI-scaled pixels (`GetDpiForWindow` / `96.0`), raises sticky headers via `SetWindowPos(HWND_TOP)`, handles `WM_MOUSEWHEEL` scrolling, Segoe Fluent / Unicode icons, controlled `TextField`/`SearchField`, `msctls_trackbar32`/`msctls_progress32`, BMP/PNG `MemoryDC` `Image`, 16ms animation timer tick, `Pan` mouse-drag tracking, DWM immersive dark mode, clipboard/`open_url`, `DeviceHub` sync, `define_view`, and cross-compiles on macOS into x86-64 `PE32+` `windows.exe`.
- **`UiNativeDom` (`supported_targets = "js"`)**: Minimal-compat Browser HTML5 DOM backend (`engine_layout = false`, CSS `position: sticky`, `opacity`, `transform`, `<img>`) keeping `moon check --target js` and web tests 0-warning green.
- **`UiNativeTesting` (`supported_targets = "native+js"`)**: Deterministic `MockNativeHost` + `TestDevice` running the exact same `engine_layout = true` `LayoutTree` pass with `advance_frame_ms`, gesture simulation (`pointer_*`, `hover`, `press_in`/`press_out`, `trigger_refresh`), sticky header frame & `front_child_of` assertions, `define_view`, and device service simulation.

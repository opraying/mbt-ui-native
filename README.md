# Effect UI Native (`opraying/ui-native` v0.3.0)

Pure-MoonBit declarative native UI built on `opraying/ui@0.4.0`, `opraying/reactive@0.1.0`, `opraying/reconciler@0.1.0`, and `opraying/taffy@0.3.0` — running the **exact same MoonBit application** natively on **macOS (AppKit)**, **Linux (GTK4)**, **Web (HTML5 DOM)**, and **headless tests**, with **zero JavaScript engine** (`JavaScriptCore` / Hermes / V8), **zero WebView**, and **deterministic cross-platform Flexbox + CSS Grid layout** (`LayoutTree` + shared `@Ui.Virtualizer` + `OverlayBook` popover placement).

## What's New in v0.3.0

- **Native `Animation` & `LayoutAnimation`** (`UiNative/animation.mbt`): `AnimValue` (`timing`, `spring`, repeated-knot step-safe `interpolate`), reactive `bind_opacity`/`bind_translate_x`/`bind_translate_y`/`bind_scale`/`bind_anim_style`, and `configure_next_layout_animation` frame interpolation driven at 60fps on `UiAppKit` (`NSTimer`), `UiGtk` (`Widget::add_tick_callback`), and deterministically in `UiNativeTesting` (`advance_frame_ms`).
- **Gestures & Native Containers** (`UiNative/gestures.mbt`): `pan` (`PanRecognizer` with threshold, axis lock, `(dx, dy, vx, vy)`, 100ms rest velocity reset, and touch takeover inside `pressable`/`scroll`), enhanced `pressable` (pressed/hover visual tokens + `on_hover`), `drawer` (backdrop click + swipe dismissal), `refresh_control` (pull-to-refresh on `scroll`), `keyboard_avoiding_view`, `set_selection` & `clear_text` host commands, blur-on-unmount for focused text fields, and `define_view` (`NativeKind::Custom(String)` + `CustomViewSpec[Node]`).
- **`Image` & `ImageBackground`** (`UiNative/image.mbt`): `NativeKind::Image` supporting local file paths, zero-copy raw PNG/JPEG `Bytes`, and SF Symbol / icon sources with `ImageFit` (`Contain`/`Cover`/`Fill`/`Center`), corner radius, tint, and `image_background` overlay container across `UiAppKit` (`NSImageView`), `UiGtk` (`GtkPicture`), and `UiNativeTesting`.
- **`NativeRouter` + `Stack` + `StackTransition` + `StackSwipe` + `BackHandler`** (`UiNative/router.mbt`): connects `@Ui.TypedRoutes` with `RouteStack`, `DeviceHub` deep links (`linking_sub`), LIFO `back_handler_sub`, animated push/pop `stack_transition` horizontal slide & fade, and left-edge `stack_swipe` back gesture.
- **Complete Native `Device` Services** (`UiNative/device.mbt` + `UiNativeTesting/test_device.mbt`): `KeyboardState` + `dismiss_keyboard`, `AccessibilityState` + `announce_accessibility`, `LayoutDirection` (`Ltr`/`Rtl`), `StatusBarStyle`, `PlatformColor` resolver, `share` (`NSSharingServicePicker` / host callback), and `vibrate` / haptics (`NSHapticFeedbackManager`).
- **Shared `@Ui.Virtualizer` `VirtualList` & Pinned Sticky Headers** (`UiNative/virtual_list.mbt` + `UiNativeReconciler`): dynamic `@Taffy.LayoutTree` row height measurement (`measure: true`), `ScrollTo` (`Index`/`Key`/`Offset`/`End` + `Align` + pixel-rounded landing), `maintainVisibleContentPosition` via `keys`, `follow_end`, horizontal & vertical axes, and z-ordered pinned `sticky` section headers with smooth push-off on macOS AppKit, GTK4, and `MockNativeHost`.

## Package Matrix

| Package                   | Targets     | Role                                                                                                                                                                                                 |
| ------------------------- | ----------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `UiNative`                | `native+js` | Semantic native widget DSL (25 `NativeKind`s incl. `Grid`, `Image`, `RefreshControl`, `Custom(String)`), `Animation`/`LayoutAnimation`, `Pan`/`Drawer`/`KeyboardAvoidingView`, `NativeRouter`/`Stack`, `DeviceHub`, `@Ui.Virtualizer`-backed `VirtualList`, `HostEffect` commands |
| `UiNativeReconciler`      | `native+js` | Platform-agnostic LIS keyed reconciler + persistent incremental `@Taffy.LayoutTree` engine, `LayoutAnimation` frame interpolation, sticky header pinning, gesture takeover, `define_view` hooks, blur-on-unmount, O(1) `@Reactive.Owner` prop patching, JSON state reload |
| `UiNativeTesting`         | `native+js` | Deterministic headless `MockNativeHost` + `TestDevice` with `advance_frame_ms`, gesture simulation, sticky header frame & z-order assertions, `define_view`, and `@Ui.Virtualizer` verification      |
| `UiAppKit`                | `native`    | Pure frame-driven macOS AppKit backend (`FlippedContainerView`, zero `NSStackView`/`NSLayoutConstraint`, `NSImageView`, 60fps `NSTimer` ticks, `NSSharingServicePicker`, `NSHapticFeedbackManager`, sticky z-ordering, Light/Dark Aqua, Retina PNG capture) |
| `UiGtk`                   | `native`    | Pure frame-driven Linux GTK4 backend (`@Gtk.Fixed`, `@Gtk.Picture`, `@Gtk.Spinner`, `add_tick_callback`, sticky z-ordering, `ScrolledWindow` offset/scroll events, CSS themes)                       |
| `UiNativeDom`             | `js`        | Browser HTML5 DOM compatibility backend (`engine_layout = false` native CSS Flexbox + CSS Grid, semantic ARIA roles, CSS sticky/transforms)                                                          |
| `examples/notebook/app`   | `native+js` | Full 3-pane **Kestrel Travel Notebook ("From Naples to the Alps")** showcasing sticky queue headers, native `Image` badge, `LayoutAnimation` sidebar toggle, haptics, `Grid` stats, and popovers     |
| `examples/notebook/macos` | `native`    | Thin macOS AppKit executable (zero `JavaScriptCore`, `--smoke-test`, live resize verification, `--screenshot` Light + `--screenshot-dark` Dark Retina PNG capture)                                   |
| `examples/notebook/linux` | `native`    | Thin Linux GTK4 executable (`Gtk.Application`)                                                                                                                                                       |
| `examples/notebook/web`   | `js`        | Thin Web DOM executable mounting into `#app` (`examples/notebook/web/index.html`)                                                                                                                    |

## Quick Commands

All commands automatically source `scripts/setup-env.sh` (using an isolated `_cache/moon-home` pointing at the local registry).

```bash
# Type-check all packages on both native (macOS) and js targets (--deny-warn)
./scripts/ui-native.sh check

# Run full test suite (debug + release) on both native and js targets
./scripts/ui-native.sh test

# Build release macOS binary and run automated real-NSWindow E2E smoke test + Light/Dark Retina screenshots
./scripts/ui-native.sh smoke-macos \
  --screenshot /path/to/window-light.png \
  --screenshot-dark /path/to/window-dark.png

# Verify otool -L has zero JavaScriptCore and upstream repos are clean
./scripts/ui-native.sh verify-isolation
```

See [DESIGN.md](DESIGN.md) for the `LayoutTree` engine, `@Ui.Virtualizer` & sticky header architecture, `Animation`/`LayoutAnimation` driver, gesture takeover, and platform backend details.

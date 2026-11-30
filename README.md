# Effect UI Native (`opraying/ui-native` v0.2.0)

Pure-MoonBit declarative native UI built on `opraying/ui@0.3.0`, `opraying/reactive@0.1.0`, and `opraying/layout@0.1.0` — running the **exact same MoonBit application** natively on **macOS (AppKit)**, **Linux (GTK4)**, **Web (HTML5 DOM)**, and **headless tests**, with **zero JavaScript engine** (`JavaScriptCore` / Hermes / V8), **zero WebView**, and **deterministic cross-platform Flexbox + CSS Grid layout** (`LayoutTree` + `LayoutVirtual` Fenwick virtualization + `OverlayBook` popover placement).

## Package Matrix

| Package | Targets | Role |
| --- | --- | --- |
| `UiNative` | `native+js` | Semantic native widget DSL (22 `NativeKind`s including `Grid`, layout tokens `Justify`/`WrapMode`/`GridTrack`, `titlebar_safe_area`, `on_scroll`, Fenwick-backed `virtual_scroll`, `HostEffect` commands, and zero-VDOM reactive builders `dyn_label`/`dyn_paragraph`/`dyn_progress`/`bind_*`) |
| `UiNativeReconciler` | `native+js` | Platform-agnostic LIS keyed reconciler + persistent incremental `@Layout.LayoutTree` engine (`measure_leaf`/`set_frame`, `Scroll`/`Popover` sub-passes, `round_tree_cumulative`, `relayout()`, `frame_of`), per-widget `@Reactive.Owner` O(1) prop patching, controlled-widget guards, JSON state reload |
| `UiNativeTesting` | `native+js` | Deterministic headless `MockNativeHost` with `engine_layout = true`, `frame_of`, `set_viewport`, `scroll_to`, `titlebar_safe_left`, and 10k-row `virtual_scroll` verification |
| `UiAppKit` | `native` | Pure frame-driven macOS AppKit backend (`FlippedContainerView`, zero `NSStackView`/`NSLayoutConstraint`, `measure_leaf`/`set_frame`, `NSWindowDidResizeNotification` -> `relayout()`, Light/Dark Aqua `NSAppearance`, SF Symbols, Retina PNG capture) |
| `UiGtk` | `native` | Pure frame-driven Linux GTK4 backend (`@Gtk.Fixed` + `@Gtk.Widget::measure` + `set_size_request`, `Grid`, `ScrolledWindow` scroll events, freedesktop icons, CSS themes) |
| `UiNativeDom` | `js` | Browser HTML5 DOM backend (`engine_layout = false` native CSS Flexbox + CSS Grid, semantic ARIA roles, `scroll` events, CSS custom properties) |
| `examples/notebook/app` | `native+js` | Full 3-pane **Kestrel Travel Notebook ("From Naples to the Alps")** (9 notes, 10 tasks, `titlebar_safe_area`, editorial `max_width=680` centered Reader column, 3-column `Grid` Trip Stats Strip, search, filters, popovers, archive banner) |
| `examples/notebook/macos` | `native` | Thin macOS AppKit executable (`1.3 MB` release binary, zero `JavaScriptCore`, `--smoke-test`, live resize verification, `--screenshot` Light + `--screenshot-dark` Dark Retina PNG capture) |
| `examples/notebook/linux` | `native` | Thin Linux GTK4 executable (`Gtk.Application`) |
| `examples/notebook/web` | `js` | Thin Web DOM executable mounting into `#app` (`examples/notebook/web/index.html`) |

## Binary Footprint (v0.2.0 Release)

- **`examples/notebook/macos` (`opraying/ui-native` v0.2.0)**: **1.3 MB** single self-contained native Mach-O executable (includes full `opraying/layout@0.1.0` Flexbox + CSS Grid + Fenwick layout engine, AppKit driver, and Notebook app) — links `AppKit.framework` & `Foundation.framework`, links **zero `JavaScriptCore.framework`**, needs **zero external JS bundle**.
- **`effect-appkit-mvp` (prior JS-bridged architecture)**: `~1.0 MB` native host binary + `956 KB` `app.bundle.js` (`~1.95 MB` total) + runtime `JavaScriptCore` VM.
- **`examples/notebook/web`**: `1.6 MB` standalone JS bundle (`dist/notebook-web.js`).

## Quick Commands

All commands automatically source `scripts/setup-env.sh` (using an isolated `_cache/moon-home` pointing at the local registry).

```bash
# Type-check all packages on both native (macOS) and js targets (--deny-warn)
./scripts/ui-native.sh check

# Run full test suite (debug + release) on both native and js targets
./scripts/ui-native.sh test

# Build release macOS binary and run automated real-NSWindow E2E smoke test
./scripts/ui-native.sh smoke-macos

# Run smoke test and capture Light + Dark Aqua full-window Retina PNG screenshots
./scripts/ui-native.sh smoke-macos \
  --screenshot /path/to/window-light.png \
  --screenshot-dark /path/to/window-dark.png

# Launch interactive 1280×820 macOS Kestrel Travel Notebook window
# (includes View -> Light/Dark Appearance, live resize relayout, and ⌘R State Snapshot Reload)
./scripts/ui-native.sh demo-macos

# Build release Web JS bundle into dist/notebook-web.js
./scripts/ui-native.sh build-web

# Verify otool -L has zero JavaScriptCore and upstream repos are clean
./scripts/ui-native.sh verify-isolation
```

See [DESIGN.md](DESIGN.md) for the `LayoutTree` engine, Fenwick `virtual_scroll`, `UiAppKit`/`UiGtk` frame-driven backend architecture, and controlled-widget guard details.

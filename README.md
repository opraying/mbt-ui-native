# Effect UI Native (`opraying/ui-native`)

Pure-MoonBit declarative native UI built on `opraying/ui@0.3.0` and `opraying/reactive@0.1.0` — running the **exact same MoonBit application** natively on **macOS (AppKit)**, **Linux (GTK4)**, **Web (HTML5 DOM)**, and **headless tests**, with **zero JavaScript engine** (`JavaScriptCore` / Hermes / V8) and **zero WebView**.

## Package Matrix

| Package | Targets | Role |
| --- | --- | --- |
| `UiNative` | `native+js` | Semantic native widget DSL (21 `NativeKind`s, tokens, `HostEffect` commands, plus zero-VDOM reactive builders `dyn_label`/`dyn_paragraph`/`dyn_progress` and property binders `bind_*`) |
| `UiNativeReconciler` | `native+js` | Platform-agnostic LIS keyed reconciler, per-widget `@Reactive.Owner` O(1) `render_effect` prop patching, prop diffing, controlled-widget guards, JSON state reload |
| `UiNativeTesting` | `native+js` | Deterministic headless `MockNativeHost` for fast cross-platform UI tests |
| `UiAppKit` | `native` | macOS AppKit backend (`NSWindow`, vibrancy, `NSStackView`, `NSPopover`, SF Symbols, Retina PNG capture) |
| `UiGtk` | `native` | Linux GTK4 backend (`GtkApplicationWindow`, `GtkBox`, `GtkPopover`, freedesktop icons, CSS themes) |
| `UiNativeDom` | `js` | Browser HTML5 DOM backend with semantic ARIA roles & CSS custom properties |
| `examples/notebook/app` | `native+js` | Full 3-pane **Kestrel Travel Notebook ("From Naples to the Alps")** (9 notes, 10 tasks, search, filters, popovers, archive banner, reader) |
| `examples/notebook/macos` | `native` | Thin macOS AppKit executable (`1.0 MB` release binary, zero `JavaScriptCore`, `--smoke-test` + `--screenshot`) |
| `examples/notebook/linux` | `native` | Thin Linux GTK4 executable (`Gtk.Application`) |
| `examples/notebook/web` | `js` | Thin Web DOM executable mounting into `#app` (`examples/notebook/web/index.html`) |

## Binary Footprint (macOS Release)

- **`examples/notebook/macos` (`opraying/ui-native`)**: **1.0 MB** single self-contained native Mach-O executable — links `AppKit.framework` & `Foundation.framework`, links **zero `JavaScriptCore.framework`**, needs **zero external JS bundle**.
- **`effect-appkit-mvp` (prior JS-bridged architecture)**: `~1.0 MB` native host binary + `956 KB` `app.bundle.js` (`~1.95 MB` total) + runtime `JavaScriptCore` VM.
- **`examples/notebook/web`**: `1.0 MB` standalone JS bundle (`dist/notebook-web.js`).

## Quick Commands

All commands automatically source `scripts/setup-env.sh` (using an isolated `_cache/moon-home` pointing at the local registry).

```bash
# Type-check all packages on both native (macOS) and js targets (--deny-warn)
./scripts/ui-native.sh check

# Run full test suite (debug + release) on both native and js targets
./scripts/ui-native.sh test

# Build release macOS binary and run automated real-NSWindow E2E smoke test
./scripts/ui-native.sh smoke-macos

# Run smoke test and capture a full-window Retina PNG screenshot
./scripts/ui-native.sh smoke-macos --screenshot /path/to/window.png

# Launch interactive 1280×820 macOS Kestrel Travel Notebook window
# (includes View -> Light/Dark Appearance and ⌘R State Snapshot Reload)
./scripts/ui-native.sh demo-macos

# Build release Web JS bundle into dist/notebook-web.js
./scripts/ui-native.sh build-web

# Verify otool -L has zero JavaScriptCore and sibling repos are clean
./scripts/ui-native.sh verify-isolation
```

See [DESIGN.md](DESIGN.md) for reconciler, controlled-widget guard, and backend architecture details.

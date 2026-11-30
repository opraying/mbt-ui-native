# Effect UI Native (`opraying/ui-native`) — Architecture & Design

`opraying/ui-native` brings MoonBit's TEA + fine-grained reactive component architecture (`opraying/ui@0.3.0` + `opraying/reactive@0.1.0`) directly to **native OS toolkits** (macOS AppKit, Linux GTK4) and **Web HTML5 DOM** with **zero JavaScript engine**, **zero WebView**, and **zero handwritten C/ObjC bridge glue** in application code.

## 1. Architecture Overview

```
                     ┌──────────────────────────────────────────┐
                     │   Pure-MoonBit Application (`@Ui.UiComp`)│
                     │   e.g. `examples/notebook/app`           │
                     │   supported_targets = "native+js"        │
                     └────────────────────┬─────────────────────┘
                                          │ returns @Ui.ViewNode[Msg, R]
                                          ▼
                     ┌──────────────────────────────────────────┐
                     │        `UiNative` (Semantic DSL)         │
                     │   21 `NativeKind`s, semantic tokens,     │
                     │   typed props & `HostEffect` commands    │
                     └────────────────────┬─────────────────────┘
                                          │ renders @Ui.RenderedNode
                                          ▼
                     ┌──────────────────────────────────────────┐
                     │     `UiNativeReconciler` (Platform-Free) │
                     │   • Prop diffing & optional prop reset   │
                     │   • Keyed LIS minimal child moves        │
                     │   • Centralized controlled-widget guards │
                     │   • `HostEffect` & `ElemRef` routing     │
                     │   • JSON state export & in-place reload  │
                     └──────┬──────────┬──────────┬──────────┬──┘
                            │          │          │          │
              HostOps[Int32]│          │          │          │
                            ▼          ▼          ▼          ▼
                     ┌──────────┐┌──────────┐┌──────────┐┌────────────────┐
                     │ UiAppKit ││  UiGtk   ││UiNative  ││UiNativeTesting │
                     │  macOS   ││  Linux   ││   Dom    ││  Headless Mock │
                     │  AppKit  ││   GTK4   ││ Web HTML ││  native + js   │
                     └──────────┘└──────────┘└──────────┘└────────────────┘
```

## 2. Core Design Decisions

### A. Semantic Native DSL (`UiNative`)
- Encodes 21 portable `NativeKind` primitives (`Root`, `VStack`, `HStack`, `ZStack`, `Scroll`, `Spacer`, `Divider`, `Popover`, `Label`, `Paragraph`, `Icon`, `Button`, `RowButton`, `Checkbox`, `Switch`, `Segmented`, `MenuButton`, `SearchField`, `TextField`, `Slider`, `Progress`) onto `@Ui.ViewNode[Msg, R]` using structured `"ui:<kind>"` tags and typed `@Ui.PropValue`s.
- Uses semantic design tokens (`TextRole`, `FontWeight`, `ColorToken`, `SurfaceToken`, `Align`, `Insets`) instead of platform-specific pixels or colors, so macOS resolves them to vibrant `NSColor` / `NSVisualEffectView`, GTK4 resolves them to Adwaita/GTK CSS classes, and Web resolves them to CSS custom properties with `prefers-color-scheme`.
- Exposes host effects as pure `@Ui.IssuedCmd` values (`set_window_title_cmd`, `copy_clipboard_cmd`, `focus_cmd`, `blur_cmd`) without breaking TEA purity.

### B. Platform-Independent Native Reconciler (`UiNativeReconciler`)
- **`HostOps[Node]`**: Minimal 11-field capability record (`root_node`, `create_node`, `insert_before`, `detach_node`, `destroy_node`, `set_prop`, `set_listener`, `run_host_effect`, `set_window_title`, `schedule_flush`, `commit`).
- **Keyed LIS Reconciliation**: Uses `@Reactive.longest_increasing_subsequence` to compute the minimal `insert_before` moves on keyed sibling reorders, preserving native widget identities (focus, scroll offsets, text cursors, animations).
- **Zero-VDOM O(1) Reactive Widget Bindings**: `UiNative/reactive.mbt` (`dyn_label`, `dyn_paragraph`, `dyn_progress`, `bind_text`, `bind_title`, `bind_num_value`, `bind_checked`, `bind_disabled`, `bind_color`, `bind_surface`, `bind_symbol`) encodes reactive property thunks over `@Ui.ViewBuilder::dyn_attr` & `RDynText`; `UiNativeReconciler` binds each live widget's dynamic props under a dedicated `dyn_owner : @Reactive.Owner?` (`graph.render_effect`), patching `AppKit`/`GTK4`/`DOM`/`MockNativeHost` directly in O(1) without re-executing `view()` and reclaiming every reactive slot on widget removal or unmount.
- **Centralized Controlled-Widget Guards**: Tracks `wanted` vs. `actual` values and a `syncing` re-entrancy guard inside the reconciler for `TextField`, `SearchField`, `Checkbox`, `Switch`, `Segmented`, and `Slider`. If an app's `update` rejects or transforms a user edit, the reconciler snaps the OS widget back to `wanted` without triggering infinite feedback loops — eliminating duplicated guard bugs across backends.
- **Pure-MoonBit State Snapshot Reload**: Because `@Ui.UiComp` supports `model_codec=@Ui.Codec::json()`, `MountedNativeRoot::export_state_json()` + `reload_state_json(json)` tear down and remount the component tree in-place while reusing keyed native widgets and preserving live user state — no JS runtime required.

### C. Platform Backends
- **`UiAppKit` (`supported_targets = "native"`)**: Direct Objective-C FFI via `opraying/objc2@0.1.4` (`AppKit`, `Foundation`, `CoreFoundation`). Renders true `NSStackView`, flipped `NSScrollView`, `NSSearchField`, `NSSegmentedControl`, `NSPopover`, `NSMenu`, SF Symbols, chromeless vibrant `NSWindow` (`NSVisualEffectView`), Light/Dark appearance menus, and TCC-free Retina PNG capture (`capture_window_png`). Links **zero `JavaScriptCore`**.
- **`UiGtk` (`supported_targets = "native"`)**: Direct GTK4 FFI via `opraying/linux@0.1.5` (`Gtk`, `Gdk`, `GLib`, `Pango`). Maps all 21 `NativeKind`s to native GTK4 widgets (`GtkBox`, `GtkScrolledWindow`, `GtkPopover`, `GtkCheckButton`, `GtkSwitch`, `GtkSearchEntry`, `GtkScale`, `GtkProgressBar`, etc.) with SF Symbol → freedesktop icon-name translation and GTK CSS theming.
- **`UiNativeDom` (`supported_targets = "js"`)**: Direct Browser DOM FFI via `opraying/js@0.2.0` (`Dom`, `JsRuntime`). Renders semantic accessible HTML5 widgets styled via CSS custom properties so the exact same `@UiNative` app compiles and runs in Web browsers.
- **`UiNativeTesting` (`supported_targets = "native+js"`)**: Deterministic in-memory `MockNativeHost` with `node_by_testid`, interaction simulators (`click`, `edit_text`, `toggle_bool`, `select_item`, `change_num`, `dismiss_popover`, `press_key`), `echo_controlled` stress mode, mutation counters, and full JSON tree snapshots.

## 3. Comparison: Pure-Native `ui-native` vs. JS-Bridged `effect-appkit-mvp`

| Dimension | `effect-appkit-mvp` (JS-Bridged) | `opraying/ui-native` (Pure Native) |
| --- | --- | --- |
| App execution runtime | `JavaScriptCore` VM (`JSContext`) | Compiled MoonBit native binary (AOT) |
| Shipped macOS artifacts | `~1.0 MB` host exe + `956 KB` `app.bundle.js` (`~1.95 MB` total) | **Single `1.0 MB` executable** (zero JS bundle) |
| Linked JS engine | `JavaScriptCore.framework` | **None** (`otool -L` verified) |
| App ↔ UI boundary | JSON/FFI bridge across JSC heap | Direct typed MoonBit function calls |
| Multi-target reuse | macOS + JSC only | **macOS (AppKit) + Linux (GTK4) + Web (DOM) + Headless tests** |
| State preservation | Global JS callbacks + `JSContext` swap | Pure-MoonBit `@Ui.Codec::json()` (`export_state_json` / `reload_state_json`) |

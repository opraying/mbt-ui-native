# Effect UI Native (`opraying/ui-native` v0.2.0) — Architecture & Design

`opraying/ui-native` brings MoonBit's TEA + fine-grained reactive component architecture (`opraying/ui@0.3.0` + `opraying/reactive@0.1.0`) and deterministic Flexbox + CSS Grid layout engine (`opraying/layout@0.1.0`) directly to **native OS toolkits** (macOS AppKit, Linux GTK4) and **Web HTML5 DOM** with **zero JavaScript engine**, **zero WebView**, and **zero handwritten C/ObjC bridge glue** in application code.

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
                     │   22 `NativeKind`s (incl. `Grid`), tokens, │
                     │   Fenwick `virtual_scroll`, `HostEffect`s  │
                     └─────────────────────┬──────────────────────┘
                                           │ renders @Ui.RenderedNode
                                           ▼
                     ┌────────────────────────────────────────────┐
                     │      `UiNativeReconciler` (Core Engine)    │
                     │   • Persistent `@Layout.LayoutTree` pass   │
                     │   • `Scroll` & `Popover` sub-layout passes │
                     │   • `round_tree_cumulative` pixel snapping │
                     │   • Keyed LIS minimal child moves          │
                     │   • O(1) `@Reactive.Owner` prop patching   │
                     │   • Centralized controlled-widget guards   │
                     │   • JSON state export & in-place reload    │
                     └───────┬──────────┬──────────┬──────────┬───┘
                             │          │          │          │
       HostOps[Int32]        │          │          │          │
       (measure_leaf/        │          │          │          │
        set_frame)           ▼          ▼          ▼          ▼
                     ┌──────────┐┌──────────┐┌──────────┐┌────────────────┐
                     │ UiAppKit ││  UiGtk   ││UiNative  ││UiNativeTesting │
                     │  macOS   ││  Linux   ││   Dom    ││  Headless Mock │
                     │ Flipped  ││ GtkFixed ││ Web CSS  ││  LayoutTree    │
                     │  NSView  ││  GTK4    ││ Flex/Grid││  native + js   │
                     └──────────┘└──────────┘└──────────┘└────────────────┘
```

## 2. Core Design Decisions

### A. Semantic Native DSL (`UiNative`)
- Encodes 22 portable `NativeKind` primitives (`Root`, `VStack`, `HStack`, `ZStack`, `Grid`, `Scroll`, `Spacer`, `Divider`, `Popover`, `Label`, `Paragraph`, `Icon`, `Button`, `RowButton`, `Checkbox`, `Switch`, `Segmented`, `MenuButton`, `SearchField`, `TextField`, `Slider`, `Progress`) onto `@Ui.ViewNode[Msg, R]` using structured `"ui:<kind>"` tags and typed `@Ui.PropValue`s (including 4 zero-allocation numeric padding props `pad_top`/`pad_right`/`pad_bottom`/`pad_left`).
- Exposes portable layout tokens (`Align`, `Justify`, `WrapMode`, `GridTrack` (`Px`/`Fr`/`Percent`/`Auto`/`MinMaxPxFr`), `Insets`, `TextRole`, `FontWeight`, `ColorToken`, `SurfaceToken`) plus `max_width`, `max_height`, `flex_grow`, `flex_shrink`, `titlebar_safe_area`, and `on_scroll`.
- **Fenwick-Backed `virtual_scroll` (`UiNative/virtual_list.mbt`)**: Uses `@LayoutVirtual.Fenwick::from_sizes` (`compute_virtual_window`) to compute the visible `[start_index, end_index)` slice and top/bottom spacer heights in $O(\log N)$ time, keeping 10,000-row lists under ~40 live OS widgets.
- Exposes host effects as pure `@Ui.IssuedCmd` values (`set_window_title_cmd`, `copy_clipboard_cmd`, `focus_cmd`, `blur_cmd`) without breaking TEA purity.

### B. Platform-Independent Reconciler & `LayoutTree` Engine (`UiNativeReconciler`)
- **Extended `HostOps[Node]`**: Combines widget lifecycle (`root_node`, `create_node`, `insert_before`, `detach_node`, `destroy_node`, `set_prop`, `set_listener`, `run_host_effect`, `set_window_title`, `schedule_flush`, `commit`) with pure frame-driven layout hooks (`engine_layout`, `viewport_size`, `titlebar_safe_insets`, `measure_leaf`, `set_frame`, `set_scroll_content_size`, `set_popover_frame`).
- **Persistent Incremental `@Layout.LayoutTree` (`layout_engine.mbt`)**:
  - Computes full CSS Flexbox and CSS Grid geometry in pure MoonBit, querying native text/control intrinsic sizes via `measure_leaf(node, avail_w, avail_h)`.
  - Runs dedicated sub-layout passes for `Scroll` (unbounded scroll axis -> `set_scroll_content_size`) and `Popover` (`@LayoutVirtual.overlay_place_fitted` viewport clamping -> `set_popover_frame`).
  - Applies `round_tree_cumulative` at the display's backing scale factor (`1.0` / `2.0` Retina) so adjacent flex/grid siblings have zero subpixel seams.
  - Emits `set_frame` only when a node's rounded `@Layout.Rect` actually changes, and exposes `MountedNativeRoot::relayout()` to recompute all frames on window resize with **zero** `view()` re-renders and `MountedNativeRoot::frame_of(Node)` for geometry inspection.
- **Titlebar Safe Area**: Containers marked `titlebar_safe_area=true` automatically merge the host's `titlebar_safe_insets()` (`left=76.0` on chromeless macOS windows, `Insets::zero()` on Linux and Web), eliminating hardcoded platform offsets.
- **Keyed LIS Reconciliation & O(1) Reactive Bindings**: Uses `@Reactive.longest_increasing_subsequence` for minimal sibling moves, and binds `dyn_label`/`dyn_paragraph`/`dyn_progress`/`bind_*` thunks under per-widget `@Reactive.Owner`s so high-frequency updates patch native widgets in O(1) without VDOM re-renders.
- **Centralized Controlled-Widget Guards**: Tracks `wanted` vs. `actual` values and a `syncing` re-entrancy guard inside the reconciler for `TextField`, `SearchField`, `Checkbox`, `Switch`, `Segmented`, and `Slider`.
- **Pure-MoonBit State Snapshot Reload**: `@Ui.Codec::json()` powers `export_state_json()` + `reload_state_json(json)` for in-place state-preserving reloads without any JS runtime.

### C. Platform Backends
- **`UiAppKit` (`supported_targets = "native"`)**: Direct Objective-C FFI via `opraying/objc2@0.1.4` (`AppKit`, `Foundation`, `CoreFoundation`).
  - Runs with `engine_layout = true` using lightweight `FlippedContainerView` (`isFlipped -> true`, `translatesAutoresizingMaskIntoConstraints = true`) positioned purely via `set_frame` — **zero `NSStackView`** and **zero `NSLayoutConstraint`** conflicts (cutting non-test driver code from `3,081` LOC in v0.1.0 to `2,866` LOC in v0.2.0, with `controls.mbt` reduced from `491` to `280` LOC).
  - Wires `NSWindowDidResizeNotification` directly to `mounted.relayout()`, hooks `NSViewBoundsDidChangeNotification` for `NativeEvent::Scroll`, propagates Light/Dark `NSAppearance` immediately across open windows, renders crisp template SF Symbols (`NSBezelStyle::toolbar()` for menus/toolbar buttons, transparent `Spacer`), and provides `frame_by_testid`, `scroll_testid`, and TCC-free Retina PNG capture (`capture_window_png`). Links **zero `JavaScriptCore`**.
- **`UiGtk` (`supported_targets = "native"`)**: Direct GTK4 FFI via `opraying/linux@0.1.5` (`Gtk`, `Gdk`, `GLib`, `Pango`). Runs with `engine_layout = true` over `@Gtk.Fixed` containers (`put`/`move_`/`remove`), `@Gtk.Widget::set_size_request`, and `@Gtk.Widget::measure` for `measure_leaf`, supporting `Grid`, `MaxWidth`, `Popover` auto-sizing, and `ScrolledWindow` scroll events.
- **`UiNativeDom` (`supported_targets = "js"`)**: Direct Browser DOM FFI via `opraying/js@0.2.0` (`Dom`, `JsRuntime`). Runs with `engine_layout = false` so browser native CSS Flexbox and CSS Grid (`display: grid`, `grid-template-columns`/`rows`, `max-width`, `justify-content`, `flex-wrap`, `scroll` events) handle responsive layout natively.
- **`UiNativeTesting` (`supported_targets = "native+js"`)**: Deterministic in-memory `MockNativeHost` running the exact same `engine_layout = true` `LayoutTree` pass, exposing `frame_of`, `scroll_content_size_of`, `popover_size_of`, `set_viewport`, `scroll_to`, `titlebar_safe_left`, and `live_node_count`.

## 3. Comparison: Pure-Native `ui-native` v0.2.0 vs. JS-Bridged `effect-appkit-mvp`

| Dimension | `effect-appkit-mvp` (JS-Bridged) | `opraying/ui-native` v0.2.0 (Pure Native) |
| --- | --- | --- |
| App execution runtime | `JavaScriptCore` VM (`JSContext`) | Compiled MoonBit native binary (AOT) |
| Layout engine | Ad-hoc AutoLayout / `NSStackView` | Deterministic `opraying/layout@0.1.0` Flexbox + CSS Grid (`LayoutTree`) |
| Virtualization & Overlays | Manual | `@LayoutVirtual.Fenwick` ($O(\log N)$) + `overlay_place_fitted` |
| Shipped macOS artifacts | `~1.0 MB` host exe + `956 KB` `app.bundle.js` (`~1.95 MB` total) | **Single `1.3 MB` executable** (zero JS bundle) |
| Linked JS engine | `JavaScriptCore.framework` | **None** (`otool -L` verified) |
| Multi-target reuse | macOS + JSC only | **macOS (AppKit) + Linux (GTK4) + Web (DOM) + Headless tests** |
| State preservation | Global JS callbacks + `JSContext` swap | Pure-MoonBit `@Ui.Codec::json()` (`export_state_json` / `reload_state_json`) |

# opraying/ui-native

Native UI hosts and semantic DSL for `opraying/ui`, integrated with `opraying/ui-kit` and backed by `opraying/ui-host` across macOS (AppKit), iOS/visionOS (UIKit), Linux (GTK4), Android (JNI), Windows (Win32 & WinUI 3), and Web DOM, plus headless testing (`UiNativeTesting`) and compositor motion bridges (`UiMotion*`).

- **Supported targets**: `native+js` (`UiNative`, `UiNativeReconciler`, `UiNativeTesting` support `native+js`; OS hosts are `native`; `UiNativeDom` and `UiMotionDom` are `js`-only)

## Packages

| Package | Target | Role |
| --- | --- | --- |
| `opraying/ui-native/UiNative` | `native+js` | Semantic widget DSL (`vstack`, `hstack`, `zstack`, `label`, `button`, `text_field`, `scroll`, `virtual_list_view`, `NativeRouter`, animations, gestures, `UiKitComponents` re-exports) |
| `opraying/ui-native/UiNativeReconciler` | `native+js` | Reconciles `@Ui.ViewNode` trees onto `UiHostSession` (`mount_root`, `mount_into_session`, `MountedNativeRoot`) |
| `opraying/ui-native/UiNativeTesting` | `native+js` | Headless in-memory mount & craft audit facade (`mount_root`, `TestDevice`, `assert_ui_craft`) |
| `opraying/ui-native/UiNativeSystem`, `UiKitGuest`, `UiKitHost` | `native+js` | Standalone native OS control helpers and guest/host kit wiring |
| `opraying/ui-native/UiAppKit`, `UiUIKit`, `UiGtk`, `UiAndroid`, `UiWinUI3` | `native` | Platform window/surface facades (`mount_window`, `make_vibrant_window`, system views) |
| `opraying/ui-native/UiNativeDom` | `js` | Browser DOM surface facade (`mount`, `DomNativeSurface`) |
| `opraying/ui-native/UiMotionAppKit`, `UiMotionUIKit`, `UiMotionDom` | platform | Compositor motion bridges (`UiMotionDom` is `js`-only) |

## Usage

Add to `moon.mod`:

```json
"import": {
  "opraying/ui-native": "0.14.18"
}
```

Define a portable component with `UiNative` and mount it headlessly or on a platform surface:

```moonbit
let app : @Ui.UiComp[Unit, Int32, Unit, @Ui.NoEnv] = @UiNative.component(
  "Counter",
  init=fn(ctx) { ctx.set(0) },
  update=fn(ctx, _) { ctx.set(ctx.model() + 1) },
  view=fn(_h, count) {
    @UiNative.vstack(spacing=8.0, [
      @UiNative.label("Count: \{count}"),
      @UiNative.button("Increment", on_press=(), testid="inc"),
    ])
  },
)

// Headless test mount (`native+js`):
let (host, root) = @UiNativeTesting.mount_root(app, ())
```

On the browser (`UiNativeDom`, `js` target):

```moonbit
let (_surface, _root) = @UiNativeDom.mount(doc, container, app, ())
```

## Runtime Caveats

- Native backends render directly through OS toolkits via `opraying/ui-host` with no embedded JS engine or web view.
- Keep shared app packages targeting `native+js` (`UiNative` / `UiNativeReconciler` / `UiNativeTesting`), and isolate platform entrypoints (`UiAppKit`, `UiUIKit`, `UiGtk`, `UiAndroid`, `UiWinUI3`, `UiNativeDom`) in thin target-specific packages.
- Cross-platform app building, signing, packaging (`.app`/`.dmg`/`.pkg`, `.ipa`, 16 KiB `.apk`/`.aab`/`android-universal`, `.deb`/`.rpm`/`.AppImage`/`.tar.gz`, WinUI 3 `.zip`/`.msix`), device launch, and live watch-restart are handled by **`mx`** (`opraying/xtool`) via `mx.toml` (`mx check`, `mx pack -t <target>`, `mx run -t <target>`, `mx dev`).

## Changelog & License

See [CHANGELOG.md](CHANGELOG.md) and [LICENSE](LICENSE) (Apache-2.0).

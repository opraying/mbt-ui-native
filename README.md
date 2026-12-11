# opraying/ui-native

Native UI hosts and semantic DSL for `opraying/ui`, integrated with `opraying/ui-kit` (`UiNative/kit.mbt` typed `@UiKitComponents` builders) and backed by `opraying/ui-host` across **macOS (AppKit)**, **iOS (UIKit)**, **GTK4**, **Android**, **Windows (Win32 & WinUI 3)**, and the **DOM**, plus a headless test host. Consumed by `opraying/design-studio` and Holt Mode-3 (`holt/runtime/native`).

The native hosts do not embed a JavaScript engine and do not open a web view. Retained tree state, `@FabricStyle.StyleEngine`, and `@Taffy.LayoutTree` execution live in `opraying/ui-host`, while `UiNativeReconciler` reconciles `@Ui.ViewNode` trees onto it.

## Scripts

`./scripts/ui-native.sh` checks and tests the shared packages, and builds the platform shells: `smoke-macos`, `smoke-ios`, `build-android`, `build-windows`, and `build-web`. The shared view model is `opraying/ui`.

## Design

`UiNative` is the semantic widget vocabulary (including `UiNative/kit.mbt` over `@UiKitComponents` with explicit `kit_env`) and `UiNativeSystem` provides native OS controls. `UiNativeReconciler` diffs trees with `opraying/reconciler` and drives `opraying/ui-host` (`UiHostSession`), while platform facades (`UiAppKit`, `UiUIKit`, `UiGtk`, `UiAndroid`, `UiWin32`, `UiWinUI3`, `UiNativeDom`, `UiNativeTesting`) and `UiMotion*` bridges delegate to the corresponding `opraying/ui-host` backends (`HostAppKit`..`HostWinUI3`, `HostMotion*`).

## Example

`examples/notebook` is one travel-notes application. Each platform directory is a thin entry that mounts the same component. The web entry is the shortest:

```moonbit
fn main {
  let doc_any = @JsRuntime.global_this().get_prop("document")
  if !@JsRuntime.is_object(doc_any) {
    return
  }
  let doc : @Dom.Document = @JsRuntime.from_any(doc_any)
  let container = match doc.get_element_by_id("app") catch { _ => None } {
    Some(el) => el
    None => return
  }
  let _ = @UiNativeDom.mount(doc, container, @app.notebook_app(), ())
}
```

This needs a browser document with an `#app` element. The macOS, iOS, Android, and Windows directories build that same app into a native shell.

## Backends & Motion Bridges

`UiAppKit` is macOS. `UiUIKit` is iOS, iPadOS, and visionOS. `UiGtk` is Linux. `UiAndroid` is Android. `UiWin32` and `UiWinUI3` are Windows. `UiNativeDom` is the browser and lets the document do its own layout. `UiNativeTesting` is the headless host. Each delegates retained host ops to `opraying/ui-host`.

Compositor-first motion bridges over `opraying/motion` live alongside the hosts: `UiMotionAppKit` (delegating `AppKitMotion` and `MotionHost` to `HostMotionAppKit`), `UiMotionUIKit` (iOS/UIKit Core Animation with centered `anchorPoint = (0.5, 0.5)`), `UiMotionDom` (browser WAAPI), and `UiMotionSampler` (zero-FFI `native+js` sampler).

## License

Apache-2.0. Copyright the opraying contributors.

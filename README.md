# opraying/ui-native

Native UI hosts for `opraying/ui`. One MoonBit view tree runs on AppKit, UIKit, GTK, Android, Win32, and the DOM, plus a headless test host.

The native hosts do not embed a JavaScript engine and do not open a web view. Layout is computed by `opraying/taffy` and applied in the platform's coordinates.

## Scripts

`./scripts/ui-native.sh` checks and tests the shared packages, and builds the platform shells: `smoke-macos`, `smoke-ios`, `build-android`, `build-windows`, and `build-web`. The shared view model is `opraying/ui`.

## Design

`UiNative` is the widget vocabulary. `UiNativeReconciler` diffs that tree with `opraying/reconciler` and lays it out with `opraying/taffy`. Each platform package implements the same host operations: create a view, set a property, and place it. Those operations call `opraying/objc2`, `opraying/jni`, `opraying/linux`, `opraying/win32`, or `opraying/js`.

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

`UiAppKit` is macOS. `UiUIKit` is iOS, iPadOS, and visionOS. `UiGtk` is Linux. `UiAndroid` is Android. `UiWin32` is Windows. `UiNativeDom` is the browser and lets the document do its own layout. `UiNativeTesting` is the headless host.

Compositor-first motion bridges over `opraying/motion` live alongside the hosts: `UiMotionAppKit` (macOS Core Animation + `MotionHost`), `UiMotionUIKit` (iOS/UIKit Core Animation with centered `anchorPoint = (0.5, 0.5)`), `UiMotionDom` (browser WAAPI), and `UiMotionSampler` (zero-FFI `native+js` sampler).

## License

Apache-2.0. Copyright the opraying contributors.

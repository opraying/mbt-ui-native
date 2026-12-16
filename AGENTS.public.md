# opraying/ui-native — Consumer Guide

## Architecture

`opraying/ui-native` provides the concrete OS & Web DOM backend mount facades (`UiAppKit`, `UiUIKit`, `UiGtk`, `UiAndroid`, `UiWinUI3`, `UiNativeDom`), compositor motion bridges (`UiMotion*`), and devtools panels over portable `opraying/ui-runtime` (`UiNative`, `UiNativeReconciler`, `UiNativeTesting`).

## Packages

- Native (`native`): `UiAppKit`, `UiUIKit`, `UiGtk`, `UiAndroid`, `UiWinUI3`, `UiMotionAppKit`, `UiMotionUIKit`, `UiAppKitDevtools`.
- Web (`js`): `UiNativeDom`, `UiMotionDom`.
- Portable devtools helper (`native+js`): `UiNativeDevtools`.

## Common Usage Patterns

```moonbit
// Shared component tested headlessly via UiNativeTesting
let comp = @UiNative.component(
  "Greeting",
  init=fn(ctx) { ctx.set("ready") },
  update=fn(ctx, msg : String) { ctx.set(msg) },
  view=fn(_h, state) {
    @UiNative.vstack(spacing=6.0, [
      @UiNative.label(state, testid="status"),
      @UiNative.button("Go", on_press="running", testid="go"),
    ])
  },
)
let (host, root) = @UiNativeTesting.mount_root(comp, (), viewport_w=320.0, viewport_h=240.0)
let id = host.node_by_testid("go").unwrap()
host.click(id)
root.flush()
assert_eq(root.model(), "running")
root.dispose()
```

- Use `bind_text`, `bind_opacity`, `bind_anim_style`, and `with_motion` for zero-VDOM reactive updates and compositor-driven transitions.

## Consumer Invariants & Pitfalls

- **Keep app code target-neutral**: import `UiNative` in shared app packages and keep `UiAppKit` / `UiUIKit` / `UiNativeDom` in thin entrypoint packages.
- **Stable keys in lists**: pass explicit `key=` on dynamic list children and matched-geometry nodes (`with_matched_geometry`) so LIS reconciliation preserves host node identity.
- **Flush before inspecting host state**: after `host.click(...)` or `root.send(...)` in headless tests, call `root.flush()` (or `root.settle()`) before reading `host.frame_of(...)` or `assert_ui_craft`.
- **Dispose mounted roots**: always call `root.dispose()` when closing a window or finishing a test.
- **Cross-platform app packaging**: declare `mx.toml` and use **`mx`** (`opraying/xtool`: `mx check`, `mx pack -t <target>`, `mx run -t <target>`, `mx dev`) to build, sign, package, and launch native `ui-native` apps across macOS, iOS, Android, Linux, and Windows (WinUI 3) without custom shell assembly scripts.

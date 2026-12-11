# ui-native (`mbt-ui-native`)

Native UI hosts and semantic DSL for `opraying/ui` (`opraying/ui-native`), integrated with `opraying/ui-kit` and delegating retained tree/backend execution to `opraying/ui-host`: one MoonBit view tree running on AppKit, UIKit, GTK4, Android, Win32, WinUI 3, Web DOM, and a headless test host — consumed by `opraying/design-studio` and Holt Mode-3 (`holt/runtime/native`).

## Layout

| Path | Role |
| --- | --- |
| `UiNative/` | Shared widget vocabulary, host contract, and `kit.mbt` (`@UiKitComponents` builders and explicit `kit_env`) (`native+js`, zero FFI) |
| `UiNativeSystem/` | Standalone native OS controls (`ChromeMode::System`) |
| `UiNativeReconciler/` | Bridges `UiNative` trees onto `opraying/reconciler` and `opraying/ui-host` (`native+js`) |
| `UiNativeTesting/` | Headless in-memory test facade over `HostTesting` (`native+js`) |
| `UiAppKit/`, `UiUIKit/`, `UiGtk/`, `UiAndroid/`, `UiWin32/`, `UiWinUI3/` | Native platform facades delegating to `opraying/ui-host` (`HostAppKit`..`HostWinUI3`) |
| `UiNativeDom/` | Browser DOM facade over `HostDom` (`js`) |
| `UiMotionCommon/`, `UiMotionAppKit/`, `UiMotionUIKit/`, `UiMotionDom/`, `UiMotionSampler/` | Compositor-first `MotionOps` facades delegating to `opraying/ui-host` (`HostMotion*`) |
| `examples/` | `examples/notebook`, `examples/motion_demo`, `examples/motion_web_demo`, `examples/authoring_demo`, `examples/custom_kit` |
| `scripts/` | `ui-native.sh`, `setup-env.sh`, `verify-web-motion.sh`, `record-motion-qa.sh` |
| `README.md` | Host architecture design and human introduction |

## Invariants

- **Shared core stays FFI-free**: `UiNative/`, `UiNativeSystem/`, `UiNativeReconciler/`, `UiNativeTesting/`, `UiMotionCommon/`, and `UiMotionSampler/` contain zero platform FFI and must compile/test on both `--target native` and `--target js`.
- **Platform isolation**: Each backend facade (`UiAppKit`, `UiUIKit`, `UiGtk`, `UiAndroid`, `UiWin32`, `UiWinUI3`, `UiNativeDom`) delegates to `opraying/ui-host` / `opraying/*` platform bindings — no JS engine embedding or web view fallbacks.
- **Single-process checking & loop bans**: Use `./scripts/ui-native.sh` subcommands; never loop `for p in ...; moon check "$p"` and never `rm -rf _build` blindly.
- **No machine-local paths or credentials**: Resolve tools and platform SDKs via `PATH`, `MOON_HOME`, and `scripts/setup-env.sh`.

## Forced Recipes

| # | Situation | Command (from repo root) | Forbidden substitutes |
| --- | --- | --- | --- |
| R1 | Check & test shared packages after edit | `./scripts/ui-native.sh test` | per-package `moon check` loop |
| R2 | Refresh `.mbti` interfaces | `moon info --target native` then `./scripts/ui-native.sh check` | hand-editing `pkg.generated.mbti` |
| R3 | Whole-module check | `./scripts/ui-native.sh check` | `for p in ...; moon check` |
| R4 | Unit tests (headless host + reconciler) | `./scripts/ui-native.sh test` | — |
| R5 | Platform smoke builds | `./scripts/ui-native.sh smoke-macos`, `smoke-ios`, `build-android`, `build-windows`, `build-web` | — |
| R6 | Full check + test gate (**once** at end) | `./scripts/ui-native.sh check && ./scripts/ui-native.sh test` | running full platform builds per save |
| R7 | Package check | `moon package --frozen` | — |
| R14 | Clean rebuild if needed | `moon clean && ./scripts/ui-native.sh check` | deleting `_build/` mid-loop |
| R15 | Single backend smoke | `./scripts/ui-native.sh smoke-macos` (or target backend) | rebuilding all 5 shells |

## Guardrails

- **Write-if-changed**: Pure-MoonBit source tree (no codegen emitter); keep `moon info` and `moonfmt` idempotent so warm `moon check` stays incremental.
- **Regression check**: After modifying build scripts, run `../../mbt-platforms/verify-script-ux.sh` and `../../mbt-platforms/bench-platforms.py --help`.

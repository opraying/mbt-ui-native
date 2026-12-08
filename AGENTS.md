# ui-native (`mbt-ui-native`)

Native UI hosts for `opraying/ui` (`opraying/ui-native`): one MoonBit view tree running on AppKit, UIKit, GTK, Android, Win32, Web DOM, and a headless test host — no embedded JS engine and no web view. Layout is computed by `opraying/taffy` and reconciled by `opraying/reconciler`.

## Layout

| Path | Role |
| --- | --- |
| `UiNative/` | Shared widget vocabulary and host contract (`native+js`, zero FFI) |
| `UiNativeReconciler/` | Bridges `UiNative` trees onto `opraying/reconciler` and `opraying/taffy` layout (`native+js`) |
| `UiNativeTesting/` | Headless in-memory test host (`native+js`) |
| `UiAppKit/`, `UiUIKit/`, `UiGtk/`, `UiAndroid/`, `UiWin32/` | Native platform backends (`opraying/{objc2,linux,jni,win32}`) |
| `UiNativeDom/` | Browser DOM backend (`js` over `opraying/js`) |
| `UiMotionCommon/`, `UiMotionAppKit/`, `UiMotionUIKit/`, `UiMotionDom/`, `UiMotionSampler/` | Compositor-first `MotionOps` bridges over `opraying/motion` (shared zero-FFI lowering, Core Animation on macOS/iOS, WAAPI on Web, zero-FFI `SamplerBackend` on `native+js`) |
| `examples/` | `examples/notebook`, `examples/motion_demo`, `examples/motion_web_demo` |
| `scripts/` | `ui-native.sh`, `setup-env.sh`, `verify-web-motion.sh`, `record-motion-qa.sh` |
| `DESIGN.md`, `README.md` | Host architecture design and human introduction |

## Invariants

- **Shared core stays FFI-free**: `UiNative/`, `UiNativeReconciler/`, `UiNativeTesting/`, `UiMotionCommon/`, and `UiMotionSampler/` contain zero platform FFI and must compile/test on both `--target native` and `--target js`.
- **Platform isolation**: Each backend (`UiAppKit`, `UiUIKit`, `UiGtk`, `UiAndroid`, `UiWin32`, `UiNativeDom`) owns only its host adapter and calls the corresponding `opraying/*` platform binding — no JS engine embedding or web view fallbacks.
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

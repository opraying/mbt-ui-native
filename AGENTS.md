# ui-native (`mbt-ui-native`)

Native UI hosts and semantic DSL for `opraying/ui` (`opraying/ui-native`), integrated with `opraying/ui-kit` and delegating retained tree/backend execution to `opraying/ui-host`: one MoonBit view tree running on AppKit, UIKit, GTK4, Android, Win32, WinUI 3, Web DOM, and a headless test host — consumed by `opraying/design-studio` and Holt Mode-3 (`holt/runtime/native`).

## Layout

| Path | Role |
| --- | --- |
| `UiNative/` | Shared widget vocabulary, host contract, and `kit.mbt` (`@UiKitComponents` builders and explicit `kit_env`) (`native+js`, zero FFI) |
| `UiNativeSystem/` | Standalone native OS controls (`ChromeMode::System`) |
| `UiNativeReconciler/` | Bridges `UiNative` trees onto `opraying/reconciler` and `opraying/ui-host` (`native+js`) |
| `UiNativeTesting/` | Headless in-memory test facade over `HostTesting` (`native+js`) |
| `UiAppKit/`, `UiUIKit/`, `UiGtk/`, `UiAndroid/`, `UiWinUI3/` | Native platform facades delegating to `opraying/ui-host` (`HostAppKit`..`HostWinUI3`) |
| `UiNativeDom/` | Browser DOM facade over `HostDom` (`js`) |
| `UiMotionAppKit/`, `UiMotionUIKit/`, `UiMotionDom/` | Motion facades over `opraying/ui-host` (`HostMotion*`): `motion_view` widgets (AppKit, DOM) and the UIKit re-export. Platform facades (`Ui<Platform>.mount_window(motion=true)`) attach the host driver themselves |
| `examples/` | `examples/notebook` only: this module's own cross-host showcase (AppKit, UIKit, Android, Win32, WinUI3, GTK, Web). Demos of other modules live in their own repos (`cmd/playground` modules in motion, ui-kit, o11y), never here |
| `scripts/` | `ui-native.sh`, `setup-env.sh` |
| `README.md` | Host architecture design and human introduction |

## Invariants

- **Shared core stays FFI-free**: `UiNative/`, `UiNativeSystem/`, `UiNativeReconciler/`, and `UiNativeTesting/` contain zero platform FFI and must compile/test on both `--target native` and `--target js`.
- **Platform isolation**: Each backend facade (`UiAppKit`, `UiUIKit`, `UiGtk`, `UiAndroid`, `UiWinUI3`, `UiNativeDom`) delegates to `opraying/ui-host` / `opraying/*` platform bindings — no JS engine embedding or web view fallbacks.
- **Single-process checking & loop bans**: Use `./scripts/ui-native.sh` subcommands; never loop `for p in ...; moon check "$p"` and never `rm -rf _build` blindly.
- **No machine-local paths or credentials**: Resolve tools and platform SDKs via `PATH`, `MOON_HOME`, and `scripts/setup-env.sh`.

## Forced Recipes

| # | Situation | Command (from repo root) | Forbidden substitutes |
| --- | --- | --- | --- |
| R1 | Check & test shared packages after edit | `./scripts/ui-native.sh test` | per-package `moon check` loop |
| R2 | Refresh `.mbti` interfaces | `moon info --target native` then `./scripts/ui-native.sh check` | hand-editing `pkg.generated.mbti` |
| R3 | Whole-module check | `./scripts/ui-native.sh check` | `for p in ...; moon check` |
| R4 | Unit tests (headless host + reconciler) | `./scripts/ui-native.sh test` | — |
| R5 | Platform packaging & smoke builds | `mx pack -m examples/notebook/mx.toml -t <target>` / `./scripts/ui-native.sh demo-{macos,ios,android}` | manual `bundle-app.sh` / `aapt2` / `apksigner` scripts |
| R6 | Full check + test gate (**once** at end) | `./scripts/ui-native.sh check && ./scripts/ui-native.sh test` | running full platform builds per save |
| R7 | Package check | `moon package --frozen` | — |
| R14 | Clean rebuild if needed | `moon clean && ./scripts/ui-native.sh check` | deleting `_build/` mid-loop |
| R15 | Single backend smoke | `./scripts/ui-native.sh smoke-macos` (or target backend) | rebuilding all 5 shells |

## Guardrails

- **Write-if-changed**: Pure-MoonBit source tree (no codegen emitter); keep `moon info` and `moonfmt` idempotent so warm `moon check` stays incremental.
- **Regression check**: After modifying build scripts, run `../../mbt-platforms/verify-script-ux.sh` and `../../mbt-platforms/bench-platforms.py --help`.

## Workspace & Temporary Files

- **Shared workspace**: Build/test via `source "$HOME/.cache/mbt/workspaces/core/env.sh"` (one shared `_build/` + `ccache`). Never leave in-repo `_build/`, `.mooncakes/`, or `moon.work` (`mbt-workspace ws hygiene --clean`), and keep registry pins only in `moon.mod`.
- **Temp files (`scratchpad/`)**: Put all agent temp files, logs, screenshots, and probes in `scratchpad/` (gitignored & `.moonignore`d) — never `/tmp`, `$TMPDIR`, or `$HOME`. Never commit or import it.
- **Recovery**: Missing/moved repo → re-run `mbt-workspace ws init ...`; isolated branch build → `mbt-workspace ws init --workspace-dir "$HOME/.cache/mbt/workspaces/<branch>" --override <mod>=<dir>`.

## Development & Release Workflow

- **Daily loop**: Load workspace env → edit across repos → run checks/tests → sync `pkg.generated.mbti` (`moon info`) → commit with Conventional Commits (`feat:`, `fix:`, `feat!:`/`BREAKING CHANGE:` for public API changes, `docs:`/`test:`/`chore:` for non-release changes).
- **No manual versioning**: Never bump `moon.mod` `version`, tag `v*`, or run `moon publish` manually; keep `.moonignore` / `.mbtx` prebuilds clean (`mbt-workspace ci package-audit`).
- **Milestones**: Versioning, `CHANGELOG.md`, `moon work sync` pins, `MOON_WORK=off` gating, consumer acceptance, and publishing are automated in `mbt-workspace` (`milestone plan` → `run` → `remote`; see `mbt-workspace/RELEASE_FLOW.md`).

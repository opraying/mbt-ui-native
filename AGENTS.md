# ui-native (`mbt-ui-native`)

Native OS window facades and platform motion/devtools bridges for `opraying/ui` (`opraying/ui-native`), wiring `opraying/ui-runtime` (`UiNative`, `UiNativeReconciler`, `UiNativePlugins`) onto AppKit, UIKit, GTK4, Android, WinUI 3, and Web DOM backends in `opraying/ui-host`.

## Layout

| Path | Role |
| --- | --- |
| `UiAppKit/`, `UiUIKit/`, `UiGtk/`, `UiAndroid/`, `UiWinUI3/` | Native platform facades delegating to `opraying/ui-host` (`HostAppKit`..`HostWinUI3`) |
| `UiNativeDom/` | Browser DOM facade over `HostDom` (`js`) |
| `UiMotionAppKit/`, `UiMotionUIKit/`, `UiMotionDom/` | Motion facades over `opraying/ui-host` (`HostMotion*`) |
| `UiAppKitDevtools/`, `UiNativeDevtools/` | Live inspector and devtools panel bridges (`native` / `native+js`) |
| `UiNativeDials/` | Live tuning panel (`dials_panel` component, `DialsSource` local/remote) rendering `opraying/devtools/Dials` with system controls (`native+js`) |
| `examples/` | Extracted standalone showcase `Kestrel Travel Notebook` now lives in `mbt-examples/example-notebook` (`opraying/notebook`) |
| `scripts/` | `ui-native.sh`, `setup-env.sh` |
| `README.md` | Host architecture design and human introduction |

## Invariants

- **Portable runtime lives in `opraying/ui-runtime`**: `UiNative`, `UiNativeReconciler`, `UiKitHost`, `UiKitGuest`, `UiNativePlugins`, `UiNativeTesting`, `UiNativeSsr`, and `UiNativeCaps` live in `opraying/ui-runtime` (`native+js`, zero OS FFI). Standalone OS system controls come directly from `opraying/ui-kit/UiKitSystem`.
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
| R5 | Standalone showcase packaging & smoke | See `mbt-examples/example-notebook` (`mx check`, `mx pack -t <target>`, `mx run -t <target>`) | manual `bundle-app.sh` / `aapt2` / `apksigner` scripts |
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
- **Ephemeral workspaces (exception, must expire)**: A non-core workspace is allowed ONLY for an isolated branch override, a custom member subset absent from core, or parallel-session isolation. It MUST be named with task + date (`$HOME/.cache/mbt/workspaces/<task>-<MMDD>` or `scratchpad/<task>-ws-<MMDD>`) and MUST be deleted at task end. Backstop collector: `mbt-workspace ws gc --clean` (default expiry 48h; `core` and `proofs/` are never collected). Unnamed or undated workspaces are garbage by definition.
- **Task-end cleanup contract (proof-only retention)**: A task is NOT done until cleanup runs. Delete every build workspace/directory you created (cache workspaces, trial `*-ws` dirs, in-repo `_build/`, introduced `node_modules/`/`target/`), then run `mbt-workspace ws hygiene --clean`. Retain ONLY acceptance/handoff proof under `scratchpad/proofs/<MMDD>-<task>/`: screenshots of finished pages, trimmed logs for failures/blockers, and a short report — enough for a human to verify the result and continue the work. Limits per proof dir: at most 20 files and 100 MB total (one representative screenshot per page; tail logs and redact secrets). Everything else left in `scratchpad/` becomes garbage. The final reply MUST carry a cleanup line — `Cleanup: deleted <dirs>; proofs retained at <path> (<n> files, <size>)` — no cleanup line means the task is incomplete.
- **Recovery**: Missing/moved repo → re-run `mbt-workspace ws init ...`; isolated branch build → `mbt-workspace ws init --workspace-dir "$HOME/.cache/mbt/workspaces/<branch>" --override <mod>=<dir>`.

## Development & Release Workflow

- **Daily loop**: Load workspace env → edit across repos → run checks/tests → sync `pkg.generated.mbti` (`moon info`) → commit with Conventional Commits (`feat:`, `fix:`, `feat!:`/`BREAKING CHANGE:` for public API changes, `docs:`/`test:`/`chore:` for non-release changes).
- **No manual versioning**: Never bump `moon.mod` `version`, tag `v*`, or run `moon publish` manually; keep `.moonignore` / `.mbtx` prebuilds clean (`mbt-workspace ci package-audit`).
- **Milestones**: Versioning, `CHANGELOG.md`, `moon work sync` pins, `MOON_WORK=off` gating, consumer acceptance, and publishing are automated in `mbt-workspace` (`milestone plan` → `run` → `remote`; see `mbt-workspace/RELEASE_FLOW.md`).
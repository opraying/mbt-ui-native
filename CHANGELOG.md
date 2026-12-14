# Changelog

## [Unreleased]

- Breaking: removed `UiWin32` and `examples/notebook/windows`. `UiWinUI3` is the only Windows facade; it runs on Windows 10 1809+ with the Windows App Runtime shipped next to the app. `scripts/ui-native.sh build-windows` builds `examples/notebook/winui3`.
- Breaking: removed `UiMotionCommon` and `UiMotionSampler`, pure `pub using` re-exports of `@HostMotionCommon` / `@HostMotionSampler` with no importers; use the ui-host packages. The sampler E2E over `UiNativeReconciler` now lives in `UiNativeTesting`.

## [0.14.18] - 2026-12-12

_Milestone m1: pin-update._

## [0.14.17] - 2026-12-12

_Milestone m0: pin-update._

## [0.14.16] - 2026-12-12

_Changes since `982463b9b3e3880bccbfc6863e85b911e0b8aed8`_

### Features

- feat(examples): add o11y_demo AppKit example (`12d4b05`)
- feat(UiUIKit): mount_window attaches Core Animation motion by default; adopt ui-host 0.1.55 (0.14.16) (`9391534`)
- feat(motion): add HiDPI Canvas2D UiMotionDom Face-A host, Heart Like & 6-card Vector Gallery, and AppKit switch fix (0.14.15) (`f540e37`)
- feat(ui-native): forward raw pointermove/down/up events + on_pointer_move helper (0.14.14) (`104e88f`)
- feat(ui-native): bump 0.14.11 with underline tabs, uniform inspector cards, persistent checkmark badge, and 6-rapid-click guardrails (`c747a6f`)
- feat(ui-native): expose Phase-10 cursor, pinch/Cmd-wheel zoom, and IOSurface mirror APIs (0.14.10) (`924368d`)
- feat(ui-native): bump 0.14.9 with spring velocity helpers, Tailwind keyframe motion, and frozen-clock guardrails (`6caa55f`)
- feat(ui-native): enable AppKit/DOM motion by default and polish showcase verification (0.14.8) (`f37e764`)
- feat(ui-native): bump ui-kit@0.7.25 and wire 13 Phase B typed entries (0.14.5) (`18eefcd`)
- feat(p6): wire Batch 1-3 typed UiKitAuthoring dispatch in UiKitHost and align ui-host 0.1.32 fallback tests (`8b32c91`)
- feat(ui-native): surface ui-host@0.1.28 craft audits/InputTape, Handoff/HeroFlightBox, WindowKey/FramePace (0.14.2) (`3b7eac9`)
- feat!: P4b — UiNative re-exports the UiKitComponents facade; kit_/macos_ prefixes removed (0.13.7) (`0df5b5d`)
- feat!: P2.5 — drop ambient theme; bind_theme on MountedNativeRoot; skins from UiKitSkinCore/Builtin (0.13.5) (`79afc2b`)
- feat(UiAppKit): system extended views come from HostAppKit; ui-host 0.1.20; 0.13.4 (`0f51c04`)
- feat(ui-kit-host): P2 pilots render through UiKitAuthoring; guest/native parity (`bc698df`)
- feat(ui-kit-host)!: bare component names on the guest wire; validated register_component (P2 §5.3) (`8c51626`)
- feat(ui-native): UiKitGuest ComponentHost and MountedNativeRoot::needs_flush (0.13.3) (`8bfb803`)
- feat(ui-appkit): single-channel System Switch with controlled-rejection guard (P1) (`70ccf21`)
- feat(ui-appkit): wire UiKitAuthoring Switch System binding (P1 gate ④) (`76be694`)
- feat(ui-appkit): add define_native_component + System Switch spec (P1 §5.4) (`8553d78`)
- feat(ui-native): extensible UiKitHostRegistry (50 tags + custom), zero-copy Bytes props, and UiNativeSystem dedup (0.13.0) (`d52359a`)
- feat: Wave 3.2 parity, zero-boxing anim bindings, VirtualList/a11y/keyboard fixes, and AppKit extended OS controls (0.12.13) (`391806f`)
- feat(uikit): expose Canvas/GPU/WebView/Video plugins and register_default_plugins on UiUIKit (0.12.12) (`92d01c1`)
- feat(gpu): forward UiGpu surface lifecycle callbacks over ui-host 0.1.11 (0.12.11) (`e98eb82`)
- feat(media): expose register_webview_view and register_video_view over ui-host 0.1.10 (0.12.10) (`a00b1ae`)
- feat(gpu): expose register_gpu_view and register_default_plugins (0.12.9) (`5d7b198`)
- feat(canvas): expose register_canvas_view and MountedNativeRoot::session (0.12.8) (`9f2cf42`)
- feat(reconciler): forward CustomViewSpec attach/unset_prop/run_command and HostEvent::Custom (0.12.7) (`c73b509`)
- feat(UiKitHost): implement kernel navigation containers (NavStack/NavScreen/NavTabs/NavSplit, 0.12.5) (`68bed5f`)
- feat(UiKitHost): align 33/33 UiKitSpec tags with kit:TextArea & kit:Field (0.12.3) (`019d1dd`)
- feat(ui-native): release 0.12.2 with mount_into_session and UiKitHostRegistry (`f6f768a`)
- feat(system): absorb dual-event & extended OS controls into UiNativeSystem (0.12.0) (`c4f5762`)
- feat(appkit): harden MotionHost clock, pointers, and pause (`40a10bd`)
- feat(appkit): port Holt macOS chrome, safe-area, drag region, occlusion, a11y, focus, switch sizing, rich menu, and secure field (0.10.17) (`2ea67f9`)
- feat(UiNative,UiNativeReconciler,UiAppKit): CSS text inheritance completeness and inline rich_text NSAttributedString pipeline; fabric 0.5.19, ui-kit 0.4.11 (0.10.16) (`f9c3bf4`)
- feat(UiAppKit): background-image layers (gradients, repeat tiles, blend, fixed attachment), pointer-events-none hit-test passthrough, fit_screen; tailwind 0.5.9 / fabric 0.5.18 / ui-kit 0.4.9 / objc2 0.9.3 (0.10.14) (`821fd18`)
- feat(UiNative,UiAppKit,UiNativeReconciler): text-shadow, scroll_into_view, class_lists; tailwind 0.5.8 / fabric 0.5.15 / ui-kit 0.4.8 (0.10.13) (`fa12ca2`)
- feat(UiAppKit): CSS-faithful text, box-shadow, baseline and font pipeline (0.10.6) (`aebd1e0`)
- feat(UiAppKit): render shadows, cornerCurve, outline, linear gradient, and backdrop blur (0.10.2) (`8057e01`)
- feat(motion): host UiMotion* bridges & demos in opraying/ui-native@0.9.0 (`6b3df1d`)
- feat(ui-native): upgrade to fabric@0.5.1 stack, consume ease-*/transition-layout, and wire MotionOps across all 7 backends (0.8.10) (`7e73a3f`)
- feat(UiNativeReconciler): add host-layout FLIP, matched_geometry, and presence enter for engine_layout=false (`ab32907`)
- feat(notebook): tune Apple spring curves and expand FLIP/presence/matched_geometry motions (`3c96532`)
- feat(winui3): add UiWinUI3 Fluent 2 backend, Segoe Fluent Icons, and Linux GTK4 fixes (`f6b6b8f`)
- feat(UiNative,UiNativeReconciler,UiAppKit): add MotionOps compositor delegation, with_animation, matched_geometry, and retire lifecycle (`975bf44`)
- feat(UiNative,UiAndroid): use closed-form spring in LayoutAnimationConfig::spring and query Android reduce_motion (`a19d5fa`)
- feat(ui-native): real dt_ms frame scheduling, VisualPatch incremental updates, CADisplayLink/MainLoopWaker, and dark/safe-area sync (`489dfab`)
- feat(UiNativeReconciler): add mount_root_host_layout with LayoutDriver decoupling (`bdd44b3`)
- feat(UiAppKit): add interactive custom view helpers, dispatch_event, and mount_window setup (`243459b`)
- feat(UiNativeReconciler): add CustomViewSpec set_frame/on_event and measure_content_size (`a81f2d7`)
- feat(surfaces): wire demand-driven set_tracked_states and native Hover/Focus events across all 6 backends (`ecef1de`)
- feat(surfaces): complete reset-safe apply_visuals and dual-mode chrome across all 6 backends (`36964c4`)
- feat(reconciler): track pseudo-state masks and enforce reset-safe style_pass (`7484a68`)
- feat: add notebook demo-web/ios/android flows and tighten iOS host (`f2e1714`)
- feat: integrate opraying/fabric style and system widgets (v0.7.1) (`781b526`)
- feat(apple): upgrade to opraying/objc2@0.2.0 and release 0.5.0 (`5d9ad41`)

### Bug Fixes

- fix(UiWinUI3): mount_window follows the WinUI 3 surface's dark mode (0.14.13) (`daf4db9`)
- fix(notebook): keep task checkboxes on the UiNative element layer (`90b67bb`)
- fix(ui-appkit): controlled set_checked goes through rejection guard (I1) (`14a195c`)
- fix(reconciler): preserve app dark override across repeated host appearance syncs (0.13.2) (`14a4500`)
- fix(reconciler): sync ambient UiKitRecipes design system and dark mode to UiHostSession (0.13.1) (`a376b75`)
- fix(UiAppKit): scroll container backgrounds, border-radius no longer clips children; taffy 0.3.9 / fabric 0.5.11 / ui-kit 0.4.6 (0.10.10) (`9a759c5`)
- fix(UiNativeReconciler): use max_height/max_width for Scroll when measuring under indefinite space (0.10.9) (`cf65c1d`)
- fix(UiAppKit): CSS normal line-height metrics, arm64 NSTextAlignment ABI, and taffy 0.3.7 / fabric 0.5.9 (0.10.7) (`821607e`)
- fix(UiAppKit): wrap Styled TextField in padded host and sync apply_layout insets (0.10.4) (`443d291`)
- fix(UiAppKit): disable native bezel and drawsBackground on Styled TextField/SearchField (0.10.3) (`da434d7`)
- fix(UiAppKit): clamp CALayer cornerRadius to half min-side for rounded-full pills (0.10.1) (`562ba53`)
- fix(UiUIKit): style buttons with UIButtonConfiguration (v0.9.4) (`b58d4c8`)
- fix(UiNativeDom): preserve dark-mode text color, prevent scroll flex-shrink clipping, and render symbol images (`834ad45`)
- fix(android): preserve semantic surface/radius and dark-mode text color under Styled opacity/motion classes (`0123ff5`)
- fix(gtk4): fix MenuButton overlap, dark mode contrast, and Styled transparent background override (`76bfe65`)
- fix(winui3,reconciler): preserve RowButton/FillCross align in style_pass; add DirectWrite measurement, MenuFlyout, 60fps schedule_frame, surface clear, and radius clamping in UiWinUI3 (`5a054ae`)
- fix(UiUIKit): harden pan gesture transitions, layout, and bump opraying/ui-native to 0.8.6 (`077feb1`)
- fix(ui-native): honor appearance-auto, tint AppKit NSSlider, and smooth retargeted LayoutAnimation (`234f162`)
- fix(UiAppKit): lock off-axis elasticity and content size on nested horizontal ScrollViews (`f687bae`)
- fix(ui-native): AppKit GPU CALayer transform/cover, UIKit logical image size, per-side borders/maskedCorners, alpha symmetry, and RefreshControl unbind (`bc5ffa4`)
- fix(uikit,android,gtk): complete text style reset branches and scope GTK per-node transition CSS (`9f1e346`)
- fix(reconciler,dom): honor Tailwind layout on Scroll/Popover and wire layout + frame scheduler on UiNativeDom (`86778c4`)
- fix(reconciler): fix class removal reset, unstyled child preservation, and O(N) focus-within (`1374683`)
- fix: migrate keep_alive test to Bound Children for ui@0.5.0 (`5666c21`)

### Performance & Refactors

- refactor(notebook): rebuild controls on the UiKitComponents facade + KitEnv (`3f88781`)
- refactor(UiMotionAppKit): re-export HostMotionAppKit.MotionHost and sync docs (0.14.1) (`f91f947`)
- refactor!: ui-host@0.1.23 de-shelling, 4-plugin builders, setup_session parity (0.14.0) (`7b31af6`)
- refactor(ui-kit-host)!: P4a — UiKitHostRegistry dispatches by registry lookup; split registry.mbt (0.13.6) (`73bdf3c`)
- perf(reconciler): deduplicate sync_node_listener and guard redundant set_layout_listener (`25ee2c4`)
- perf(reconciler): guard idle do_flush and avoid per-prop HostProp/flatten allocations (`d82bd56`)
- refactor: delegate core, reconciler, backends, testing, and motion onto opraying/ui-host@0.1.1 (0.11.0) (`0968e64`)
- refactor(ui-native): deduplicate motion/curves/layout/virtual-list and adopt will_unmount (0.9.1) (`c256604`)
- perf(UiWin32): use shortlex icon table, borrowed node helpers, and deduplicate edit control creation (`1982224`)
- perf(UiAndroid): use shortlex icon table, borrowed node helpers, and TextView upcast (`b7263f4`)
- perf(UiGtk): use shortlex icon/key lookup tables and borrowed node helpers (`62912c6`)
- perf(UiNativeDom): adopt mount_root_host_layout, cache el.style, deduplicate dark CSS, and use shortlex icon table (`d25bd65`)
- perf(ui-native): decouple core/json, reduce Perceus drops, and shrink AppKit/Reconciler codegen (v0.8.3) (`d0b7924`)
- refactor(UiNativeDom): split dom_surface into responsibility modules (`38b29d4`)
- refactor(UiGtk): split gtk_surface into responsibility modules (`44a783e`)
- refactor(UiAndroid): split android_surface into responsibility modules (`4e789af`)
- refactor(UiAppKit): split driver into responsibility modules (`b2a522f`)
- refactor(UiUIKit): split uikit_surface into responsibility modules (`782fc8f`)
- refactor(UiWin32): split win32_surface into responsibility modules (`7b56db1`)

### Other Changes

- chore: release 0.14.12 (core stack upgrade, checkmark flip guardrail, Web Showcase alignment) (`67c716e`)
- chore: adopt ui-host@0.1.38 and ui-kit@0.7.27 (0.14.7) (`b529518`)
- chore: adopt ui@0.6.0, ui-host@0.1.37, and ui-kit@0.7.26 (0.14.6) (`a3676f0`)
- chore(deps): pin ui-kit 0.7.23; selected-segment fill regression test (`2416a2d`)
- chore(deps): pin ui-host 0.1.36 + taffy 0.3.14; notebook filter regression test (`2808b77`)
- chore(p6): bump ui-kit 0.7.21 and migrate UiNativeTesting onto UiKitComponents (0.14.4) (`85a6a92`)
- chore(deps): bump ui-host 0.1.32 / ui-kit 0.7.18 / reactive 0.1.5 (0.14.3) (`eee2e54`)
- chore(package): keep examples/custom_kit in published archive for UiAppKit test (`d6e2858`)
- test(P5): custom kit example — namespaced acme:Rating rendered on AppKit with agent snapshot (ui-kit 0.7.13) (`0ff1380`)
- test(ui-native): add 5k-node mount and 1k-signal fanout extreme load test (`3e827f4`)
- test(fuzz): add deterministic PRNG fuzz test for UiNativeReconciler scheduling (`c7f593d`)
- chore(deps): bump ui-kit to 0.7.7 (`e9a1894`)
- chore(deps): bump ui-kit to 0.7.6 and ui to 0.5.8 (`75e8cc1`)
- chore(deps): bump ui-kit to 0.7.5 and ui to 0.5.7 (`90af54d`)
- chore(deps,nav): bump ui-host@0.1.6 and assert hidden visuals on inactive NavScreen (0.12.6) (`487ee87`)
- chore(UiKitHost): bump ui-host@0.1.5 and add bottom-up kit:Card layout test (0.12.4) (`1426d8b`)
- chore(ui-native): release 0.12.1 aligned to ui-host@0.1.3 and ui-kit@0.5.6 (`f2918b0`)
- test(testing): port UiKitReactive mount_root integration tests from holt (`efd6641`)
- chore: bump opraying/ui-kit to 0.5.5 and release 0.11.3 (`86be05b`)
- chore: bump opraying/ui-kit to 0.5.3 (`85cfde0`)
- chore(deps): bump opraying/motion to 0.3.7 and update docs for 0.11.1 (`a2e3240`)
- chore(deps): bump opraying/ui-kit to 0.5.2 (`efe1c7b`)
- chore(ui-native): v0.11.1 align dependencies to ui-host@0.1.2, ui-kit@0.5.1, reactive@0.1.4 and active_design_system() (`5beb62f`)
- docs: point fidelity_probe at ColorStudio (`d183f7d`)
- chore: remove hardcoded home-directory paths (`b962a35`)
- chore: correct repo description and ignore build output (`d7cbec3`)
- docs: align AGENTS, README, and CHANGELOG with the opraying notes (`28ad423`)
- docs: remove DESIGN.md from layout docs (`5d10bec`)
- feat,fix(UiAppKit): CABackdropLayer glass blur, slider value resync after min/max, real window hitTest click-through; ui-kit 0.4.10 (0.10.15) (`d846aab`)
- perf,feat(UiAppKit,UiNativeReconciler): static text labels, single-view pressable rows, incremental layout, dashed borders (0.10.12) (`a9172cc`)
- perf,fix(UiNative,UiNativeReconciler,UiAppKit): clickable box, targeted restyle, deferred subview attach (0.10.11) (`ad293e8`)
- ui-native: integrate opraying/ui-kit@0.4.0, scoped DesignSystemSpec, and data-state (0.10.0) (`4191811`)
- chore(deps): bump opraying/objc2 to 0.9.1 (`6937d90`)
- chore(deps): tailwind@0.5.0 + fabric@0.5.6, drop unused colors dep, re-export signature presets (`609b939`)
- chore(deps): opraying/objc2 0.8.0 (`01a0c9b`)
- chore(deps): bump opraying/colors to 0.3.5 (`c13a1cd`)
- chore(deps): lockstep pins (objc2 0.7.1, taffy 0.3.5, effect 0.9.1) (`e59b07f`)
- chore: bump deps to opraying/colors@0.3.1, tailwind@0.3.9, fabric@0.5.5, motion@0.3.6 (0.9.9) (`c880724`)
- chore: bump deps to opraying/colors@0.2.0, tailwind@0.3.8, fabric@0.5.4, motion@0.3.5 (`ffffb6e`)
- chore: opraying/objc2 0.6.2, moonfmt-clean sources + CI fmt check (v0.9.7) (`9b79493`)
- chore: opraying/objc2 0.6.0 (v0.9.6) (`841ab07`)
- chore: opraying/objc2 0.5.0 (v0.9.5) (`2f7c74a`)
- chore(deps): ui 0.5.3, reconciler 0.1.3, motion 0.3.4, objc2 0.4.0 (v0.9.3) (`71f309b`)
- polish(UiGtk,UiAndroid): align GTK4 toolbar buttons and polish Android native Light/Dark UI (`b310e3f`)
- build(android): use android-exports.map version script and preserve unstripped symbols in ui-native.sh (`7cf954a`)
- style(UiNativeDom): apply moonfmt leftover from the 0.8.2 adaptation (`9663d30`)
- chore: bump opraying/* dependencies to latest local versions (`c38ecff`)
- docs: show a real UiNativeDom.mount in the README example (`79eb944`)
- docs: drop leftover Effect UI Native name and stale version pins (`30a73ad`)
- docs: unify AGENTS.md to standard mbt-* template (`a6ed2a2`)
- docs: rewrite the README around scripts, design, and an example (`f5c562c`)

All notable changes to this project are documented here. The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## 0.14.16 - 2026-12-12

- `UiUIKit.mount_window` takes `motion~ : Bool = true` (matching `UiAppKit.mount_window`) and attaches `HostMotionUIKit.UIKitMotion` before `setup` and before the root captures `surface.host_ops()`, so Core Animation motion is on by default on iOS / iPadOS. Before this, apps that attached motion in `setup_session` ran with `host_ops().motion == None` and every `with_motion` transition snapped. Pass `motion=false` to attach a custom backend in `setup`.
- Adopt `opraying/ui-host@0.1.55` (`HostUIKit` scroll inertia and pending-scroll parity, layout insets and baselines, shadow / outline / gradient / backdrop-blur visuals, pressed chrome refresh).
- `UiUIKit` simulator tests: find the `RowButton` hit `UIButton` by class (ui-host 0.1.53 moved it above the row's children) and assert `host_ops().motion` is set after `mount_window` and unset with `motion=false`.

## 0.14.15 - 2026-12-12

- Adopt `opraying/ui-host@0.1.51` (fixing AppKit `MotionView` switch pointer/bind reset, adding Web `HostMotionDom::MotionHost` Canvas2D Face-A vector scene host with `mask_of` compositing and `[0, w] x [0, h]` local coordinates, plus peer Host fixes) and `opraying/taffy@0.3.16`.
- Expose `UiMotionDom::MotionHost`, `register_motion_controller`, `view_name`, and `UiMotionDom::motion_view` on the JS target.
- Upgrade both Native (`examples/motion_demo`) and Web (`examples/motion_web_demo`) Motion Showcase Studio to 4-scene 1-to-1 parity featuring the interactive Heart Like hero card (`@MotionExamples.like()`), fixed interactive Notifications switch, animated `animate-*` preview, and a 6-card interactive Vector Gallery (Heart, Weather, Record, Hold, SVG Map Pin Drop, Progress Ring), plus Check 5 AppKit pointer guardrails in `--verify-guardrails`.

## 0.14.13 - 2026-12-12

- `UiWinUI3.mount_window` now sets the session's dark mode: the initial theme comes from `HostWinUI3.is_dark_mode` (the OS app theme unless `dark` is passed), and `HostWinUI3.bind_window_lifecycle` keeps dark mode, reduce motion and layout in sync with OS theme, DPI and resize changes. Before this, `dark:` classes never resolved on WinUI 3 (light search field and buttons in a dark window). `dark` is now optional and defaults to the OS theme.
- `examples/notebook/winui3` follows the OS theme by default; `--dark` / `--light` force one.

## 0.14.12 - 2026-12-11

- Adopt upgraded Ring-0/Kernel core stack (`opraying/taffy@0.3.15`, `opraying/reactive@0.1.7`, `opraying/reconciler@0.1.7`, `opraying/tailwind@0.5.12`, `opraying/fabric@0.5.25`, `opraying/ui-host@0.1.46` fixing upside-down `MotionView` checkmark on AppKit flipped views).
- Align `examples/motion_web_demo` Scene 1 right-hand panel with interactive WAAPI `Notifications` spring switch and `Save` checkmark badge above compact telemetry.
- Extend `motion_demo --verify-guardrails` to verify `studio-badge` container `is_geometry_flipped == false` and capture `/tmp/motion_rec_v6_save_check.png`.

## 0.14.11 - 2026-12-11

- Adopt `opraying/ui-host@0.1.45` (rapid-click `FromPresentation` guard, persistent `bounds_mirror_layers_of` backend, `send_to_back` retiring z-order).
- Overhaul `examples/motion_demo` & `examples/motion_web_demo` Showcase UX:
  - Segmented tab & filter track with an empty `with_matched_geometry` indicator pill gliding behind stationary labels.
  - Expandable inspector cards with uniform padding/radius (`p-4 rounded-2xl`), natural Taffy height, rotating `›` chevron, and unobscured `Fade` detail exit.
  - Self-contained `save_checkmark_scene()` that pops in, draws the checkmark, and holds visible on Save (with `restart=m.saves` for repeated clicks).
- Extend `motion_demo --verify-guardrails` with a 6-rapid-click stress test verifying bounded sibling `presentation_layer` coordinates and `z_position == 0.0` on retiring detail views.

## 0.14.10 - 2026-12-11

### Changed

- Adopt `opraying/ui-host@0.1.43`: add `@UiNative.cursor(node, style, drag?)`, `pan(..., cursor?, drag_cursor?)`, `@UiNative.on_zoom(node, handler)` + `ZoomPhase`/`ZoomSource`/`ZoomGesture`, `@UiNative.gpu_surface(..., iosurface_id?, contents_gravity?)`, `UiNativeReconciler` `custom:zoom_enabled` listener sync, and `@UiAppKit.{AppKitIOSurfacePublisher, AppKitIOSurfaceFrame, lookup_iosurface, present_iosurface_id_on_layer, import_iosurface_as_mtl_texture, publish_metal_texture_iosurface}`.

## 0.14.9 - 2026-12-11

### Changed

- Adopt `opraying/fabric@0.5.24`, `opraying/ui-host@0.1.42`, and `opraying/ui-kit@0.7.28` (closed-form `@MotionCore.Spring::motion`, 0-tick enforcement, scroll-aware `matched_geometry` / `presentation_frame_of`, `sync_keyframe_animation` for Tailwind `animate-*`, UIKit/Sampler/DOM backend parity).
- Re-export `spring_velocity_for_delta` and `anim_spring_with_velocity` in `UiNative/animation.mbt`.
- Add `--verify-guardrails` to `examples/motion_demo` verifying mid-flight interruption/retargeting continuity, Slow-Mo `set_speed(0.5)`, `reduce_motion`, and frozen-clock native `animate-spin`/`animate-pulse` pixel diffs.

## 0.14.8 - 2026-12-11

### Changed

- Adopt `opraying/ui-host@0.1.40` (`matched_geometry` root-space coordinate fix, synchronized `AppKitSurface::bounds_mirror_layers_of` FLIP animations, receding retiring `zPosition`, immediate `TestId` clearing & parent-destroy child finalization on retire, `should_recycle` non-empty children guard, retiring `PointerEvents::None_`, and imperative `UiHostSession::{presentation_frame_of, animate_frame_imperative}`).
- Enable `AppKitMotion` / `DomMotion` by default (`motion~ : Bool = true`) in `UiAppKit::mount_window` and `UiNativeDom::mount`.
- Polish `examples/motion_demo` (scene root keys, animated `swatches`/`toasts` layout wrappers, contrast & backdrop fixes, window-close termination delegate, `demo-motion` / `demo-motion-web` commands) and add automated spatial + `@HostTesting.diff_rgba_frames` pixel QA in `record_showcase`.

## 0.14.7 - 2026-12-11

### Changed

- Align `opraying/ui-host@0.1.38` (`Custom` view `mark_dirty` layout cache parity fix) and `opraying/ui-kit@0.7.27`.

## 0.14.6

- **Adopt `opraying/ui@0.6.0`, `opraying/ui-host@0.1.37`, and `opraying/ui-kit@0.7.26` (Phase C/D alignment)**:
  - Align downstream dependencies onto the Phase C `UiHost` performance release (`0.1.37`), Phase D `ui@0.6.0` (`O(N)` render query sync and in-place `UiDom` listener diffing), and decoupled `ui-kit@0.7.26`.

## 0.14.5

- **Adopt `opraying/ui@0.5.9`, `opraying/ui-kit@0.7.25`, `opraying/reactive@0.1.6`, and `opraying/fabric@0.5.23` (Phase B)**:
  - Wire the 13 newly typed `UiKitAuthoring` entries (`Card`, `AspectRatioBox`, `Popover`, `Tooltip`, `Checkbox`, `RadioGroup`, `TextArea`, `ToggleGroup`, `Pagination`, `Combobox`, `CommandPalette`, `DataTable`, `TreeView`) in `UiKitHost/typed_host.mbt`.

## 0.14.4

- **Adopt `opraying/ui-kit@0.7.21` (`P6b` ratchet shrink)**:
  - Update `UiNativeTesting/kit_reactive_test.mbt` onto `UiKitComponents` facade entries (`with_kit_ctx`, `kit_env_share`) while keeping `lazy_grid[T]` as the generic `UiKitReactive` exception.

## 0.14.3

- **Wire P6a Batch 1–3 typed `UiKitAuthoring` entries into `UiKitHost`**:
  - Handle all 19 typed registry components in `UiKitHost/typed_host.mbt`, `render.mbt`, `registry.mbt`, and `UiNative/kit.mbt` (`supported_tags()` = 78, `supported_actions()` = 30 canonical actions).
  - Align `UiNativeTesting/system_controls_test.mbt` fallback container assertions with `opraying/ui-host@0.1.32`.

## 0.14.2

- **Adopt `opraying/ui-host@0.1.28`, `opraying/ui-kit@0.7.15`, and `opraying/taffy@0.3.12`**:
  - `UiNativeTesting` re-exports `@HostTesting` craft audits (`assert_ui_craft`, `light_audit`, `scroll_faults`, `unseen_press_faults`, `unnamed_press_faults`, `assert_layout_cache_parity`, `layout_cache_parity_diffs`) and deterministic `InputTape` (`InputStep`) via `pub using`.
  - `UiMotionCommon` re-exports `Handoff`, `HandPart`, `HeroThumb`, `HeroFlightBox`, `CornerRadii4`, `fit_media_rect`, and `hero_flight` from `@HostMotionCommon` via `pub using`.
  - `UiNative/tokens.mbt` re-exports `WindowKey`, `WindowSlotTable`, `FramePace`, `FrameLateGate`, and `frame_pace_*` from `@UiHostCore` via `pub using`.

## 0.14.1

- **De-shell `UiMotionAppKit` onto `HostMotionAppKit::MotionHost`**:
  - Removed `UiMotionAppKit/host.mbt` (now implemented in `opraying/ui-host/HostMotionAppKit`); `UiMotionAppKit` re-exports `MotionHost`, `view_name`, and `register_motion_controller` via `pub using @HostMotionAppKit`, keeping `motion_view` as the `@Ui.ViewNode` builder in `UiMotionAppKit/motionview.mbt`.
  - Updated dependency pins to `opraying/ui-host@0.1.24` and `opraying/ui-kit@0.7.14`.
  - Cleaned stale `UiKitRecipes` / ambient-theme references from `README.md` and `AGENTS.md`.

## 0.14.0

Local-registry 0.14.0 combines full `opraying/ui-host@0.1.23` de-shelling with the Component Authoring batch (0.13.5–0.13.7) below.

### Breaking (`ui-host@0.1.23` De-shelling)
- **Direct `@UiHostCore` types in `UiNative` & `UiNativeReconciler`**:
  - `UiNative.DeviceHub` is now a `pub type` alias for `@UiHostCore.HostDeviceHub` (no `.raw()`/`from_raw()`; `DeviceChange` and `HostDeviceHub` are re-exported in `UiNative/tokens.mbt`). The 11 `@Ui.SubItem` subscriptions (`appearance_sub`, `dimensions_sub`, `linking_sub`, `keyboard_sub`, `accessibility_sub`, `window_active_sub`, `design_system_sub`, `direction_sub`, `safe_area_sub`, `back_handler_sub`, `app_state_sub`) are now top-level `@UiNative.*_sub(hub, ...)` functions.
  - `UiNativeReconciler` removes mirrored `HostOps`, `NativeProp`, `CustomViewSpec` structs/enums and `to_host_*`/`from_host_*` converters; `HostOps`, `NativeProp`, `CustomViewSpec`, `NativeEvent`, `MotionOps`, and `HostPropValue` are direct `@UiHostCore` re-exports/aliases. `mount_root` and `mount_root_host_layout` accept `setup_session?`.
- **De-shelled Platform & Motion Facades**:
  - `UiAppKit`, `UiUIKit`, `UiGtk`, `UiAndroid`, `UiWin32`, `UiWinUI3`, `UiNativeDom`, `UiNativeTesting`, `UiMotionAppKit`, `UiMotionUIKit`, and `UiMotionDom` now re-export `@Host*` / `@HostMotion*` types and plugin functions directly via `pub using` instead of `priv raw` wrapper structs.
  - `UiAppKit` extension helpers (`define_native_component`, `register_switch_system`, `authoring_switch_system_env`, `register_system_extended_views`) and `UiAndroid.mount_activity` are package-level functions taking the surface directly.
  - `UiUIKit`, `UiGtk`, `UiAndroid`, `UiWin32`, and `UiWinUI3` mount helpers now accept `setup_session?` consistently with `UiAppKit`, `UiNativeDom`, and `UiNativeTesting`.

### Added
- `UiNative`: typed declarative builders (`canvas_view`, `gpu_surface`, `webview`, `video`) and `UiCanvas.DrawBatchBuilder` / `UiGpu.GpuPixelFormat` / `UiVideo.{VideoFit, VideoPlaybackState}` re-exports in `UiNative/plugins.mbt`.
- Depends on `opraying/ui-host@0.1.23`, `opraying/objc2@0.9.6`, and `opraying/ui-kit@0.7.13`.

### Added (P5, ui-kit 0.7.13)
- `examples/custom_kit/acme`: a third-party namespaced component (`acme:Rating`) defined with `define_bag_component` (own action interpreter) and registered on top of the built-in catalog using only the public ui-kit API; `UiAppKit` test renders it on a headless AppKit session next to a built-in `Badge`, with its agent snapshot visible and `set_value` driving `on_change`.

### Changed (P4b, 0.13.7, ui-kit 0.7.12)
- **Breaking:** `UiNative` re-exports the component facade `opraying/ui-kit/UiKitComponents` (prefix-free thin functions taking `h`; theme/binding from `KitEnv`) instead of the stateless `UiKit` functions. The `kit_button` / `kit_input` / `kit_slider` / `kit_progress` / `kit_switch` / `kit_checkbox` / `kit_popover` / `kit_menu` wrappers are removed: use `@UiKitComponents.button` / `input` / `slider` / `progress` / `switch` / `checkbox` / `popover` / `menu` (names taken by the OS-native builders here). The workbench shells `split_view` / `sidebar_shell` / `toast_region` stay.
- **Breaking:** `UiNativeSystem` follows UiKitSystem's prefix removal (`push_button`, `glass_button`, `toolbar_button`, `inline_button`, `pop_up_button`, `progress_indicator`, `vstack` / `hstack` / `label` / …; `macos_switch` / `macos_checkbox` / `macos_slider` / `macos_segmented` / `macos_search_field` removed).
- `scripts/check-prefixes.sh` (in `ci.sh`) fails on any `kit_` / `macos_` public function.

### Changed (P4a/P4c, 0.13.6, ui-kit 0.7.11)
- `UiKitHostRegistry` renders by registry lookup: custom handlers, the typed pilots (`Button`/`Switch`/`Dialog`), then the `UiKitComponents` / `UiKitWidgets` registry entry for the tag (prop-bag entries shared with the MoonBit-native path). The 37-arm render match and `widgets.mbt` are gone; `registry.mbt` is split into `registry` / `context` / `props` / `render` / `nav`.
- Component commands go through `@UiKitAuthoring.bag_command` (the same interpreter as agent actions); navigation commands stay host-structural. Every guest instance now registers an agent snapshot in the registry `KitEnv`.
- `UiKitHostRegistry::supported_tags()` is the catalog registry's names (new `host_catalog_registry()`); the default registry env holds all 50 entries. `UiKitHost` no longer imports `opraying/ui-kit/UiKit`.

### Breaking (Component Authoring batch → 0.14)
- Depends on `opraying/ui-host@0.1.22`: `UiGuest` routes every non-`ui:` tag to the component host, and `UiKitGuest` mounts bare component names (`Button`), not `kit:Button`.
- `UiKitHost` wire tags are bare component names (`Button`, `Dialog`, …); the `kit:` prefix is gone with no alias. `create("kit:Button")` fails with `UnknownTag` and a hint.
- `UiKitHostRegistry::register_component` returns `Result[Unit, @UiKitAuthoring.RegisterError]`: built-in bare names may be overridden, third-party components must be `<ns>:<Name>`; bare non-built-in names and `kit:` are `InvalidName`.
- **Skin contract (P2.5, ui-kit 0.7.10): no ambient theme.** `UiNative` no longer re-exports `UiKitRecipes` (`KitPreset`, `kit_design_system*`, `with_kit_parts`, `active_*` / `set_active_*` / `reset_active_theme`, `active_part_class`); it re-exports `UiKitSkinCore` (`Skin`, `SkinPalette`, `SemanticPalette`, `part_class`, `default_skin`, `default_design`, `resolve_palette`, `with_base_parts`). Builtin skins come from `opraying/ui-kit/UiKitSkinBuiltin` (`shadcn()`, `find_skin(name)`, …). `kit_*` styled wrappers default to the Default base skin.
- `UiNativeReconciler` no longer watches an ambient design system / dark flag. Bind the theme explicitly: `root.bind_theme(design=fn() { env.design() }, dark=fn() { env.dark.get() })` (any reactive getters; re-binding replaces, `dispose` releases). `UiNativeReconciler` no longer depends on ui-kit.
- `UiKitHost`: un-themed instances use the registry `KitEnv` skin (Default unless `set_kit_env_before_mount`); a guest `design` prop names a builtin skin (`find_skin`). `AppKitSurface::authoring_switch_system_env(skin?)` takes a `Skin` (was `design?`).

### Added
- `UiKitHost`: the P2 pilots `Button`, `Switch`, `Dialog` render through the `UiKitAuthoring` registry (same implementation as the MoonBit-native path; guest `checked` / `open` props drive controlled Signals). `kit_env()` / `set_kit_env_before_mount` expose the shared authoring env; parity test asserts identical native trees and agent snapshots across the two paths. Guest-only extras `class` / `trailing` no longer apply to these three.
- `UiAppKit`: headless test for the System `Button` (real `NSButton`, click + agent `press` on one channel) and Presence-driven `Dialog`.
- `UiAppKit`: `define_native_component` and the System `Switch` binding for `UiKitAuthoring` (P1).

## 0.13.4

- `UiAppKit`: the 6 system extended views (`text_area`, `radio`, `stepper`, `date_picker`, `color_well`, `glass_view`) moved to `opraying/ui-host` `HostAppKit.register_system_views`, which every `HostAppKit.AppKitSurface` now registers; Hermes guests get them too. `UiAppKit.AppKitSurface::register_system_extended_views` stays as a thin wrapper that copies the specs onto a session.
- Perf: `UiNativeReconciler` guards idle `do_flush`, avoids per-prop `HostProp`/flatten allocations, deduplicates `sync_node_listener` and skips redundant `set_layout_listener`.
- Tests: deterministic fuzz test for reconciler scheduling; 5k-node mount and 1k-signal fanout load test.
- Depends on `opraying/ui-host@0.1.20`.

## 0.13.3

- New `UiKitGuest` package: `KitComponentHost`, the `opraying/ui-host/UiGuest` `ComponentHost` over `UiKitHostRegistry`, so guest engines mount `kit:*` tags without their own adapter. Command arguments arrive as `HostArg`; scalars are passed to the registry as strings and bytes are rejected with `BadArgs` instead of being dropped.
- `MountedNativeRoot::needs_flush`: whether a render is due. A host-scheduled flush is now a no-op when an explicit `flush` already ran, so hosts that flush per frame no longer render twice.
- Depends on `opraying/ui-host@0.1.18` and `opraying/host-value@0.1.0`.

## 0.11.0

- Version currently recorded in `moon.mod`. Earlier changes are in the git history.


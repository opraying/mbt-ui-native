# Changelog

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
# Changelog

All notable changes to this project are documented here. The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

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

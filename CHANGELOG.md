# Changelog

All notable changes to this project are documented here. The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Breaking (Component Authoring batch → 0.14)
- `UiKitHost` wire tags are bare component names (`Button`, `Dialog`, …); the `kit:` prefix is gone with no alias. `create("kit:Button")` fails with `UnknownTag` and a hint.
- `UiKitHostRegistry::register_component` returns `Result[Unit, @UiKitAuthoring.RegisterError]`: built-in bare names may be overridden, third-party components must be `<ns>:<Name>`; bare non-built-in names and `kit:` are `InvalidName`.

### Added
- `UiAppKit`: `define_native_component` and the System `Switch` binding for `UiKitAuthoring` (P1).

## 0.11.0

- Version currently recorded in `moon.mod`. Earlier changes are in the git history.

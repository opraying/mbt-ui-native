#!/usr/bin/env bash
# P4b gate (Component Authoring Spec §8): the kit_/macos_ function prefixes
# are retired; components come from the prefix-free UiKitComponents facade
# (re-exported by UiNative), system elements from UiNativeSystem.
# kit_env* are KitEnv accessors, not components.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
hits="$(grep -HE '^pub fn(\[[^]]*\])? (kit_|macos_)|::(kit_|macos_)' */pkg.generated.mbti | grep -vE '::kit_env|\bkit_env' || true)"
if [[ -n "$hits" ]]; then
  echo "check-prefixes: retired kit_/macos_ public functions:" >&2
  echo "$hits" | sed 's/^/  /' >&2
  exit 1
fi
echo "check-prefixes: ok"

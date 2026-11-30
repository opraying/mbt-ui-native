#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=setup-env.sh
source "${REPO_ROOT}/scripts/setup-env.sh"

cd "${REPO_ROOT}"

usage() {
  cat <<'EOF'
Usage: ./scripts/ui-native.sh <command> [args...]

Commands:
  check                           Type-check native (macOS) and js targets with --deny-warn
  test                            Run debug + release tests on both native (macOS) and js targets
  smoke-macos [--screenshot PNG] [--screenshot-dark PNG]  Build release macOS notebook binary and run real-NSWindow smoke test
  demo-macos                      Build and launch interactive macOS Kestrel Travel Notebook window
  build-web                       Build release JS bundle into dist/notebook-web.js
  verify-isolation                Verify zero JavaScriptCore linkage & clean sibling repos
EOF
}

cmd_check() {
  echo "==> [check] native (MBT_TARGET=macos)"
  MBT_TARGET=macos moon check --deny-warn --target native
  echo "==> [check] js (MBT_TARGET=js)"
  MBT_TARGET=js moon check --deny-warn --target js
  echo "ui-native check: PASS"
}

cmd_test() {
  local native_pkgs=(
    UiNative
    UiNativeReconciler
    UiNativeTesting
    examples/notebook/app
  )
  local native_target="macos"
  if [[ "$(uname -s)" == "Darwin" ]]; then
    native_pkgs+=(UiAppKit)
    native_target="macos"
  else
    native_pkgs+=(UiGtk)
    native_target="linux"
  fi
  echo "==> [test] native debug (MBT_TARGET=${native_target})"
  MBT_TARGET="${native_target}" moon test --target native "${native_pkgs[@]}"
  echo "==> [test] native release (MBT_TARGET=${native_target})"
  MBT_TARGET="${native_target}" moon test --target native --release "${native_pkgs[@]}"
  echo "==> [test] js debug (MBT_TARGET=js)"
  MBT_TARGET=js moon test --target js
  echo "==> [test] js release (MBT_TARGET=js)"
  MBT_TARGET=js moon test --target js --release
  echo "ui-native test: PASS"
}

macos_release_bin() {
  echo "${REPO_ROOT}/_build/native/release/build/examples/notebook/macos/macos.exe"
}

cmd_build_macos_release() {
  echo "==> [build-macos] release (MBT_TARGET=macos)"
  MBT_TARGET=macos moon build --target native --release examples/notebook/macos
}

cmd_smoke_macos() {
  cmd_build_macos_release
  local bin
  bin="$(macos_release_bin)"
  if [[ ! -x "${bin}" ]]; then
    echo "ERROR: expected macOS release binary at ${bin}" >&2
    exit 1
  fi
  echo "==> [smoke-macos] running ${bin} --smoke-test $*"
  "${bin}" --smoke-test "$@"
}

cmd_demo_macos() {
  cmd_build_macos_release
  local bin
  bin="$(macos_release_bin)"
  exec "${bin}" "$@"
}

cmd_build_web() {
  echo "==> [build-web] release (MBT_TARGET=js)"
  MBT_TARGET=js moon build --target js --release examples/notebook/web
  local src="${REPO_ROOT}/_build/js/release/build/examples/notebook/web/web.js"
  if [[ ! -f "${src}" ]]; then
    echo "ERROR: expected JS bundle at ${src}" >&2
    exit 1
  fi
  mkdir -p "${REPO_ROOT}/dist"
  cp "${src}" "${REPO_ROOT}/dist/notebook-web.js"
  ls -lh "${REPO_ROOT}/dist/notebook-web.js"
  echo "ui-native build-web: PASS"
}

cmd_verify_isolation() {
  local bin
  bin="$(macos_release_bin)"
  if [[ ! -x "${bin}" ]]; then
    cmd_build_macos_release
  fi
  echo "==> [verify-isolation] otool -L ${bin}"
  local otool_out
  otool_out="$(otool -L "${bin}")"
  echo "${otool_out}"
  if echo "${otool_out}" | grep -qi "JavaScriptCore"; then
    echo "ERROR: JavaScriptCore linkage detected in ${bin}!" >&2
    exit 1
  fi
  if ! echo "${otool_out}" | grep -q "AppKit.framework"; then
    echo "ERROR: AppKit.framework not linked in ${bin}!" >&2
    exit 1
  fi
  if ! echo "${otool_out}" | grep -q "Foundation.framework"; then
    echo "ERROR: Foundation.framework not linked in ${bin}!" >&2
    exit 1
  fi
  echo "==> [verify-isolation] zero JS-bridge source audit"
  if grep -rnE "objc2/JavaScriptCore|@JavaScriptCore|JSContext|JSValue" \
      "${REPO_ROOT}/UiNative" \
      "${REPO_ROOT}/UiNativeReconciler" \
      "${REPO_ROOT}/UiNativeTesting" \
      "${REPO_ROOT}/UiAppKit" \
      "${REPO_ROOT}/UiGtk" \
      "${REPO_ROOT}/UiNativeDom" \
      "${REPO_ROOT}/examples" \
      "${REPO_ROOT}/moon.mod" 2>/dev/null; then
    echo "ERROR: JavaScriptCore/JSContext/JSValue import or symbol found in source!" >&2
    exit 1
  fi
  echo "==> [verify-isolation] checking upstream dependency repos"
  local dirty=0
  for dep in mbt-ui mbt-reactive mbt-objc2 mbt-linux mbt-js mbt-effect-ui; do
    local d="/Users/kee/Workspace/github/${dep}"
    [[ ! -d "${d}/.git" ]] && continue
    local st
    st="$(git -C "${d}" status --short)"
    if [[ -n "${st}" ]]; then
      echo "DIRTY UPSTREAM REPO: ${d}" >&2
      echo "${st}" >&2
      dirty=1
    fi
  done
  if [[ "${dirty}" -ne 0 ]]; then
    exit 1
  fi
  echo "==> [verify-isolation] sibling /Users/kee/Workspace/github/mbt-* summary"
  for d in /Users/kee/Workspace/github/mbt-*; do
    [[ "${d}" == "${REPO_ROOT}" ]] && continue
    [[ ! -d "${d}/.git" ]] && continue
    local cnt
    cnt="$(git -C "${d}" status --short | wc -l | tr -d ' ')"
    if [[ "${cnt}" -gt 0 ]]; then
      echo "  [note] pre-existing uncommitted files (${cnt}): ${d}"
    fi
  done
  # v0.1.0 was legitimately released to the local registry in an earlier wave;
  # the isolation invariant is that v0.2.0 (this working tree) is NOT published.
  local archive_dir="/Users/kee/Workspace/mbt-platforms/local-registry/data/archives/user/opraying/ui-native"
  if [[ -d "${archive_dir}" ]] && compgen -G "${archive_dir}/0.2.*" > /dev/null; then
    echo "ERROR: unexpected v0.2.x ui-native archive in local-registry!" >&2
    exit 1
  fi
  echo "ui-native verify-isolation: PASS"
}

case "${1:-}" in
  check)
    shift
    cmd_check "$@"
    ;;
  test)
    shift
    cmd_test "$@"
    ;;
  smoke-macos)
    shift
    cmd_smoke_macos "$@"
    ;;
  demo-macos)
    shift
    cmd_demo_macos "$@"
    ;;
  build-web)
    shift
    cmd_build_web "$@"
    ;;
  verify-isolation)
    shift
    cmd_verify_isolation "$@"
    ;;
  *)
    usage
    exit 1
    ;;
esac

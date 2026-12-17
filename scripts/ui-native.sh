#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=setup-env.sh
source "${REPO_ROOT}/scripts/setup-env.sh"

cd "${REPO_ROOT}"

NOTEBOOK_DIR="${REPO_ROOT}/../../mbt-platforms/mbt-examples/example-notebook"
NOTEBOOK_MANIFEST="${NOTEBOOK_DIR}/mx.jsonc"

resolve_mx() {
  if [[ -n "${MX_BIN:-}" && -x "${MX_BIN}" ]]; then
    echo "${MX_BIN}"
  elif command -v mx >/dev/null 2>&1; then
    command -v mx
  elif [[ -x "${HOME}/.local/bin/mx" ]]; then
    echo "${HOME}/.local/bin/mx"
  else
    echo "ERROR: mx CLI not found on PATH (or ~/.local/bin/mx). Install mx from opraying/mbt-xtool." >&2
    exit 1
  fi
}

usage() {
  cat <<'EOF'
Usage: ./scripts/ui-native.sh <command> [args...]

Commands:
  check                           Type-check native (macOS), ios-sim (UiUIKit), and js targets with --deny-warn
  test                            Run debug + release tests on native (including UiUIKit/UiAndroid/UiWinUI3) and js targets
  smoke-macos [--screenshot PNG] [--screenshot-dark PNG]  Build release macOS notebook binary and run real-NSWindow smoke test
  smoke-ios [--screenshot PNG] [--screenshot-dark PNG]    Build & run UiUIKit tests + iOS notebook smoke inside booted iOS Simulator
  build-android                   Cross-compile mbt-platforms/mbt-examples/example-notebook cmd/Android via Android NDK into arm64-v8a .so
  build-windows                   Cross-compile mbt-platforms/mbt-examples/example-notebook cmd/Windows into Windows PE32+ executable
  demo-macos                      Build and launch interactive macOS Kestrel Travel Notebook window
  demo-web [--port PORT]          Build Web bundle and serve interactive Kestrel Travel Notebook locally
  demo-ios [--udid UDID]          Build, bundle, install, and launch iOS/iPadOS Kestrel Travel Notebook in Simulator
  demo-android [--avd AVD]        Build .so, pack debug APK, boot emulator if needed, and launch on Android
  build-web                       Build release JS bundle into dist/notebook-web.js
  verify-isolation                Verify zero JavaScriptCore linkage across all 6 backends & clean upstream repos
EOF
}

cmd_check() {
  echo "==> [check] native (MBT_TARGET=macos)"
  MBT_TARGET=macos moon check --deny-warn --target native
  if [[ "$(uname -s)" == "Darwin" ]]; then
    local apple_cc="${APPLE_CC:-${REPO_ROOT}/../mbt-objc2/scripts/apple-cc/cc}"
    echo "==> [check] ios-sim (OBJC2_TARGET=ios-sim MBT_TARGET=ios-sim UiUIKit UiMotionUIKit)"
    if [[ -x "${apple_cc}" ]]; then
      MOON_CC="${apple_cc}" OBJC2_TARGET=ios-sim MBT_TARGET=ios-sim \
        moon check --deny-warn --target native UiUIKit UiMotionUIKit --target-dir "${REPO_ROOT}/_build/ios-sim"
    else
      OBJC2_TARGET=ios-sim MBT_TARGET=ios-sim \
        moon check --deny-warn --target native UiUIKit UiMotionUIKit --target-dir "${REPO_ROOT}/_build/ios-sim"
    fi
  fi
  echo "==> [check] js (MBT_TARGET=js)"
  MBT_TARGET=js moon check --deny-warn --target js
  echo "ui-native check: PASS"
}

cmd_test() {
  local native_pkgs=(
    UiUIKit
    UiAndroid
    UiWinUI3
  )
  local native_target="macos"
  if [[ "$(uname -s)" == "Darwin" ]]; then
    native_pkgs+=(UiAppKit UiMotionAppKit UiMotionUIKit)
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
  echo "${NOTEBOOK_DIR}/_build/native/release/build/cmd/Macos/Macos.exe"
}

cmd_build_macos_release() {
  echo "==> [build-macos] release (MBT_TARGET=macos)"
  (cd "${NOTEBOOK_DIR}" && MBT_TARGET=macos moon build --target native --release cmd/Macos)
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

cmd_smoke_ios() {
  local light_png="/tmp/ui-native-ios-light.png"
  local dark_png="/tmp/ui-native-ios-dark.png"
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --screenshot)
        light_png="${2:?missing path for --screenshot}"
        shift 2
        ;;
      --screenshot-dark)
        dark_png="${2:?missing path for --screenshot-dark}"
        shift 2
        ;;
      *)
        echo "ERROR: unknown smoke-ios argument: $1" >&2
        exit 1
        ;;
    esac
  done

  local apple_cc="${APPLE_CC:-${REPO_ROOT}/../mbt-objc2/scripts/apple-cc/cc}"
  if [[ ! -x "${apple_cc}" ]]; then
    echo "ERROR: missing apple-cc wrapper at ${apple_cc}" >&2
    exit 1
  fi

  local sim_udid="${OBJC2_SIM_UDID:-}"
  if [[ -z "${sim_udid}" ]]; then
    sim_udid="$(xcrun simctl list devices booted -j | python3 -c 'import json,sys; d=json.load(sys.stdin)["devices"]; print(next(x["udid"] for k,v in d.items() if "SimRuntime.iOS-" in k for x in v if x.get("state")=="Booted"))')"
  fi
  if [[ -z "${sim_udid}" ]]; then
    echo "ERROR: no booted iOS Simulator found (boot one or set OBJC2_SIM_UDID)" >&2
    exit 1
  fi

  local sim_target_dir="${REPO_ROOT}/_build/ios-sim"
  echo "==> [smoke-ios] check (UDID=${sim_udid})"
  MOON_CC="${apple_cc}" OBJC2_TARGET=ios-sim MBT_TARGET=ios-sim \
    moon check --deny-warn --target native UiUIKit --target-dir "${sim_target_dir}"

  echo "==> [smoke-ios] build UiUIKit simulator tests"
  MOON_CC="${apple_cc}" OBJC2_TARGET=ios-sim MBT_TARGET=ios-sim \
    moon test --build-only -p opraying/ui-native/UiUIKit --target native --target-dir "${sim_target_dir}"

  echo "==> [smoke-ios] build mbt-platforms/mbt-examples/example-notebook cmd/Ios"
  (
    cd "${NOTEBOOK_DIR}"
    MOON_CC="${apple_cc}" OBJC2_TARGET=ios-sim MBT_TARGET=ios-sim \
      moon build --target native cmd/Ios --target-dir "${sim_target_dir}"
  )

  echo "==> [smoke-ios] running UiUIKit live simulator tests"
  xcrun simctl spawn "${sim_udid}" \
    "${sim_target_dir}/native/debug/test/UiUIKit/UiUIKit.blackbox_test.exe" "uikit_test.mbt:0-4"

  mkdir -p "$(dirname "${light_png}")" "$(dirname "${dark_png}")"
  echo "==> [smoke-ios] running mbt-platforms/mbt-examples/example-notebook cmd/Ios --smoke-test"
  xcrun simctl spawn "${sim_udid}" \
    "${sim_target_dir}/native/debug/build/opraying/notebook/cmd/Ios/Ios.exe" \
    --smoke-test --screenshot "${light_png}" --screenshot-dark "${dark_png}"

  for png in "${light_png}" "${dark_png}"; do
    if [[ ! -s "${png}" ]]; then
      echo "ERROR: expected non-empty Retina PNG at ${png}" >&2
      exit 1
    fi
    file "${png}"
  done
  echo "ui-native smoke-ios: PASS"
}

cmd_build_android() {
  local mx_bin
  mx_bin="$(resolve_mx)"
  local target="${ANDROID_TARGET:-android-arm64}"
  echo "==> [build-android] mx pack -t ${target} --release"
  "${mx_bin}" pack -C "${REPO_ROOT}" -m "${NOTEBOOK_MANIFEST}" -t "${target}" --release "$@"
  echo "ui-native build-android: PASS"
}

cmd_build_windows() {
  local mx_bin
  mx_bin="$(resolve_mx)"
  local arch="${WIN32_ARCH:-x86_64}"
  local target="windows-x86_64"
  if [[ "${arch}" == "arm64" || "${arch}" == "aarch64" ]]; then
    target="windows-arm64"
  fi
  echo "==> [build-windows] mx build -t ${target} --release"
  "${mx_bin}" build -C "${REPO_ROOT}" -m "${NOTEBOOK_MANIFEST}" -t "${target}" --release "$@"
  echo "ui-native build-windows: PASS"
}

cmd_demo_macos() {
  local mx_bin
  mx_bin="$(resolve_mx)"
  exec "${mx_bin}" run -C "${REPO_ROOT}" -m "${NOTEBOOK_MANIFEST}" -t macos-arm64 --release -- "$@"
}

cmd_demo_web() {
  local port="18765"
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --port)
        port="${2:?missing value for --port}"
        shift 2
        ;;
      *)
        echo "ERROR: unknown demo-web argument: $1" >&2
        exit 1
        ;;
    esac
  done
  cmd_build_web
  echo "==> [demo-web] serving http://127.0.0.1:${port}/cmd/Web/"
  exec python3 -m http.server "${port}" --bind 127.0.0.1 --directory "${NOTEBOOK_DIR}"
}

cmd_demo_ios() {
  local sim_udid="${OBJC2_SIM_UDID:-}"
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --udid)
        sim_udid="${2:?missing value for --udid}"
        shift 2
        ;;
      *)
        echo "ERROR: unknown demo-ios argument: $1" >&2
        exit 1
        ;;
    esac
  done

  if [[ -n "${sim_udid}" ]]; then
    xcrun simctl boot "${sim_udid}" 2>/dev/null || true
    xcrun simctl bootstatus "${sim_udid}" -b
  fi

  local mx_bin
  mx_bin="$(resolve_mx)"
  local args=(-C "${REPO_ROOT}" -m "${NOTEBOOK_MANIFEST}" -t ios-sim-arm64 --release)
  if [[ -n "${sim_udid}" ]]; then
    args+=(-d "${sim_udid}")
  fi
  echo "==> [demo-ios] mx run ${args[*]}"
  exec "${mx_bin}" run "${args[@]}"
}

cmd_demo_android() {
  local serial="${ANDROID_SERIAL:-}"
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --avd)
        shift 2
        ;;
      -d|--device|--serial)
        serial="${2:?missing value for $1}"
        shift 2
        ;;
      *)
        echo "ERROR: unknown demo-android argument: $1" >&2
        exit 1
        ;;
    esac
  done

  local mx_bin
  mx_bin="$(resolve_mx)"
  local args=(-C "${REPO_ROOT}" -m "${NOTEBOOK_MANIFEST}" -t android-arm64 --release)
  if [[ -n "${serial}" ]]; then
    args+=(-d "${serial}")
  fi
  echo "==> [demo-android] mx run ${args[*]}"
  exec "${mx_bin}" run "${args[@]}"
}

cmd_build_web() {
  echo "==> [build-web] release (MBT_TARGET=js)"
  (cd "${NOTEBOOK_DIR}" && MBT_TARGET=js moon build --target js --release cmd/Web)
  local src="${NOTEBOOK_DIR}/_build/js/release/build/cmd/Web/Web.js"
  if [[ ! -f "${src}" ]]; then
    echo "ERROR: expected JS bundle at ${src}" >&2
    exit 1
  fi
  mkdir -p "${NOTEBOOK_DIR}/dist"
  cp "${src}" "${NOTEBOOK_DIR}/dist/notebook-web.js"
  ls -lh "${NOTEBOOK_DIR}/dist/notebook-web.js"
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
  echo "==> [verify-isolation] zero JS-bridge source audit (all 6 backends)"
  if grep -rnE "objc2/JavaScriptCore|@JavaScriptCore|JSContext|JSValue" \
      "${REPO_ROOT}/UiNative" \
      "${REPO_ROOT}/UiNativeReconciler" \
      "${REPO_ROOT}/UiNativeTesting" \
      "${REPO_ROOT}/UiAppKit" \
      "${REPO_ROOT}/UiUIKit" \
      "${REPO_ROOT}/UiGtk" \
      "${REPO_ROOT}/UiAndroid" \
      "${REPO_ROOT}/UiWinUI3" \
      "${REPO_ROOT}/UiNativeDom" \
      "${REPO_ROOT}/UiMotionAppKit" \
      "${REPO_ROOT}/UiMotionUIKit" \
      "${REPO_ROOT}/UiMotionDom" \
      "${REPO_ROOT}/examples" \
      "${REPO_ROOT}/moon.mod" 2>/dev/null; then
    echo "ERROR: JavaScriptCore/JSContext/JSValue import or symbol found in source!" >&2
    exit 1
  fi
  echo "==> [verify-isolation] checking upstream dependency repos"
  local dirty=0
  for dep in mbt-ui mbt-reactive mbt-reconciler mbt-taffy mbt-objc2 mbt-linux mbt-jni mbt-win32 mbt-js; do
    local d="${REPO_ROOT}/../${dep}"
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
  echo "==> [verify-isolation] sibling mbt-* summary"
  for d in "${REPO_ROOT}/.."/mbt-*; do
    [[ "${d}" == "${REPO_ROOT}" ]] && continue
    [[ ! -d "${d}/.git" ]] && continue
    local cnt
    cnt="$(git -C "${d}" status --short | wc -l | tr -d ' ')"
    if [[ "${cnt}" -gt 0 ]]; then
      echo "  [note] pre-existing uncommitted files (${cnt}): ${d}"
    fi
  done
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
  smoke-ios)
    shift
    cmd_smoke_ios "$@"
    ;;
  build-android)
    shift
    cmd_build_android "$@"
    ;;
  build-windows)
    shift
    cmd_build_windows "$@"
    ;;
  demo-macos)
    shift
    cmd_demo_macos "$@"
    ;;
  demo-web)
    shift
    cmd_demo_web "$@"
    ;;
  demo-ios)
    shift
    cmd_demo_ios "$@"
    ;;
  demo-android)
    shift
    cmd_demo_android "$@"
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

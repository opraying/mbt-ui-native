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
  check                           Type-check native (macOS), ios-sim (UiUIKit), and js targets with --deny-warn
  test                            Run debug + release tests on native (including UiUIKit/UiAndroid/UiWin32) and js targets
  smoke-macos [--screenshot PNG] [--screenshot-dark PNG]  Build release macOS notebook binary and run real-NSWindow smoke test
  smoke-ios [--screenshot PNG] [--screenshot-dark PNG]    Build & run UiUIKit tests + iOS notebook smoke inside booted iOS Simulator
  build-android                   Cross-compile examples/notebook/android via Android NDK into arm64-v8a .so
  build-windows                   Cross-compile examples/notebook/windows into Windows PE32+ executable
  demo-macos                      Build and launch interactive macOS Kestrel Travel Notebook window
  build-web                       Build release JS bundle into dist/notebook-web.js
  verify-isolation                Verify zero JavaScriptCore linkage across all 6 backends & clean upstream repos
EOF
}

cmd_check() {
  echo "==> [check] native (MBT_TARGET=macos)"
  MBT_TARGET=macos moon check --deny-warn --target native
  if [[ "$(uname -s)" == "Darwin" ]]; then
    local apple_cc="${APPLE_CC:-${REPO_ROOT}/../mbt-objc2/scripts/apple-cc/cc}"
    echo "==> [check] ios-sim (OBJC2_TARGET=ios-sim MBT_TARGET=ios-sim UiUIKit examples/notebook/ios)"
    if [[ -x "${apple_cc}" ]]; then
      MOON_CC="${apple_cc}" OBJC2_TARGET=ios-sim MBT_TARGET=ios-sim \
        moon check --deny-warn --target native UiUIKit examples/notebook/ios --target-dir "${REPO_ROOT}/_build/ios-sim"
    else
      OBJC2_TARGET=ios-sim MBT_TARGET=ios-sim \
        moon check --deny-warn --target native UiUIKit examples/notebook/ios --target-dir "${REPO_ROOT}/_build/ios-sim"
    fi
  fi
  echo "==> [check] js (MBT_TARGET=js)"
  MBT_TARGET=js moon check --deny-warn --target js
  echo "ui-native check: PASS"
}

cmd_test() {
  local native_pkgs=(
    UiNative
    UiNativeReconciler
    UiNativeTesting
    UiUIKit
    UiAndroid
    UiWin32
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
    moon check --deny-warn --target native UiUIKit examples/notebook/ios --target-dir "${sim_target_dir}"

  echo "==> [smoke-ios] build UiUIKit simulator tests"
  MOON_CC="${apple_cc}" OBJC2_TARGET=ios-sim MBT_TARGET=ios-sim \
    moon test --build-only -p opraying/ui-native/UiUIKit --target native --target-dir "${sim_target_dir}"

  echo "==> [smoke-ios] build examples/notebook/ios"
  MOON_CC="${apple_cc}" OBJC2_TARGET=ios-sim MBT_TARGET=ios-sim \
    moon build --target native examples/notebook/ios --target-dir "${sim_target_dir}"

  echo "==> [smoke-ios] running UiUIKit live simulator tests"
  xcrun simctl spawn "${sim_udid}" \
    "${sim_target_dir}/native/debug/test/UiUIKit/UiUIKit.blackbox_test.exe" "uikit_test.mbt:0-2"

  mkdir -p "$(dirname "${light_png}")" "$(dirname "${dark_png}")"
  echo "==> [smoke-ios] running examples/notebook/ios --smoke-test"
  xcrun simctl spawn "${sim_udid}" \
    "${sim_target_dir}/native/debug/build/examples/notebook/ios/ios.exe" \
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
  local jni_cc_dir="${JNI_CC_DIR:-${REPO_ROOT}/../mbt-jni/scripts/android-cc}"
  local android_ndk_root="${ANDROID_NDK_HOME:-/nix/store/cvby0lklrw4h7h3bwr0xx1x3y9imchkg-android-sdk-ndk-29.0.14206865/libexec/android-sdk/ndk/29.0.14206865}"
  local android_sdk_root="${ANDROID_HOME:-$(dirname "$(dirname "${android_ndk_root}")")}"
  local java_bin
  java_bin="$(readlink -f "$(command -v java)")"
  local java_root="${JAVA_HOME:-$(dirname "$(dirname "${java_bin}")")}"
  local abi="${ANDROID_ABI:-arm64-v8a}"
  local min_api="${ANDROID_MIN_API:-28}"
  local ndk_target_dir="${REPO_ROOT}/_build/android-ndk"

  mkdir -p "${ndk_target_dir}"
  cat > "${ndk_target_dir}/android-env.sh" <<EOF
export ANDROID_HOME="${android_sdk_root}"
export ANDROID_NDK_HOME="${android_ndk_root}"
export JAVA_HOME="${java_root}"
EOF

  echo "==> [build-android] release (${abi}, API ${min_api})"
  MBT_TARGET=android \
    JNI_TARGET=android \
    ANDROID_ABI="${abi}" \
    ANDROID_MIN_API="${min_api}" \
    JNI_ANDROID_ENV="${ndk_target_dir}/android-env.sh" \
    MOON_CC="${jni_cc_dir}/cc" \
    MOON_AR="${jni_cc_dir}/ar" \
    moon build --target native --release examples/notebook/android --target-dir "${ndk_target_dir}"

  local archive="${ndk_target_dir}/native/release/build/examples/notebook/android/android.a"
  local so_out="${ndk_target_dir}/libmbt_notebook.${abi}.so"
  if [[ ! -f "${archive}" ]]; then
    echo "ERROR: expected Android static archive at ${archive}" >&2
    exit 1
  fi

  echo "==> [build-android] linking ${so_out}"
  ANDROID_ABI="${abi}" \
    ANDROID_MIN_API="${min_api}" \
    JNI_ANDROID_ENV="${ndk_target_dir}/android-env.sh" \
    "${jni_cc_dir}/cc" -shared -o "${so_out}" \
    -Wl,--whole-archive "${archive}" -Wl,--no-whole-archive \
    -Wl,--wrap=moonbit_panic -Wl,--export-dynamic -llog -lm -ldl

  local file_out
  file_out="$(file "${so_out}")"
  echo "${file_out}"
  if ! echo "${file_out}" | grep -q "ELF 64-bit LSB shared object"; then
    echo "ERROR: unexpected Android shared library format: ${file_out}" >&2
    exit 1
  fi
  ls -lh "${archive}" "${so_out}"
  echo "ui-native build-android: PASS"
}

cmd_build_windows() {
  local win32_cc_dir="${WIN32_CC_DIR:-${REPO_ROOT}/../mbt-win32/scripts/win32-cc}"
  local arch="${WIN32_ARCH:-x86_64}"
  local win_target_dir="${REPO_ROOT}/_build/win32-cross"

  if [[ ! -x "${win32_cc_dir}/cc" ]]; then
    echo "ERROR: missing win32-cc wrapper at ${win32_cc_dir}/cc" >&2
    exit 1
  fi

  echo "==> [build-windows] release (PE32+ ${arch})"
  MBT_TARGET=windows \
    WIN32_LINK_GNU=1 \
    WIN32_ARCH="${arch}" \
    MOON_CC="${win32_cc_dir}/cc" \
    MOON_AR="${win32_cc_dir}/ar" \
    moon build --target native --release examples/notebook/windows --target-dir "${win_target_dir}"

  local exe_out="${win_target_dir}/native/release/build/examples/notebook/windows/windows.exe"
  if [[ ! -f "${exe_out}" ]]; then
    echo "ERROR: expected Windows executable at ${exe_out}" >&2
    exit 1
  fi
  local file_out
  file_out="$(file "${exe_out}")"
  echo "${file_out}"
  if ! echo "${file_out}" | grep -q "PE32+ executable"; then
    echo "ERROR: unexpected Windows binary format: ${file_out}" >&2
    exit 1
  fi
  ls -lh "${exe_out}"
  echo "ui-native build-windows: PASS"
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
  echo "==> [verify-isolation] zero JS-bridge source audit (all 6 backends)"
  if grep -rnE "objc2/JavaScriptCore|@JavaScriptCore|JSContext|JSValue" \
      "${REPO_ROOT}/UiNative" \
      "${REPO_ROOT}/UiNativeReconciler" \
      "${REPO_ROOT}/UiNativeTesting" \
      "${REPO_ROOT}/UiAppKit" \
      "${REPO_ROOT}/UiUIKit" \
      "${REPO_ROOT}/UiGtk" \
      "${REPO_ROOT}/UiAndroid" \
      "${REPO_ROOT}/UiWin32" \
      "${REPO_ROOT}/UiNativeDom" \
      "${REPO_ROOT}/examples" \
      "${REPO_ROOT}/moon.mod" 2>/dev/null; then
    echo "ERROR: JavaScriptCore/JSContext/JSValue import or symbol found in source!" >&2
    exit 1
  fi
  echo "==> [verify-isolation] checking upstream dependency repos"
  local dirty=0
  for dep in mbt-ui mbt-reactive mbt-reconciler mbt-taffy mbt-objc2 mbt-linux mbt-jni mbt-win32 mbt-js; do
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

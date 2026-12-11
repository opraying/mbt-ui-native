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
  demo-motion                     Build and launch interactive macOS Motion Showcase Studio (--live)
  demo-motion-web [--port PORT]   Build Web WAAPI bundle and serve Motion Showcase locally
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
    echo "==> [check] ios-sim (OBJC2_TARGET=ios-sim MBT_TARGET=ios-sim UiUIKit UiMotionUIKit examples/notebook/ios)"
    if [[ -x "${apple_cc}" ]]; then
      MOON_CC="${apple_cc}" OBJC2_TARGET=ios-sim MBT_TARGET=ios-sim \
        moon check --deny-warn --target native UiUIKit UiMotionUIKit examples/notebook/ios --target-dir "${REPO_ROOT}/_build/ios-sim"
    else
      OBJC2_TARGET=ios-sim MBT_TARGET=ios-sim \
        moon check --deny-warn --target native UiUIKit UiMotionUIKit examples/notebook/ios --target-dir "${REPO_ROOT}/_build/ios-sim"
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
    UiKitHost
    UiKitGuest
    UiMotionCommon
    UiMotionSampler
    UiUIKit
    UiAndroid
    UiWin32
    examples/notebook/app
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
    "${sim_target_dir}/native/debug/test/UiUIKit/UiUIKit.blackbox_test.exe" "uikit_test.mbt:0-4"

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
  local exports_map="${jni_cc_dir}/../android-exports.map"
  local export_flags=("-Wl,--export-dynamic")
  if [[ -f "${exports_map}" ]]; then
    export_flags=("-Wl,--version-script=${exports_map}")
  fi
  ANDROID_ABI="${abi}" \
    ANDROID_MIN_API="${min_api}" \
    JNI_ANDROID_ENV="${ndk_target_dir}/android-env.sh" \
    "${jni_cc_dir}/cc" -shared -o "${so_out}" \
    -Wl,--whole-archive "${archive}" -Wl,--no-whole-archive \
    -Wl,--wrap=moonbit_panic "${export_flags[@]}" -Wl,--no-undefined -llog -landroid -lm -ldl

  local unstripped_out="${ndk_target_dir}/libmbt_notebook.${abi}.unstripped.so"
  cp "${so_out}" "${unstripped_out}"
  if [[ "${JNI_STRIP:-1}" == "1" ]]; then
    local strip_bin=""
    if [[ -n "${ANDROID_NDK_PREBUILT:-}" && -x "${ANDROID_NDK_PREBUILT}/bin/llvm-strip" ]]; then
      strip_bin="${ANDROID_NDK_PREBUILT}/bin/llvm-strip"
    else
      # shellcheck disable=SC1090
      strip_bin="$(source "${ndk_target_dir}/android-env.sh" >/dev/null 2>&1 && echo "${ANDROID_NDK_PREBUILT:-}/bin/llvm-strip")"
    fi
    if [[ -n "${strip_bin}" && -x "${strip_bin}" ]]; then
      "${strip_bin}" --strip-unneeded "${so_out}"
    fi
  fi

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

cmd_demo_motion() {
  local mode="${1:---live}"
  echo "==> [demo-motion] building examples/motion_demo (MBT_TARGET=macos)"
  MBT_TARGET=macos moon build --target native examples/motion_demo
  exec "${REPO_ROOT}/_build/native/debug/build/examples/motion_demo/motion_demo.exe" "${mode}"
}

cmd_demo_motion_web() {
  local port="18766"
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --port)
        port="${2:?missing value for --port}"
        shift 2
        ;;
      *)
        echo "ERROR: unknown demo-motion-web argument: $1" >&2
        exit 1
        ;;
    esac
  done
  echo "==> [demo-motion-web] building examples/motion_web_demo (MBT_TARGET=js)"
  MBT_TARGET=js moon build --target js --release examples/motion_web_demo
  local out_dir="${REPO_ROOT}/_build/motion-web-demo"
  mkdir -p "${out_dir}"
  cp "${REPO_ROOT}/_build/js/release/build/examples/motion_web_demo/motion_web_demo.js" "${out_dir}/motion-web-demo.js"
  cp "${REPO_ROOT}/examples/motion_web_demo/index.html" "${out_dir}/index.html"
  echo "==> [demo-motion-web] serving http://127.0.0.1:${port}/"
  exec python3 -m http.server "${port}" --bind 127.0.0.1 --directory "${out_dir}"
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
  echo "==> [demo-web] serving http://127.0.0.1:${port}/examples/notebook/web/"
  exec python3 -m http.server "${port}" --bind 127.0.0.1 --directory "${REPO_ROOT}"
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

  local apple_cc="${APPLE_CC:-${REPO_ROOT}/../mbt-objc2/scripts/apple-cc/cc}"
  local bundle_sh="${REPO_ROOT}/../mbt-objc2/scripts/bundle-app.sh"
  if [[ ! -x "${apple_cc}" ]]; then
    echo "ERROR: missing apple-cc wrapper at ${apple_cc}" >&2
    exit 1
  fi
  if [[ ! -x "${bundle_sh}" ]]; then
    echo "ERROR: missing bundle-app.sh at ${bundle_sh}" >&2
    exit 1
  fi

  if [[ -n "${sim_udid}" ]]; then
    xcrun simctl boot "${sim_udid}" 2>/dev/null || true
    xcrun simctl bootstatus "${sim_udid}" -b
  else
    sim_udid="$(xcrun simctl list devices booted -j | python3 -c 'import json,sys; d=json.load(sys.stdin)["devices"]; print(next(x["udid"] for k,v in d.items() if "SimRuntime.iOS-" in k for x in v if x.get("state")=="Booted"))')"
  fi
  if [[ -z "${sim_udid}" ]]; then
    echo "ERROR: no booted iOS/iPadOS Simulator found (pass --udid or boot one)" >&2
    exit 1
  fi

  local sim_target_dir="${REPO_ROOT}/_build/ios-sim"
  local ios_bin="${sim_target_dir}/native/release/build/examples/notebook/ios/ios.exe"
  local app_bundle="${sim_target_dir}/KestrelNotebook.app"
  local bundle_id="dev.opraying.uinative.notebook"

  echo "==> [demo-ios] building release examples/notebook/ios (UDID=${sim_udid})"
  MOON_CC="${apple_cc}" OBJC2_TARGET=ios-sim MBT_TARGET=ios-sim \
    moon build --target native --release examples/notebook/ios --target-dir "${sim_target_dir}"

  echo "==> [demo-ios] bundling ${app_bundle}"
  "${bundle_sh}" --bin "${ios_bin}" -t ios-sim -o "${app_bundle}" \
    --name "Kestrel Notebook" --bundle-id "${bundle_id}"

  python3 - "${app_bundle}/Info.plist" <<'PY'
import plistlib, sys
p = sys.argv[1]
with open(p, "rb") as f:
    data = plistlib.load(f)
data["UIApplicationSceneManifest"] = {
    "UIApplicationSupportsMultipleScenes": False,
    "UISceneConfigurations": {
        "UIWindowSceneSessionRoleApplication": [
            {
                "UISceneConfigurationName": "Default Configuration",
                "UISceneDelegateClassName": "NotebookIOSSceneDelegate",
            }
        ]
    },
}
with open(p, "wb") as f:
    plistlib.dump(data, f, fmt=plistlib.FMT_XML, sort_keys=True)
PY
  plutil -lint -s "${app_bundle}/Info.plist"
  codesign --force --sign - "${app_bundle}"

  local dev_dir
  dev_dir="$(xcode-select -p 2>/dev/null || echo /Applications/Xcode.app/Contents/Developer)"
  local xcode_contents
  xcode_contents="$(dirname "${dev_dir}")"
  if [[ -d "${dev_dir}/Applications/Simulator.app" ]]; then
    open "${dev_dir}/Applications/Simulator.app" || true
  elif [[ -d "${xcode_contents}/Applications/DeviceHub.app" ]]; then
    open "${xcode_contents}/Applications/DeviceHub.app" || true
  else
    open -a Simulator 2>/dev/null || true
  fi
  xcrun simctl terminate "${sim_udid}" "${bundle_id}" 2>/dev/null || true
  echo "==> [demo-ios] installing and launching ${bundle_id} on ${sim_udid}"
  xcrun simctl install "${sim_udid}" "${app_bundle}"
  xcrun simctl launch "${sim_udid}" "${bundle_id}"
}

cmd_demo_android() {
  local avd="${ANDROID_AVD:-LabPlay35}"
  while [[ $# -gt 0 ]]; do
    case "$1" in
      --avd)
        avd="${2:?missing value for --avd}"
        shift 2
        ;;
      *)
        echo "ERROR: unknown demo-android argument: $1" >&2
        exit 1
        ;;
    esac
  done

  cmd_build_android

  local abi="${ANDROID_ABI:-arm64-v8a}"
  local min_api="${ANDROID_MIN_API:-28}"
  local ndk_target_dir="${REPO_ROOT}/_build/android-ndk"
  local so_out="${ndk_target_dir}/libmbt_notebook.${abi}.so"
  local apk_out="${ndk_target_dir}/notebook-debug.apk"
  local jni_env_script="${JNI_ANDROID_ENV:-}"
  if [[ -f "${jni_env_script}" ]]; then
    # shellcheck disable=SC1090
    source "${jni_env_script}"
  fi
  local android_home="${ANDROID_HOME:-/opt/homebrew/share/android-commandlinetools}"
  local build_tools="${ANDROID_BUILD_TOOLS:-${android_home}/build-tools/35.0.0}"
  local android_jar="${ANDROID_JAR:-${android_home}/platforms/android-35/android.jar}"
  local adb_bin="${android_home}/platform-tools/adb"
  local emulator_bin="${android_home}/emulator/emulator"
  local javac_bin
  javac_bin="$(readlink -f "$(command -v javac)")"
  local java_home="${JAVA_HOME:-$(dirname "$(dirname "${javac_bin}")")}"

  local mooncake_jni="${REPO_ROOT}/.mooncakes/opraying/jni"
  local jni_repo="${REPO_ROOT}/../mbt-jni"
  local host_dir="${ndk_target_dir}/host-classes"
  rm -rf "${host_dir}"
  mkdir -p "${host_dir}/stubs"

  local stubs=""
  for spec in "${mooncake_jni}"/generated/stubs/*.stub; do
    [[ -f "${spec}" ]] || continue
    case "$(basename "${spec}")" in
      Androidx*|ComGoogle*) continue ;;
    esac
    stubs="${stubs:+${stubs} }${spec}"
  done

  echo "==> [demo-android] generating MbtActivity & stub classes (JNI_STUB_LOAD_LIB=0)"
  (
    cd "${jni_repo}"
    env -u MOON_CC -u MOON_AR -u JNI_TARGET \
      JNI_HOST_DIR="${host_dir}" JNI_LIB_NAME="mbt_notebook" JNI_STUB_LOAD_LIB=0 JNI_STUBS="${stubs}" \
      moon run --target native JniHostGen
  )

  local work_dir="${ndk_target_dir}/apk-work"
  rm -rf "${work_dir}"
  mkdir -p "${work_dir}/classes" "${work_dir}/lib/${abi}"

  echo "==> [demo-android] packing ${apk_out}"
  "${build_tools}/aapt2" link -o "${work_dir}/unsigned.apk" \
    --manifest "${REPO_ROOT}/examples/notebook/android/AndroidManifest.xml" \
    -I "${android_jar}" --min-sdk-version "${min_api}" --target-sdk-version 35

  "${java_home}/bin/javac" --release 17 -classpath "${android_jar}" -nowarn \
    -d "${work_dir}/classes" "${mooncake_jni}"/JniRuntime/java/mbt/runtime/*.java

  local class_files=()
  while IFS= read -r cf; do
    class_files+=("${cf}")
  done < <(find "${work_dir}/classes" "${host_dir}" -name '*.class' | sort)

  "${build_tools}/d8" --lib "${android_jar}" --min-api "${min_api}" \
    --output "${work_dir}" "${class_files[@]}"

  (
    cd "${work_dir}"
    zip -q -j unsigned.apk classes*.dex
    cp "${so_out}" "lib/${abi}/libmbt_notebook.so"
    zip -q -0 unsigned.apk "lib/${abi}/libmbt_notebook.so"
  )

  "${build_tools}/zipalign" -f -P 16 4 "${work_dir}/unsigned.apk" "${work_dir}/aligned.apk"
  local ks="${ndk_target_dir}/debug.keystore"
  if [[ ! -f "${ks}" ]]; then
    "${java_home}/bin/keytool" -genkeypair -keystore "${ks}" -storepass android \
      -alias androiddebugkey -keypass android -keyalg RSA -keysize 2048 \
      -validity 10000 -dname "CN=ui-native"
  fi
  "${build_tools}/apksigner" sign --ks "${ks}" --ks-pass pass:android \
    --key-pass pass:android --out "${apk_out}" "${work_dir}/aligned.apk"

  local serial
  serial="$("${adb_bin}" devices | awk 'NR>1 && $2=="device" {print $1; exit}')"
  if [[ -z "${serial}" ]]; then
    echo "==> [demo-android] booting emulator AVD ${avd}"
    nohup "${emulator_bin}" -avd "${avd}" >"${ndk_target_dir}/emulator.log" 2>&1 </dev/null &
    "${adb_bin}" wait-for-device
    local tries=0
    while [[ "$("${adb_bin}" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" != "1" ]]; do
      tries=$((tries + 1))
      if [[ "${tries}" -ge 90 ]]; then
        echo "ERROR: Android emulator ${avd} did not finish booting within 90s" >&2
        exit 1
      fi
      sleep 1
    done
    serial="$("${adb_bin}" devices | awk 'NR>1 && $2=="device" {print $1; exit}')"
  fi

  echo "==> [demo-android] installing and launching on ${serial}"
  "${adb_bin}" -s "${serial}" install -r "${apk_out}"
  "${adb_bin}" -s "${serial}" shell am start -W -n dev.opraying.uinative.notebook/mbt.runtime.MbtActivity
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
      "${REPO_ROOT}/UiMotionCommon" \
      "${REPO_ROOT}/UiMotionAppKit" \
      "${REPO_ROOT}/UiMotionUIKit" \
      "${REPO_ROOT}/UiMotionDom" \
      "${REPO_ROOT}/UiMotionSampler" \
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
  demo-motion)
    shift
    cmd_demo_motion "$@"
    ;;
  demo-motion-web)
    shift
    cmd_demo_motion_web "$@"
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

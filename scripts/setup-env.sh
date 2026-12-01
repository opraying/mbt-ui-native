#!/usr/bin/env bash
# Isolated MoonBit toolchain & local-registry environment for opraying/ui-native.
# Usage: source scripts/setup-env.sh

SETUP_REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export PATH="${HOME}/.moon/bin:${PATH}"
unset MOON_REGISTRY_API MOONCAKES_REGISTRY

if [[ -z "${MOON_HOME:-}" ]]; then
  export MOON_HOME="${SETUP_REPO_ROOT}/_cache/moon-home"
  mkdir -p "${MOON_HOME}"
  cat > "${MOON_HOME}/config.json" <<'EOF'
{"api":"http://127.0.0.1:18421","download":"http://127.0.0.1:18421","index":"http://127.0.0.1:18421/git/index","symbols":"http://127.0.0.1:18421/symbols.zip"}
EOF
  rm -f "${MOON_HOME}/credentials.json"
fi

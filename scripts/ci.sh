#!/usr/bin/env bash
# Standard CI entry point for opraying/ui-native.
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${REPO_ROOT}"

./scripts/check-fmt.sh
./scripts/check-prefixes.sh
./scripts/ui-native.sh check
./scripts/ui-native.sh test
echo "ci: ok"

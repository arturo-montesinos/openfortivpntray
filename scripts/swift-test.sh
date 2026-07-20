#!/usr/bin/env bash
# Runs `swift test`, transparently adding the swift-testing framework search paths when the
# active developer dir is the Command Line Tools (which do not expose Testing.framework on the
# default runtime path). With full Xcode installed, plain `swift test` is used. Extra arguments
# are forwarded to `swift test`.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT}"

DEVELOPER_DIR="$(xcode-select -p 2>/dev/null || true)"
TESTING_FW="${DEVELOPER_DIR}/Library/Developer/Frameworks"
TESTING_INTEROP="${DEVELOPER_DIR}/Library/Developer/usr/lib"

FLAGS=()
if [[ "${DEVELOPER_DIR}" == *CommandLineTools* && -d "${TESTING_FW}/Testing.framework" ]]; then
	FLAGS=(
		-Xswiftc -F -Xswiftc "${TESTING_FW}"
		-Xlinker -F -Xlinker "${TESTING_FW}"
		-Xlinker -rpath -Xlinker "${TESTING_FW}"
		-Xlinker -rpath -Xlinker "${TESTING_INTEROP}"
	)
fi

exec swift test "${FLAGS[@]}" "$@"

#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="OpenFortiVPNTray"
APP_DIR="${ROOT}/${APP_NAME}.app"
CONTENTS="${APP_DIR}/Contents"
MACOS="${CONTENTS}/MacOS"
EXECUTABLE="${MACOS}/${APP_NAME}"

cd "${ROOT}"
swift build -c release

rm -rf "${APP_DIR}"
mkdir -p "${MACOS}"
cp "${ROOT}/.build/release/${APP_NAME}" "${EXECUTABLE}"
cp "${ROOT}/Support/Info.plist" "${CONTENTS}/Info.plist"
chmod +x "${EXECUTABLE}"

if command -v codesign >/dev/null 2>&1; then
	codesign --force --deep --sign - "${APP_DIR}" || true
fi

echo "Built: ${APP_DIR}"

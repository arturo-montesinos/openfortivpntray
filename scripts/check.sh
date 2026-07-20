#!/usr/bin/env bash
# Local quality gate. Runs formatting, static checks, tests, and a release build.
# Never touches the live VPN (no ipvpn-connect / ipvpn-disconnect invocation).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT}"

FORMAT_MODE="lint"
if [[ "${1:-}" == "--fix" ]]; then
	FORMAT_MODE="fix"
fi

step() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }

step "swift-format (${FORMAT_MODE})"
if command -v swift-format >/dev/null 2>&1; then
	FORMAT_BIN=(swift-format)
elif xcrun --find swift-format >/dev/null 2>&1; then
	FORMAT_BIN=(xcrun swift-format)
else
	echo "swift-format not found; install via Xcode toolchain or 'brew install swift-format'." >&2
	exit 1
fi

if [[ "${FORMAT_MODE}" == "fix" ]]; then
	find Sources Tests -name '*.swift' -type f -print0 \
		| xargs -0 "${FORMAT_BIN[@]}" format --parallel --in-place --configuration .swift-format
else
	find Sources Tests -name '*.swift' -type f -print0 \
		| xargs -0 "${FORMAT_BIN[@]}" lint --parallel --strict --configuration .swift-format
fi

step "shell syntax (bash -n)"
while IFS= read -r script; do
	echo "  checking ${script}"
	bash -n "${script}"
done < <(find scripts -type f \( -name '*.sh' -o -name 'ipvpn-*' \))

step "Info.plist validation (plutil)"
plutil -lint Support/Info.plist

step "swift test"
./scripts/swift-test.sh

step "release build"
swift build -c release

step "all checks passed"

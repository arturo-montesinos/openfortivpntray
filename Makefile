# Optional: pack the repo for offline sharing (excludes build artifacts and .git).
VERSION ?= 0.1.0
DIST = dist/openfortivpntray-$(VERSION).tar.gz

SWIFT_SOURCES := $(shell find Sources Tests -name '*.swift' -type f)

.PHONY: pack clean format lint test build check

# Format Swift sources in place.
format:
	xcrun swift-format format --parallel --in-place --configuration .swift-format $(SWIFT_SOURCES)

# Fail if Swift sources are not formatted.
lint:
	xcrun swift-format lint --parallel --strict --configuration .swift-format $(SWIFT_SOURCES)

# Run the unit test suite.
test:
	./scripts/swift-test.sh

# Release build of the executable.
build:
	swift build -c release

# Full local quality gate (format lint, shell + plist checks, tests, release build).
check:
	./scripts/check.sh

pack: clean
	mkdir -p dist
	cd .. && tar -czvf "openfortivpntray/$(DIST)" \
		--exclude '.git' \
		--exclude '.build' \
		--exclude '.swiftpm' \
		--exclude 'dist' \
		--exclude 'OpenFortiVPNTray.app' \
		--exclude 'DerivedData' \
		openfortivpntray
	@echo "Wrote $(DIST)"

clean:
	rm -rf dist

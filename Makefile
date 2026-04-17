# Optional: pack the repo for offline sharing (excludes build artifacts and .git).
VERSION ?= 0.1.0
DIST = dist/openfortivpntray-$(VERSION).tar.gz

.PHONY: pack clean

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

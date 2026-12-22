APP := src-tauri/target/release/bundle/macos/LumaClock.app

.PHONY: app run dev test test-tauri test-swift swift-app swift-run swift-diagnostics clean

## Build the Tauri release app bundle for the current platform (macOS: ad-hoc signed)
app:
	npm run tauri:build -- --bundles app
	@if [ "$$(uname)" = "Darwin" ] && command -v codesign >/dev/null 2>&1; then \
		codesign --force --deep --sign - "$(APP)" && codesign --verify --deep --strict "$(APP)"; \
	fi

## Build and launch the Tauri macOS app bundle
run: app
	open "$(APP)"

## Run the Tauri app in development mode (Vite dev server + debug binary)
dev:
	npm run tauri:dev

## Run every test suite: Tauri core tests + frontend build, then the Swift unit tests (macOS)
test: test-tauri
	@if command -v swift >/dev/null 2>&1; then $(MAKE) -C swift test; else echo "Swift toolchain not found; skipping Swift unit tests"; fi

## Run the Rust core unit tests and the frontend type-check/build
test-tauri:
	cargo test --manifest-path crates/lumaclock-core/Cargo.toml
	npm run build

## Run the Swift unit tests
test-swift:
	$(MAKE) -C swift test

## Build the native Swift macOS app bundle (swift/dist/LumaClock.app, ad-hoc signed)
swift-app:
	$(MAKE) -C swift app

## Build and launch the native Swift macOS app
swift-run:
	$(MAKE) -C swift run

## Run the Swift runtime diagnostics (102 checks)
swift-diagnostics:
	$(MAKE) -C swift diagnostics

## Remove frontend, Rust and Swift build artifacts
clean:
	rm -rf dist-ui src-tauri/target
	$(MAKE) -C swift clean

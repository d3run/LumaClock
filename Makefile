APP := src-tauri/target/release/bundle/macos/LumaClock.app

.PHONY: app run dev build test clean

## Build the release app bundle for the current platform (macOS: ad-hoc signed)
app:
	npm run tauri:build -- --bundles app
	@if [ "$$(uname)" = "Darwin" ] && command -v codesign >/dev/null 2>&1; then \
		codesign --force --deep --sign - "$(APP)" && codesign --verify --deep --strict "$(APP)"; \
	fi

## Build and launch the macOS app bundle
run: app
	open "$(APP)"

## Run the app in development mode (Vite dev server + debug binary)
dev:
	npm run tauri:dev

## Run the Rust core unit tests and the frontend type-check/build
test:
	cargo test --manifest-path crates/lumaclock-core/Cargo.toml
	npm run build

## Remove frontend and Rust build artifacts
clean:
	rm -rf dist-ui src-tauri/target

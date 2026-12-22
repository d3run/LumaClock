APP_NAME := LumaClock
APP := dist/$(APP_NAME).app

.PHONY: app run test diagnostics render icon clean

## Build dist/LumaClock.app (release, ad-hoc signed)
app:
	./scripts/build_app.sh

## Build and launch the app
run: app
	open "$(APP)"

## Run the unit test suite
test:
	swift test --disable-sandbox

## Run the 101 runtime diagnostics (window flags, hover cursors, resizing, positions, saved styles, persistence, i18n, brand, performance)
diagnostics: app
	"$(APP)/Contents/MacOS/$(APP_NAME)" --diagnostics

## Regenerate documentation screenshots into docs/screenshots
render: app
	./scripts/render_screenshots.sh

## Regenerate Resources/AppIcon.icns from the app's brand-mark renderer
icon:
	./scripts/make_icon.sh

## Remove build artifacts (keeps dist/LumaClock.app)
clean:
	swift package clean
	rm -rf .build

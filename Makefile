APP := build/StickyNotes.app

.PHONY: build app dmg run clean

build:
	swift build

app:
	bash scripts/build-app.sh

dmg: app
	bash scripts/build-dmg.sh

run: app
	open "$(APP)"

clean:
	swift package clean
	rm -rf build

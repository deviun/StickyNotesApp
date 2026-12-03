APP := build/StickyNotes.app

.PHONY: build app run clean

build:
	swift build

app:
	bash scripts/build-app.sh

run: app
	open "$(APP)"

clean:
	swift package clean
	rm -rf build

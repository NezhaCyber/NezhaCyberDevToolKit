.PHONY: build test app run version

build:
	swift build

test:
	swift test

app:
	./scripts/build-app.sh

run:
	swift run

version:
	@echo "1.0.0"

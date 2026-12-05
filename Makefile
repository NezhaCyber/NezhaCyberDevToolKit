.PHONY: build test app run xcode version icons screenshots release package

build:
	swift build

test:
	swift test

app:
	./scripts/build-app.sh

run:
	swift run

xcode:
	xcodebuild -project NezhaCyberDevToolKit.xcodeproj -scheme NezhaCyberDevToolKit -configuration Debug -derivedDataPath .build/xcode CODE_SIGNING_ALLOWED=NO build

icons:
	./scripts/generate-icons.sh

screenshots:
	./scripts/screenshots.sh

release:
	UNIVERSAL=1 ./scripts/build-app.sh

package:
	./scripts/package-release.sh

version:
	@echo "1.1.0"

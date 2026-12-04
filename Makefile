.PHONY: build test app run xcode version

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

version:
	@echo "1.0.0"

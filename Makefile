# Builds, runs and tests the app. `make` on its own lists the commands.
#
# Another Simulator:       make run DEVICE='iPhone 17'
# More xcodebuild options: make run:tests-ci XCODEBUILD_FLAGS='-resultBundlePath build/Tests.xcresult'

DEVICE ?= iPhone 18 Pro
XCODEBUILD_FLAGS ?=

# xcodebuild needs Xcode itself. If only the Command Line Tools are selected, use Xcode from Applications.
ifndef DEVELOPER_DIR
ifneq (,$(findstring CommandLineTools,$(shell xcode-select -p 2>/dev/null)))
export DEVELOPER_DIR := /Applications/Xcode.app/Contents/Developer
endif
endif

PROJECT = -project vuelo.xcodeproj -scheme vuelo
ON_DEVICE = $(PROJECT) -destination 'platform=iOS Simulator,name=$(DEVICE)' $(XCODEBUILD_FLAGS)
TEST = xcodebuild test $(ON_DEVICE)

.PHONY: help run run\:build run\:build-release run\:tests run\:tests-ci run\:e2e

help:
	@echo "make run                Build the app and open it in the Simulator"
	@echo "make run:build          Debug build for the Simulator"
	@echo "make run:build-release  Release build for the Simulator, unsigned"
	@echo "make run:tests          Unit, integration and UI tests"
	@echo "make run:tests-ci       Unit and integration tests only, for CI"
	@echo "make run:e2e            End-to-end tests on the real Appwrite project. Leaves test accounts behind"

# Xcode is asked where it put the app, since that depends on its settings.
run: run\:build
	@set -e; \
	settings=$$(xcodebuild -showBuildSettings $(ON_DEVICE) 2>/dev/null); \
	setting() { echo "$$settings" | sed -n "s/^ *$$1 = //p" | head -1; }; \
	app="$$(setting TARGET_BUILD_DIR)/$$(setting FULL_PRODUCT_NAME)"; \
	xcrun simctl boot '$(DEVICE)' 2>/dev/null || true; \
	xcrun simctl bootstatus '$(DEVICE)' >/dev/null; \
	open "$$(xcode-select -p)/../Applications/DeviceHub.app"; \
	xcrun simctl install '$(DEVICE)' "$$app"; \
	xcrun simctl launch --terminate-running-process '$(DEVICE)' "$$(setting PRODUCT_BUNDLE_IDENTIFIER)"

run\:build:
	xcodebuild build $(ON_DEVICE)

# Unsigned, so it needs no certificate, but it can't go on an iPhone or to the App Store.
run\:build-release:
	xcodebuild build $(PROJECT) -configuration Release -destination 'generic/platform=iOS Simulator' \
		CODE_SIGNING_ALLOWED=NO $(XCODEBUILD_FLAGS)

run\:tests:
	TEST_RUNNER_E2E=0 $(TEST)

run\:tests-ci:
	$(TEST) -only-testing:vueloTests -only-testing:vueloIntegrationTests

run\:e2e:
	@test -s Tests/.e2e-password || { echo "Run python3 scripts/create-e2e-password.py first"; exit 1; }
	TEST_RUNNER_E2E=1 $(TEST) -only-testing:vueloUITests/AuthE2ETests -only-testing:vueloUITests/FlightE2ETests

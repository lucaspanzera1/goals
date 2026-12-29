#!/bin/sh
# Runs every check: engine purity, engine tests on macOS (fast), then
# the full scheme (app + engine tests) on an iPhone simulator.
set -eu
cd "$(dirname "$0")/.."
DESTINATION="${DESTINATION:-platform=iOS Simulator,name=iPhone 17,OS=latest}"

./scripts/check-engine-purity.sh
swift test --package-path Packages/Engine
xcodebuild test -project Goals.xcodeproj -scheme Goals -destination "$DESTINATION" -quiet

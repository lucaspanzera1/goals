#!/bin/sh
# Fails if the pure game engine imports a UI or persistence framework.
set -eu
cd "$(dirname "$0")/.."
if grep -RInE '^\s*(@testable\s+)?import\s+(SwiftUI|SwiftData|UIKit|WidgetKit|AppIntents|Combine|CoreData)\b' Packages/Engine/Sources; then
  echo "error: Engine and Backup must stay pure Swift (Foundation only)." >&2
  exit 1
fi
echo "Engine purity: ok"

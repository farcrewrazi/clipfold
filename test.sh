#!/bin/bash
set -eu
cd "$(dirname "$0")"
mkdir -p .build
swiftc -module-cache-path .build/cache -target arm64-apple-macos13.0 -suppress-warnings Sources/Encoder.swift Tests/main.swift -o .build/test
.build/test

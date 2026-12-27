#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ $(uname -m) != arm64 || $(sw_vers -productVersion | cut -d. -f1) -lt 13 ]]; then
    echo "Run in a native Apple silicon terminal on macOS 13 or later." >&2
    exit 1
fi
if pgrep -x ClipFold >/dev/null; then
    echo "Quit ClipFold after any export finishes, then run ./install.sh again." >&2
    exit 1
fi
destination="$HOME/Applications/ClipFold.app"
if [[ -e "$destination" || -L "$destination" ]]; then
    if [[ -L "$destination" || $(plutil -extract CFBundleIdentifier raw "$destination/Contents/Info.plist") != com.farcrewrazi.ClipFold ]]; then
        echo "Another app already uses $destination." >&2
        exit 1
    fi
fi
./build.sh
mkdir -p "$HOME/Applications"
ditto dist/ClipFold.app "$destination"
codesign --verify --strict "$destination"
register=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
if [[ -x "$register" ]]; then "$register" -f "$destination" || true; fi
open "$destination"
echo "Installed in $destination. Right-click a movie in Finder and choose Compress with ClipFold."

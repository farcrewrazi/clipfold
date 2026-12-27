#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
app=dist/ClipFold.app
mkdir -p .build "$app/Contents/MacOS"
cp Info.plist "$app/Contents/"
swiftc -module-cache-path .build/cache -O -target arm64-apple-macos13.0 -suppress-warnings Sources/*.swift -o "$app/Contents/MacOS/ClipFold"
icons=.build/ClipFold.iconset
mkdir -p "$icons" "$app/Contents/Resources"
swift -module-cache-path .build/cache Icon.swift
for n in 16 32 128 256 512; do
 sips -z "$n" "$n" .build/icon.png --out "$icons/icon_${n}x${n}.png" >/dev/null
 sips -z "$((n*2))" "$((n*2))" .build/icon.png --out "$icons/icon_${n}x${n}@2x.png" >/dev/null
done
python3 - "$icons" "$app/Contents/Resources/ClipFold.icns" <<'PYICON'
from pathlib import Path
import sys, struct
def chunk(tag, data):
    return tag.encode()+struct.pack(">I",len(data)+8)+data
parts=[]
for n,tags in [(16,("icp4","ic11")),(32,("icp5","ic12")),(128,("ic07","ic13")),(256,("ic08","ic14")),(512,("ic09","ic10"))]:
    for suffix,tag in zip(("","@2x"),tags):
        data=(Path(sys.argv[1])/f"icon_{n}x{n}{suffix}.png").read_bytes()
        assert int.from_bytes(data[16:20],"big")==n*(2 if suffix else 1)
        parts.append(chunk(tag,data))
Path(sys.argv[2]).write_bytes(chunk("icns",b"".join(parts)))
PYICON
codesign --force --sign - "$app"
codesign --verify --strict "$app"
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
ditto -ck --keepParent "$app" "dist/ClipFold-$version.zip"

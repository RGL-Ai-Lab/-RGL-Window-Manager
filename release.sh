#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
./build.sh
mkdir -p dist
/usr/bin/ditto -c -k --sequesterRsrc --keepParent "build/RGL Window Manager.app" "dist/RGL-Window-Manager-1.0.0-arm64.zip"
(cd dist && /usr/bin/shasum -a 256 "RGL-Window-Manager-1.0.0-arm64.zip" > SHA256SUMS.txt)

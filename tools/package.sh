#!/bin/sh
# Build the zip to upload to CurseForge: just the Chronicle folder (plus the
# license), named after the version in Chronicle.toc.
#   sh tools/package.sh   ->   dist/Chronicle-<version>.zip
set -e
cd "$(dirname "$0")/.."
version=$(sed -n 's/^## Version: *//p' Chronicle/Chronicle.toc | tr -d '\r')
mkdir -p dist
out="dist/Chronicle-$version.zip"
rm -f "$out"
cp LICENSE Chronicle/LICENSE.txt
zip -qr "$out" Chronicle -x '*.DS_Store'
rm Chronicle/LICENSE.txt
echo "$out"

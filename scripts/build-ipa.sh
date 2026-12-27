#!/bin/bash
set -euo pipefail
mkdir -p build
xcodebuild -project Undim.xcodeproj -scheme Undim -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build/DerivedData \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY= ARCHS=arm64 \
  build 2>&1 | tee build/xcodebuild.log
package_dir=$(mktemp -d)
trap 'rm -rf "$package_dir"' EXIT
mkdir -p "$package_dir/Payload"
ditto build/DerivedData/Build/Products/Release-iphoneos/Undim.app "$package_dir/Payload/Undim.app"
codesign --force --sign - "$package_dir/Payload/Undim.app"
codesign --verify --deep --strict "$package_dir/Payload/Undim.app"
ditto -c -k --keepParent "$package_dir/Payload" "$PWD/build/Fikragram.ipa"
python3 - <<'PY'
from zipfile import ZipFile
with ZipFile('build/Fikragram.ipa') as archive:
    assert archive.testzip() is None
    assert 'Payload/Undim.app/Info.plist' in archive.namelist()
print('Created Fikragram.ipa. AltStore must sign it before device installation.')
PY

#!/bin/bash
set -euo pipefail
mkdir -p build
xcodebuild -project Fikragram.xcodeproj -scheme Fikragram -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build/DerivedData \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY= ARCHS=arm64 \
  build 2>&1 | tee build/xcodebuild.log
package_dir=$(mktemp -d)
trap 'rm -rf "$package_dir"' EXIT
mkdir -p "$package_dir/Payload"
ditto build/DerivedData/Build/Products/Release-iphoneos/Fikragram.app "$package_dir/Payload/Fikragram.app"
codesign --force --sign - "$package_dir/Payload/Fikragram.app"
codesign --verify --deep --strict "$package_dir/Payload/Fikragram.app"
ditto -c -k --keepParent "$package_dir/Payload" "$PWD/build/Fikragram.ipa"
python3 - <<'PY'
from zipfile import ZipFile
with ZipFile('build/Fikragram.ipa') as archive:
    assert archive.testzip() is None
    assert 'Payload/Fikragram.app/Info.plist' in archive.namelist()
print('Created Fikragram.ipa. AltStore must sign it before device installation.')
PY

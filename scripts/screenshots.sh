#!/bin/bash
set -euo pipefail
mkdir -p build/screens
device=$(xcrun simctl list devices available | grep -E 'iPhone' | head -1 | grep -oE '[0-9A-F-]{36}')
xcrun simctl boot "$device"
xcrun simctl bootstatus "$device" -b
xcodebuild -project Fikragram.xcodeproj -scheme Fikragram -configuration Debug -sdk iphonesimulator \
  -destination "id=$device" -derivedDataPath build/Sim CODE_SIGNING_ALLOWED=NO build -quiet
xcrun simctl install "$device" build/Sim/Build/Products/Debug-iphonesimulator/Fikragram.app
for tab in 0 1 2 3; do
  xcrun simctl launch --terminate-running-process "$device" com.azmihaider.Fikragram -demo YES -startTab "$tab"
  sleep 12
  xcrun simctl io "$device" screenshot "build/screens/tab$tab.png"
  # Fails the job if the app crashed after launch.
  running=$(xcrun simctl spawn "$device" launchctl list)
  [[ "$running" == *com.azmihaider.Fikragram* ]]
done

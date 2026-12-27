#!/bin/bash
set -euo pipefail
mkdir -p build/screens
device=$(xcrun simctl list devices available | grep -E 'iPhone' | head -1 | grep -oE '[0-9A-F-]{36}')
xcrun simctl boot "$device"
xcrun simctl bootstatus "$device" -b
xcodebuild -project Fikragram.xcodeproj -scheme Fikragram -configuration Debug -sdk iphonesimulator \
  -destination "id=$device" -derivedDataPath build/Sim CODE_SIGNING_ALLOWED=NO build -quiet
xcrun simctl install "$device" build/Sim/Build/Products/Debug-iphonesimulator/Fikragram.app
app=com.azmihaider.Fikragram
shot() { xcrun simctl io "$device" screenshot "build/screens/$1.png"; }
alive() { running=$(xcrun simctl spawn "$device" launchctl list); [[ "$running" == *$app* ]]; }
# 1. First launch, as a new person sees it.
xcrun simctl launch "$device" $app; sleep 12; shot 1-not-connected; alive
# 2. Connect with real YouTube data and let the first video start by itself.
xcrun simctl launch --terminate-running-process --console-pty "$device" $app -autoConnect YES > build/live.txt 2>&1 &
sleep 110; shot 2-live-feed; alive
cat build/live.txt
# The phone player, for comparison.
echo "=== phone player"
xcrun simctl launch --terminate-running-process --console-pty "$device" $app -autoConnect YES -mobilePlayer YES > build/phone.txt 2>&1 &
sleep 45; cat build/phone.txt
for tab in 1 2 3; do
  xcrun simctl launch --terminate-running-process "$device" $app -demo YES -startTab "$tab"
  sleep 8; shot "tab$tab"; alive
done

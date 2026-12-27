#!/bin/bash
set -uo pipefail
mkdir -p build/screens; echo x > build/screens/x
device=$(xcrun simctl list devices available | grep -E 'iPhone' | head -1 | grep -oE '[0-9A-F-]{36}')
xcrun simctl boot "$device"; xcrun simctl bootstatus "$device" -b
git fetch -q --depth=50 origin prototype-0.2
git worktree add -f /tmp/old 6f9a910
app=com.azmihaider.Fikragram
for v in /tmp/old "$PWD"; do
 (cd $v && xcodebuild -project Fikragram.xcodeproj -scheme Fikragram -configuration Debug -sdk iphonesimulator -destination "id=$device" -derivedDataPath build/Sim CODE_SIGNING_ALLOWED=NO build -quiet)
done
for round in 1 2; do for v in /tmp/old "$PWD"; do
  xcrun simctl uninstall "$device" $app; xcrun simctl install "$device" $v/build/Sim/Build/Products/Debug-iphonesimulator/Fikragram.app
  xcrun simctl launch --terminate-running-process --console-pty "$device" $app -autoConnect YES > /tmp/o.txt 2>&1 &
  sleep 60; xcrun simctl terminate "$device" $app; echo "AB== round $round $v"; grep 'CHECK player\|CHECK attach' /tmp/o.txt | head -14 | sed 's/^/AB /'
done; done

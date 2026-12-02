#!/bin/zsh
# Captures the real app screens the App Store posters use, per language.
# usage: Marketing/AppStore/capture.sh en ja …   (needs a booted iPhone simulator
# and a Debug build of the app at $APP; see the defaults below)
set -e
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
ROOT=${0:A:h}
DEV=${DEV:-booted}
BID=com.BigDream.keyBrain
APP=${APP:?set APP to the built AiWriter.app (Debug, iphonesimulator)}
SCENES=(hero onetap replies switch tools setup)

xcrun simctl install $DEV "$APP"
xcrun simctl ui $DEV appearance light
xcrun simctl status_bar $DEV override --time "9:41" --batteryState discharging --batteryLevel 100 \
  --cellularMode active --cellularBars 4 --wifiBars 3 --dataNetwork wifi

for lang in ${@:-en ja}; do
  mkdir -p "$ROOT/Assets/$lang"
  for scene in $SCENES; do
    xcrun simctl spawn $DEV defaults delete $BID AppleLanguages >/dev/null 2>&1 || true
    SIMCTL_CHILD_KB_CAPTURE=$scene SIMCTL_CHILD_KB_APP_LANGUAGE=$lang \
      xcrun simctl launch --terminate-running-process $DEV $BID >/dev/null
    # Chat scenes: "… applied" shows ~3 s after launch and hides 6 s later.
    if [[ $scene == tools || $scene == setup ]]; then sleep 7; else sleep 5; fi
    xcrun simctl io $DEV screenshot "$ROOT/Assets/$lang/$scene.png" >/dev/null 2>&1
    echo "captured $lang/$scene"
  done
done
xcrun simctl status_bar $DEV clear

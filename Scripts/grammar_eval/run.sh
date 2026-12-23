#!/bin/zsh
# Grammar regression set (complaints.md #5): runs the 30 sentences through
# Fix Grammar in a Debug build on a simulator and marks the answers.
#   Scripts/grammar_eval/run.sh [keybrain|gemini|openai] [simulator id]
# BUILTIN=1 uses the app's built-in prompts instead of the website's (to
# test a prompt change before the website is redeployed). CASES=<file>
# runs another case file.
# Needs: AI processing allowed in the app, and for gemini/openai a key saved
# in that simulator's Key Brain. Sends the 30 test sentences (no user data)
# to the chosen AI service.
set -e
HERE=${0:A:h}
ENGINE=${1:-keybrain}
SIM=${2:-booted}
APP=com.BigDream.keyBrain
OUT=$(mktemp -d)/grammar-$ENGINE.json
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
xcrun simctl terminate $SIM $APP 2>/dev/null || true
LOG=$(mktemp)
SIMCTL_CHILD_KB_UNLOCK_ALL=1 SIMCTL_CHILD_KB_BUILTIN_PROMPTS=${BUILTIN:-} SIMCTL_CHILD_KB_GRAMMAR_EVAL=${CASES:-$HERE/cases.json} SIMCTL_CHILD_KB_GRAMMAR_OUT=$OUT SIMCTL_CHILD_KB_GRAMMAR_ENGINE=$ENGINE \
  xcrun simctl launch --console-pty $SIM $APP > $LOG 2>&1 &
PID=$!
for i in {1..600}; do
  grep -q "GRAMMAR_EVAL DONE\|GRAMMAR_EVAL FAILED" $LOG && break
  sleep 1
done
kill $PID 2>/dev/null || true
xcrun simctl terminate $SIM $APP 2>/dev/null || true
grep "GRAMMAR_EVAL FAILED" $LOG && exit 2
[ -f $OUT ] || { echo "No results (timed out). Log: $LOG"; exit 2; }
cp $OUT $HERE/last-$ENGINE.json
python3 -I $HERE/score.py $OUT ${CASES:-$HERE/cases.json}

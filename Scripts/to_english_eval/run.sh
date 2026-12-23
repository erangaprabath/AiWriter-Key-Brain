#!/bin/zsh
# To English regression set: real-style Singlish, Hinglish, Tanglish… messages
# through the app's own path, checked for the right meaning.
#   Scripts/to_english_eval/run.sh [keybrain|gemini|openai] [simulator id] [label]
# BUILTIN=1 uses the app's built-in prompts instead of the website's.
# CASES=<file> runs other cases (ids like "si-ne-1#2" repeat a case).
# Same needs as Scripts/grammar_eval/run.sh. Sends only the test messages.
set -e
HERE=${0:A:h}
ENGINE=${1:-keybrain}; SIM=${2:-booted}; LABEL=${3:-last}
APP=com.BigDream.keyBrain
OUT=$HERE/$LABEL-$ENGINE.json
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
rm -f $OUT
LOG=$(mktemp)
SIMCTL_CHILD_KB_UNLOCK_ALL=1 SIMCTL_CHILD_KB_GRAMMAR_MODE=transliterate SIMCTL_CHILD_KB_BUILTIN_PROMPTS=${BUILTIN:-} SIMCTL_CHILD_KB_GRAMMAR_EVAL=${CASES:-$HERE/cases.json} \
SIMCTL_CHILD_KB_GRAMMAR_OUT=$OUT SIMCTL_CHILD_KB_GRAMMAR_ENGINE=$ENGINE \
  xcrun simctl launch --terminate-running-process --console-pty $SIM $APP > $LOG 2>&1 &
PID=$!
for i in {1..900}; do
  grep -q "GRAMMAR_EVAL DONE\|GRAMMAR_EVAL FAILED" $LOG && break
  sleep 1
done
kill $PID 2>/dev/null || true
xcrun simctl terminate $SIM $APP 2>/dev/null || true
grep "GRAMMAR_EVAL FAILED" $LOG && exit 2
[ -f $OUT ] || { echo "No results (timed out). Log: $LOG"; exit 2; }
python3 -I $HERE/score.py $OUT

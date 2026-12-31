#!/bin/sh
# Runs the phone journeys against their own fresh local services, so anything
# made by hand in the usual ones is never touched.
# Usage: tool/test_journeys.sh DEVICE_ID [booking account application discovery]
cd "$(dirname "$0")/.." || exit 1
if [ "$1" != --inside ]; then
  [ -n "$1" ] || { echo 'Give the simulator to use. See: flutter devices'; exit 1; }
  tools="$PWD/.dart_tool/mithravo-tools"
  [ -d "$tools/jdk" ] && export JAVA_HOME="$tools/jdk/Contents/Home"
  export PATH="$tools/node_modules/.bin:${JAVA_HOME:+$JAVA_HOME/bin:}$PATH"
  export FUNCTIONS_DISCOVERY_TIMEOUT=90
  exec functions/node_modules/.bin/firebase emulators:exec \
    --config firebase.journeys.json --project demo-mithravo \
    --only auth,firestore,functions,storage "tool/test_journeys.sh --inside $*"
fi
shift
device=$1
shift
[ $# -gt 0 ] || set -- booking account application discovery
node functions/test/seed.js || exit 1
failed=0
for name in "$@"; do
  BYPASS_PERMISSION_LOCATION_ALWAYS=1 flutter test "integration_test/${name}_test.dart" \
    -d "$device" --dart-define=FUNCTIONS_PORT=5101 --dart-define=AUTH_PORT=9398 || failed=1
done
exit $failed

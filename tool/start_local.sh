#!/bin/sh
# Starts the local Firebase services and adds the fictional listings.
cd "$(dirname "$0")/.." || exit 1
tools="$PWD/.dart_tool/mithravo-tools"
[ -d "$tools/jdk" ] && export JAVA_HOME="$tools/jdk/Contents/Home"
export PATH="$tools/node_modules/.bin:${JAVA_HOME:+$JAVA_HOME/bin:}$PATH"
export FUNCTIONS_DISCOVERY_TIMEOUT=90
url=http://127.0.0.1:5001/demo-mithravo/asia-south1/searchOffers
ready() { [ "$(curl -s -o /dev/null -w '%{http_code}' "$url")" = 405 ]; }

echo 'Starting local services'
if ready; then
  npm --prefix functions run seed && echo 'Local services ready'
  exit
fi
(
  tries=0
  until ready; do
    tries=$((tries + 1))
    [ "$tries" -gt 90 ] && echo 'Local services failed to start' && exit 1
    sleep 1
  done
  npm --prefix functions run seed && echo 'Local services ready'
) &
exec npm --prefix functions run emulators

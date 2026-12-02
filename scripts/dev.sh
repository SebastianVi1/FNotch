#!/bin/sh
# Rebuilds and reopens FNotch whenever the code changes. Press Control-C to stop.
#
# The app restarts each time. If a build fails, the app that was running keeps running.
set -u
cd "$(dirname "$0")/.."
app=build/FNotch.app/Contents/MacOS/FNotch
pid=

stop_app() {
    if [ -n "$pid" ] && kill -0 "$pid" 2>/dev/null; then
        kill "$pid"
        wait "$pid" 2>/dev/null
    fi
    pid=
}

# Changes whenever a source file is edited, added or removed.
snapshot() {
    find Sources Support Vendor Package.swift scripts/make-app.sh -type f \
        -exec stat -f '%Fm %z %N' {} + 2>/dev/null | sort | cksum
}

rebuild() {
    echo "Building…"
    if ! swift build -c release; then
        echo "Build failed. Fix it and save again."
        return
    fi
    # Build first, so the old app is only stopped once there is something to replace it.
    stop_app
    if ! scripts/make-app.sh >/dev/null; then
        echo "Packaging failed. Fix it and save again."
        return
    fi
    "$app" &
    pid=$!
    echo "Running. Waiting for changes…"
}

trap 'stop_app; exit 0' INT TERM HUP
if pgrep -x FNotch >/dev/null; then
    echo "Another FNotch is already running. Quit it, or two Panels will overlap."
fi

while :; do
    current=$(snapshot)
    if [ "$current" != "${last-}" ]; then
        last=$current
        rebuild
    fi
    sleep 1
done

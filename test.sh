#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p build
xcrun swiftc -swift-version 5 Sources/TimerCore.swift Sources/Storage.swift Sources/WarningQueue.swift Tests/TimerCoreTests.swift -o build/timer-tests
build/timer-tests

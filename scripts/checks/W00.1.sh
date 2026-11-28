#!/usr/bin/env bash
# name: swift build (with tests), warnings as errors
swift build --build-tests -Xswiftc -warnings-as-errors 2>&1 || { echo "swift build failed"; exit 1; }

#!/usr/bin/env bash
# Compile-checks the project's C# against the Unity API stubs.
# Usage: ./check.sh [legacy]
set -uo pipefail
cd "$(dirname "$0")"

RUNTIME_ONLY=false

case "${1:-}" in
  legacy)
    DEFINES="UNITY_EDITOR;UNITY_2023_1_OR_NEWER;UNITY_INCLUDE_TESTS;FREDEE_URP;ENABLE_LEGACY_INPUT_MANAGER"
    echo "=== Compile check: legacy Input Manager path ==="
    ;;
  player)
    # No UNITY_EDITOR: exactly what an Android player build compiles.
    DEFINES="UNITY_2023_1_OR_NEWER;UNITY_ANDROID;ENABLE_INPUT_SYSTEM;FREDEE_INPUTSYSTEM"
    RUNTIME_ONLY=true
    echo "=== Compile check: Android player build (runtime scripts only) ==="
    ;;
  all)
    "$0" && "$0" legacy && "$0" player
    exit $?
    ;;
  *)
    DEFINES="UNITY_EDITOR;UNITY_2023_1_OR_NEWER;UNITY_INCLUDE_TESTS;FREDEE_URP;ENABLE_INPUT_SYSTEM;FREDEE_INPUTSYSTEM"
    echo "=== Compile check: new Input System path ==="
    ;;
esac

# MSBuild treats a bare ';' in a property value as a switch separator, so escape them.
ESCAPED="${DEFINES//;/%3B}"

dotnet build CompileCheck.csproj -p:FredeeDefines="$ESCAPED" \
  -p:FredeeRuntimeOnly="$RUNTIME_ONLY" --nologo -v quiet 2>&1 \
  | grep -Ev '^\s*$' | tail -80
exit "${PIPESTATUS[0]}"

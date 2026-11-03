#!/usr/bin/env bash
set -euo pipefail

version=$(sed -nE 's/^version:[[:space:]]*([^[:space:]]+).*/\1/p' pubspec.yaml)
if [[ -z "$version" ]]; then
    echo "No version: line found in pubspec.yaml" >&2
    exit 1
fi
name=${version%%+*}
build=${version#*+}
[[ "$build" == "$version" ]] && build=1

flutter build apk --release "$@"

mkdir -p dist
shopt -s nullglob
copied=0
for apk in build/app/outputs/flutter-apk/app*-release.apk; do
    abi=$(basename "$apk" .apk)
    abi=${abi#app}
    abi=${abi%-release}
    out="dist/verengai-${name}-build${build}${abi}.apk"
    cp "$apk" "$out"
    echo "$out"
    copied=$((copied + 1))
done

if (( copied == 0 )); then
    echo "flutter build finished but no release APK was found" >&2
    exit 1
fi

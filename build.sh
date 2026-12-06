#!/bin/bash
# Compila e monta build/Acordado.app (assinatura local, sem conta de desenvolvedor).
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release

APP="build/Acordado.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/Acordado "$APP/Contents/MacOS/Acordado"
cp Support/Info.plist "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"

echo "Pronto: $APP"

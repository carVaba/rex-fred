#!/bin/zsh
# Builds dist/Rex-Fred.alfredworkflow from workflow/. An .alfredworkflow file is a zip with info.plist at its root.
set -euo pipefail

root="${0:A:h:h}"
cd "$root"

python3 build.py >/dev/null
plutil -lint workflow/info.plist >/dev/null

mkdir -p dist
rm -f dist/Rex-Fred.alfredworkflow
(cd workflow && zip -q -r -X ../dist/Rex-Fred.alfredworkflow info.plist icon.png icons images -x '.*')

version="$(plutil -extract version raw workflow/info.plist)"
echo "dist/Rex-Fred.alfredworkflow (version $version)"

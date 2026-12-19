#!/usr/bin/env bash
# Renders the app icons (PNG) from the vector sources in art-src/.
# Needs rsvg-convert:  sudo apt-get install -y librsvg2-bin
set -euo pipefail
cd "$(dirname "$0")/.."

rsvg-convert -w 512 -h 512 art-src/icon.svg -o icon.png
rsvg-convert -w 192 -h 192 art-src/icon.svg -o icon-192.png
rsvg-convert -w 432 -h 432 art-src/icon-background.svg -o icon-bg-432.png
rsvg-convert -w 432 -h 432 art-src/icon-foreground.svg -o icon-adaptive-432.png
echo "Icons written: icon.png, icon-192.png, icon-bg-432.png, icon-adaptive-432.png"

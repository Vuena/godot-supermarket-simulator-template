#!/usr/bin/env bash
# Re-records docs/demo.gif and the screenshots with Godot's Movie Maker mode.
# Needs: a Godot 4 binary (set GODOT=...) with a real renderer (not --headless) and ffmpeg.
set -euo pipefail
GODOT="${GODOT:-godot}"
cd "$(dirname "$0")/.."
mkdir -p docs
# 15 seconds at 30 fps; `--autopilot` makes scripts/autopilot.gd stock a shelf and serve a customer.
"$GODOT" --path . --resolution 1280x720 --write-movie docs/_demo.avi --fixed-fps 30 --quit-after 450 -- --autopilot
ffmpeg -y -ss 0.3 -t 14.5 -i docs/_demo.avi \
  -vf "fps=12,scale=640:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=5:diff_mode=rectangle" \
  docs/demo.gif
ffmpeg -y -ss 9.8 -i docs/_demo.avi -frames:v 1 docs/screenshot.png
ffmpeg -y -ss 3.4 -i docs/_demo.avi -frames:v 1 docs/screenshot-stocking.png
ffmpeg -y -ss 14.5 -i docs/_demo.avi -frames:v 1 docs/screenshot-store.png
rm docs/_demo.avi

#!/usr/bin/env bash
set -euo pipefail
package_dir="$(cd "$(dirname "$0")/.." && pwd)"
if [[ "$package_dir" == */artifacts/grand-line ]]; then
  workspace_root="$(cd "$package_dir/../.." && pwd)"
else
  workspace_root="$package_dir"
fi
python3 "$package_dir/scripts/templates.py"
python3 "$package_dir/scripts/portraits.py"
mkdir -p "$workspace_root/generated-artifacts/web"
godot --headless --path "$package_dir/godot" --editor --import --quit
godot --headless --path "$package_dir/godot" --export-release Web "$workspace_root/generated-artifacts/web/index.html"
cd "$package_dir"
zip -qr "$workspace_root/generated-artifacts/grand-line-clash-source.zip" godot server scripts public tests README.md -x '*/.godot/*'

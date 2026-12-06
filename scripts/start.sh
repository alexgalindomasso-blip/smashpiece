#!/usr/bin/env bash
set -euo pipefail
package_dir="$(cd "$(dirname "$0")/.." && pwd)"
if [[ "$package_dir" == */artifacts/grand-line ]]; then
  workspace_root="$(cd "$package_dir/../.." && pwd)"
else
  workspace_root="$package_dir"
fi
if [ ! -f "$workspace_root/generated-artifacts/web/index.pck" ] || find "$package_dir/godot" -type f -not -path '*/.godot/*' -newer "$workspace_root/generated-artifacts/web/index.pck" -print -quit | grep -q .; then
  bash "$package_dir/scripts/build.sh"
fi
exec php "$package_dir/server/server.php"

#!/usr/bin/env bash
set -euo pipefail

# --- Strict safety guard -------------------------------------------------
# This script deletes build artifacts with rm -rf. It refuses to run unless
# it is located in a *-self package directory inside the my-AUR project,
# so a copy placed elsewhere (or a wrong cwd) can never delete the wrong
# files.
script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
project_root="$(dirname -- "$script_dir")"

if [[ "$(basename -- "$script_dir")" != *-self ]]; then
  echo "ERROR: '$script_dir' is not a *-self package directory; refusing to clean." >&2
  exit 1
fi

if [[ ! -f "$script_dir/PKGBUILD" ]]; then
  echo "ERROR: no PKGBUILD in '$script_dir'; refusing to clean." >&2
  exit 1
fi

if [[ ! -f "$project_root/update-available.sh" || ! -f "$project_root/AGENTS.md" ]]; then
  echo "ERROR: '$project_root' is not the my-AUR project root; refusing to clean." >&2
  exit 1
fi
# --------------------------------------------------------------------------

cd -- "$script_dir"

echo "==> Cleaning cubiomes-viewer build artifacts..."

rm -rfv pkg/ src/ cubiomes-viewer/
rm -fv .PKGINFO
rm -fv *.pkg.tar.* *.pkg.tar.xz *.src.tar.gz *.log

echo "==> Done."

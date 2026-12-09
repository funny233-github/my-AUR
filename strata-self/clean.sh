#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

echo "==> Cleaning strata build artifacts..."

rm -rfv pkg/ src/ Strata/
rm -fv .PKGINFO
rm -fv *.pkg.tar.* *.pkg.tar.xz *.pkg.tar.zst *.src.tar.gz *.log

echo "==> Done."

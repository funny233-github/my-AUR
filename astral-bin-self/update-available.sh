#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
current=$(grep -oP '^pkgver=\K.*' PKGBUILD)

# Astral 通用版 (general edition) lives in AstralNext/Astral.
# The old ldoubil/astral repo (v2.9.x) is archived history — do not track it.
latest=$(curl -sSf "https://api.github.com/repos/AstralNext/Astral/releases/latest" | jq -r '.tag_name' 2>/dev/null)
latest=${latest#v}

if [ "$current" = "$latest" ]; then
    echo "astral-bin-self: $current ✅"
    exit 0
else
    echo "astral-bin-self: $current → $latest ⬆️"
    exit 1
fi
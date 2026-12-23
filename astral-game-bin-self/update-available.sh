#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"
current=$(grep -oP '^pkgver=\K.*' PKGBUILD)

# Astral Game lives in AstralNext/AstralGame.
# releases/latest excludes prereleases automatically.
latest=$(curl -sSf "https://api.github.com/repos/AstralNext/AstralGame/releases/latest" | jq -r '.tag_name' 2>/dev/null)
latest=${latest#v}

if [ "$current" = "$latest" ]; then
    echo "astral-game-bin-self: $current ✅"
    exit 0
else
    echo "astral-game-bin-self: $current → $latest ⬆️"
    exit 1
fi
#!/usr/bin/env bash
# Recreate the locked runtime without copying .git or untracked files.
set -euo pipefail
cd "$(dirname "$0")"
revision=ca7071ea5e39f949fa9b4fb35139a5ec24519ad9
snapshot=$(mktemp -d)
trap 'rm -rf "$snapshot"' EXIT
git -C ../nvim-naktam archive "$revision" | tar -x -C "$snapshot"
root=$(nix store add-path --name nvim-naktam "$snapshot")
if ! grep -Fxq "nvimNaktam=store:$root" src/naktam.lock; then
  echo "Plugin snapshot does not match src/naktam.lock: $root" >&2
  exit 1
fi
printf '%s\n' "$root"

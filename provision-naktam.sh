#!/usr/bin/env bash
# Optional local mirrors for developers with sibling Git checkouts. Naktam
# still fetches the exact revisions and verifies the ordinary project locks.
set -euo pipefail
cd "$(dirname "$0")"
for repo in naktam-neovim nvim-naktam; do
  [[ -e ../$repo/.git ]] || continue
  mirror=$(cd "../$repo" && pwd -P)
  i=${GIT_CONFIG_COUNT:-0}
  export "GIT_CONFIG_KEY_$i=url.file://$mirror.insteadOf"
  export "GIT_CONFIG_VALUE_$i=https://github.com/naktam-community/$repo.git"
  export GIT_CONFIG_COUNT=$((i + 1))
done

if [[ $# == 0 ]]; then set -- sync --locked; fi
exec naktam "$@"

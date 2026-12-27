#!/usr/bin/env bash
# Run after naktam sync --locked. Nothing below updates the project's locks.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export NIX_CONFIG="allow-import-from-derivation = false
pure-eval = true"
naktam export flake . --output . --main-program default=nvim --main-program full=nvim --check
naktam add . > "$tmp/native.json"
nix flake check --no-update-lock-file --no-build
nix eval --no-update-lock-file --json .#packages.x86_64-linux \
  --apply 'ps: builtins.mapAttrs (_: p: p.drvPath) ps' > "$tmp/flake.json"
cmp "$tmp/native.json" "$tmp/flake.json"
nix run --no-update-lock-file . -- --version
nix run --no-update-lock-file .#full -- --version
nix shell --no-update-lock-file . -c nvim --version
init=$(nix build --no-update-lock-file --no-link --print-out-paths .#init)
test -s "$init/init.lua"

# Exercise an external NixOS consumer, not just the producer's outputs.
cat > "$tmp/flake.nix" <<NIX
{
  inputs.neve.url = "git+file://$PWD";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/23bf3288d87fd6d46b0f2ef6e7050b770839f5d6";
  outputs = { self, neve, nixpkgs }:
    let
      system = "x86_64-linux";
      editor = neve.packages.\${system}.default;
      machine = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [{ environment.systemPackages = [ editor ]; system.stateVersion = "26.05"; }];
      };
    in {
      installed = builtins.any (pkg: pkg.drvPath == editor.drvPath)
        machine.config.environment.systemPackages;
    };
}
NIX
test "$(nix eval --json "$tmp#installed")" = true
echo 'NixOS package consumption and all three derivation identities verified'

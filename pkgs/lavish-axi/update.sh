#!/usr/bin/env bash
# Update the pinned lavish-axi package.
# Usage: ./update.sh [version]   (defaults to the latest npm release)
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
repo="$(git -C "$here" rev-parse --show-toplevel)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

run_node() { nix shell --inputs-from "$repo" nixpkgs#nodejs --command "$@"; }

version="${1:-$(run_node npm view lavish-axi version)}"
url="https://registry.npmjs.org/lavish-axi/-/lavish-axi-${version}.tgz"
echo "Updating lavish-axi to ${version}"

# Runtime-only lockfile, matching the package.json the derivation patches in.
curl -fsSL "$url" | tar xz -C "$tmp"
nix shell --inputs-from "$repo" nixpkgs#jq --command \
  jq 'del(.devDependencies, .scripts)' "$tmp/package/package.json" > "$tmp/package/package.json.new"
mv "$tmp/package/package.json.new" "$tmp/package/package.json"
(cd "$tmp/package" && run_node npm install --package-lock-only --ignore-scripts --no-audit --no-fund)
cp "$tmp/package/package-lock.json" "$here/package-lock.json"

src_hash="$(nix hash convert --hash-algo sha256 --to sri "$(nix-prefetch-url --type sha256 "$url" 2>/dev/null)")"
deps_hash="$(nix shell --inputs-from "$repo" nixpkgs#prefetch-npm-deps --command prefetch-npm-deps "$here/package-lock.json")"

sed -i \
  -e "s|version = \"[^\"]*\";|version = \"${version}\";|" \
  -e "0,/hash = \"[^\"]*\";/s||hash = \"${src_hash}\";|" \
  -e "s|npmDepsHash = \"[^\"]*\";|npmDepsHash = \"${deps_hash}\";|" \
  "$here/default.nix"

echo "Done. Review with 'git diff', then run ./rebuild.sh"

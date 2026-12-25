#!/bin/bash
# Applies the patches in patches/ to a synced LineageOS 24 tree and checks the result.
#
# usage: ./apply-patches.sh /path/to/lineage-24-tree
#
# Every patches/<name>/BASE says which project the patches are for, the commit they start from and the git tree
# you must end up with. If that tree matches, your source is exactly what the release was built from.
# Safe to run twice: projects that already have the right tree are skipped.
set -u
TOP=${1:-}
HERE=$(cd "$(dirname "$0")" && pwd)
[ -n "$TOP" ] && [ -d "$TOP/build/make" ] || { echo "usage: $0 /path/to/lineage-24-tree" >&2; exit 2; }
TOP=$(cd "$TOP" && pwd)
bad=0

for d in "$HERE"/patches/*/; do
  path=$(sed -n 's/^path: //p' "$d/BASE")
  base=$(sed -n 's/^base commit: //p' "$d/BASE")
  want=$(sed -n 's/^result tree: //p' "$d/BASE")
  p=$TOP/$path
  if ! git -C "$p" rev-parse -q --verify HEAD >/dev/null 2>&1; then echo "MISSING  $path"; bad=1; continue; fi
  if [ "$(git -C "$p" rev-parse 'HEAD^{tree}')" = "$want" ]; then echo "already  $path"; continue; fi
  if [ "$(git -C "$p" rev-parse HEAD)" != "$base" ]; then
    echo "SKIPPED  $path: HEAD is not the base commit $base (sync with the pinned manifest)"; bad=1; continue
  fi
  if [ -n "$(git -C "$p" status --porcelain --untracked-files=no)" ]; then
    echo "SKIPPED  $path: has local changes"; bad=1; continue
  fi
  if ! git -C "$p" -c user.name=builder -c user.email=builder@localhost am -q --keep-cr "$d"/*.patch; then
    git -C "$p" am --abort 2>/dev/null; echo "FAILED   $path: git am"; bad=1; continue
  fi
  if [ "$(git -C "$p" rev-parse 'HEAD^{tree}')" = "$want" ]; then echo "ok       $path"
  else echo "DIFFERS  $path: patched, but the tree is not $want"; bad=1; fi
done

# The optional fonts are a small directory of their own, not a git project.
if [ -e "$TOP/vendor/o1s-fonts" ]; then echo "already  vendor/o1s-fonts"
else cp -a "$HERE/vendor_o1s-fonts" "$TOP/vendor/o1s-fonts" && echo "ok       vendor/o1s-fonts" || bad=1; fi

[ $bad = 0 ] && echo "All good." || echo "Not complete, see the lines above."
exit $bad

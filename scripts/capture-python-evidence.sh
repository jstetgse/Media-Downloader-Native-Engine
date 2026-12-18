#!/usr/bin/env bash
set -euo pipefail
base="$GITHUB_WORKSPACE/upstream/build-scripts"
e="$GITHUB_WORKSPACE/evidence"
mkdir -p "$e/sources" "$e/recipes"
cp "$base/out/build-provenance.env" "$e/" 2>/dev/null || true
termux="$base/termux-packages"
if [ -d "$termux/.git" ]; then
  git -C "$termux" rev-parse HEAD > "$e/termux.commit"
  git -C "$termux" diff --binary HEAD > "$e/termux.patch"
  git -C "$termux" archive --format=tar.gz -o "$e/termux-build-scripts.tar.gz" HEAD scripts build-package.sh
  if [ -d "$termux/output" ]; then
    for deb in "$termux"/output/*.deb; do
      [ -f "$deb" ] || continue
      pkg="$(dpkg-deb -f "$deb" Package)"
      printf '%s\t%s\t%s\n' "$pkg" "$(dpkg-deb -f "$deb" Version)" "$(sha256sum "$deb" | cut -d' ' -f1)" >> "$e/termux-packages.tsv"
      for channel in packages root-packages x11-packages; do
        if [ -d "$termux/$channel/$pkg" ]; then
          cp -a "$termux/$channel/$pkg" "$e/recipes/"
          break
        fi
      done
    done
  fi
fi
# Cache directories contain actual downloaded upstream source archives.
if [ -d "$HOME/.termux-build" ]; then
  for dir in "$HOME"/.termux-build/*; do
    [ -d "$dir" ] || continue
    pkg="$(basename "$dir")"
    [ "$pkg" != _cache ] || continue
    [ -d "$dir/cache" ] || continue
    if find "$dir/cache" -type f -print -quit | grep -q .; then
      tar --exclude='*.deb' -C "$dir" -czf "$e/sources/termux-$pkg.tar.gz" cache
    fi
  done
fi
for name in cffi-src curl-impersonate-src curl_cffi-src quickjs-ng-src; do
  dir="$base/build/$name"
  [ -d "$dir" ] || continue
  if [ -d "$dir/.git" ]; then
    git -C "$dir" rev-parse HEAD > "$e/sources/$name.commit"
    git -C "$dir" diff --binary HEAD > "$e/sources/$name.patch"
  fi
  tar --exclude=.git --exclude='*.o' --exclude='*.a' --exclude='*.so' --exclude=__pycache__ -C "$dir" -czf "$e/sources/$name.tar.gz" .
done
# Curl impersonation downloads native dependencies through CMake external projects.
curl_build="$base/build/curl-impersonate-build-arm64-v8a"
if [ -d "$curl_build" ]; then
  find "$curl_build" -type f \( -name '*.tar.gz' -o -name '*.tar.xz' -o -name '*.tar.bz2' -o -name '*.zip' -o -name '*.tgz' \) -print0 | tar --null -T - -czf "$e/sources/curl-external-downloads.tar.gz"
  find "$curl_build" -name CMakeCache.txt -type f -print0 | tar --null -T - -czf "$e/curl-cmake-config.tar.gz"
  find "$curl_build" -name .git -print | while read -r metadata; do
    dir="$(dirname "$metadata")"
    git -C "$dir" rev-parse HEAD
    echo "$dir"
  done > "$e/curl-external-git-revisions.txt"
fi
# Download pinned pure Python releases used by stage 50; record archive hashes.
if [ -d "$base/out/python/arm64-v8a" ]; then
  python3 -m pip download --no-deps --no-binary=:all: --no-build-isolation --dest "$e/sources" mutagen==1.48.1 certifi==2026.10.23 > "$e/pure-python-download.log" 2>&1 || true
fi
find "$e/sources" -type f -print0 | sort -z | xargs -0 -r sha256sum > "$e/source-SHA256SUMS.txt"
df -h > "$e/disk-after.txt"

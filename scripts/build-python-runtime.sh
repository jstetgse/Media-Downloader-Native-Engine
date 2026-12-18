#!/usr/bin/env bash
set -euo pipefail
base="$GITHUB_WORKSPACE/upstream/build-scripts"
evidence="$GITHUB_WORKSPACE/evidence"
mkdir -p "$evidence/sources"
# Preserve the original 3.12 runtime's optional native crypto support.
python3 - "$base/dl-scripts/50-build-python.sh" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
s = p.read_text()
needle = '  require_file "$site/certifi/cacert.pem"'
assert s.count(needle) == 1
s = s.replace(needle, '''  local crypto_deb crypto_tmp
  crypto_deb="$(find "$TERMUX_PACKAGES_DIR/output" -maxdepth 1 -type f -name "python-pycryptodomex_*_aarch64.deb" | sort | tail -1)"
  require_file "$crypto_deb" "ARM64 PyCryptodomex package"
  crypto_tmp="$(mktemp -d)"
  dpkg-deb -x "$crypto_deb" "$crypto_tmp"
  cp -a "$crypto_tmp/data/data/com.termux/files/usr/lib/python${MAJ_MIN}/site-packages/." "$site/"
  rm -rf "$crypto_tmp"

''' + needle)
p.write_text(s)
PY
git -C "$GITHUB_WORKSPACE/upstream" diff --binary HEAD > "$evidence/upstream-python.patch"
cd "$base/dl-scripts"
for stage in 10-build-libffi 20-build-cffi 30-build-curl-impersonate 40-build-curl-cffi; do
  bash "$stage.sh" 2>&1 | tee "$evidence/$stage.log"
done
(
  source "$base/dl-scripts/common.sh"
  termux_build_package aarch64 python-pycryptodomex
) 2>&1 | tee "$evidence/45-build-pycryptodomex.log"
bash 50-build-python.sh 2>&1 | tee "$evidence/50-build-python.log"

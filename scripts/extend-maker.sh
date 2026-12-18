#!/usr/bin/env bash
set -euo pipefail
maker="$1"
tools="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$maker/scripts/libzimg"
cp "$tools/zimg-download.sh" "$maker/scripts/libzimg/download.sh"
cp "$tools/zimg-build.sh" "$maker/scripts/libzimg/build.sh"
cp "$tools/x265-build.sh" "$maker/scripts/libx265/build.sh"
python3 - "$maker" <<'PY'
from pathlib import Path
import sys
maker = Path(sys.argv[1])
def replace(path, old, new):
    file = maker / path
    text = file.read_text()
    if text.count(old) != 1:
        raise SystemExit(f"Unexpected upstream text in {file}: {old!r}")
    file.write_text(text.replace(old, new))
replace("scripts/parse-arguments.sh", '  --enable-libx264 | -x264)', '  --enable-libzimg)\n    EXTERNAL_LIBRARIES+=("libzimg")\n    ;;\n  --enable-libx264 | -x264)')
replace("ffmpeg-android-maker.sh", "# Main build loop", '''# Preserve source as fetched, before the build scripts modify it.
mkdir -p "$GITHUB_WORKSPACE/evidence/sources"
for component in ${COMPONENTS_TO_BUILD[@]}; do
  root="$SOURCES_DIR/$component"
  find "$root" -name .git -print | while read -r gitmeta; do
    src="$(dirname "$gitmeta")"
    git -C "$src" rev-parse HEAD
    git -C "$src" submodule status --recursive
  done > "$GITHUB_WORKSPACE/evidence/sources/$component.git-revisions.txt"
  tar --exclude=.git -C "$SOURCES_DIR" -czf "$GITHUB_WORKSPACE/evidence/sources/$component.tar.gz" "$component" || exit 1
done
(cd "$GITHUB_WORKSPACE/evidence/sources" && sha256sum *.tar.gz > SHA256SUMS.txt)
# Main build loop''')
PY

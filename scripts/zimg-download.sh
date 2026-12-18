#!/usr/bin/env bash
set -e
ZIMG_COMMIT=e5b0de6bebbcbc66732ed5afaafef6b2c7dfef87
if [ ! -d zimg/.git ]; then
    git clone --no-checkout https://github.com/sekrit-twc/zimg.git zimg
fi
git -C zimg checkout --detach "$ZIMG_COMMIT"
git -C zimg submodule update --init --recursive
test "$(git -C zimg rev-parse HEAD)" = "$ZIMG_COMMIT"
export SOURCES_DIR_libzimg="$PWD/zimg"

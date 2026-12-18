#!/usr/bin/env bash
./autogen.sh || exit 1
./configure --prefix="$INSTALL_DIR" --host=aarch64-linux-android --disable-shared --enable-static --with-pic CC="$FAM_CC" CXX="$FAM_CXX" AR="$FAM_AR" RANLIB="$FAM_RANLIB" || exit 1
${MAKE_EXECUTABLE} -j"${HOST_NPROC}" || exit 1
${MAKE_EXECUTABLE} install || exit 1
export FFMPEG_EXTRA_LD_FLAGS="$FFMPEG_EXTRA_LD_FLAGS -lc++"

#!/usr/bin/env bash
# Compile both bit depths with the same NDK and merge static archives.
sed -i 's/^[[:space:]]*list(APPEND PLATFORM_LIBS pthread)$/    if(NOT ANDROID)\n        list(APPEND PLATFORM_LIBS pthread)\n    endif()/' source/CMakeLists.txt
opts=(-DANDROID_PLATFORM="$ANDROID_PLATFORM" -DANDROID_ABI="$ANDROID_ABI" -DCMAKE_TOOLCHAIN_FILE="$ANDROID_NDK_HOME/build/cmake/android.toolchain.cmake" -DCMAKE_INSTALL_PREFIX="$INSTALL_DIR" -DCMAKE_BUILD_TYPE=Release -DENABLE_PIC=ON -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DENABLE_SHARED=OFF -DENABLE_CLI=OFF -DENABLE_ASSEMBLY=OFF -DENABLE_LIBNUMA=OFF)
ten="$PWD/libx265_build_${ANDROID_ABI}_10bit"
eight="$PWD/libx265_build_${ANDROID_ABI}_8bit"
"$CMAKE_EXECUTABLE" -S source -B "$ten" "${opts[@]}" -DHIGH_BIT_DEPTH=ON -DEXPORT_C_API=OFF || exit 1
"$CMAKE_EXECUTABLE" --build "$ten" --target x265-static --parallel "$HOST_NPROC" || exit 1
"$CMAKE_EXECUTABLE" -S source -B "$eight" "${opts[@]}" -DHIGH_BIT_DEPTH=OFF -DEXPORT_C_API=ON -DLINKED_10BIT=ON -DEXTRA_LIB="$ten/libx265.a" || exit 1
"$CMAKE_EXECUTABLE" --build "$eight" --target x265-static --parallel "$HOST_NPROC" || exit 1
"$CMAKE_EXECUTABLE" --install "$eight" || exit 1
combined="$INSTALL_DIR/lib/libx265-combined.a"
printf 'CREATE %s\nADDLIB %s\nADDLIB %s\nSAVE\nEND\n' "$combined" "$eight/libx265.a" "$ten/libx265.a" | "$FAM_AR" -M || exit 1
mv "$combined" "$INSTALL_DIR/lib/libx265.a"
"$FAM_RANLIB" "$INSTALL_DIR/lib/libx265.a" || exit 1
"$FAM_NM" --defined-only "$INSTALL_DIR/lib/libx265.a" > "$GITHUB_WORKSPACE/evidence/x265-symbols.txt"
grep -q 'x265_10bit' "$GITHUB_WORKSPACE/evidence/x265-symbols.txt" || exit 1
export FFMPEG_EXTRA_LD_FLAGS="$FFMPEG_EXTRA_LD_FLAGS -lm -lc++"

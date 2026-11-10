#!/bin/bash
set -xe

[ -d build ] || git clone https://gitlab.com/ubports/community-ports/halium-generic-adaptation-build-tools -b halium-13 build

# Local workaround, injected into the build tools checkout below.
MARKER="# halium-fleur: link vendor asm-generic headers into objtree"
if ! grep -qF "$MARKER" build/build-kernel.sh; then
    python3 - build/build-kernel.sh <<'PY'
import sys

path = sys.argv[1]
marker = "# halium-fleur: link vendor asm-generic headers into objtree"
inject = marker + '''
# This vendor kernel generates the asm-generic wrapper headers in the source
# tree while the O= build only searches the object tree for <asm/*.h>. Link
# the source-tree copy into the object tree before building.
if [ -d "$KERNEL_DIR/arch/$ARCH/include" ]; then
    mkdir -p "$KERNEL_DIR/arch/$ARCH/include/generated"
    mkdir -p "$OUT/arch/$ARCH/include"
    rm -rf "$OUT/arch/$ARCH/include/generated"
    ln -sfn "$KERNEL_DIR/arch/$ARCH/include/generated" "$OUT/arch/$ARCH/include/generated"
fi

'''
needle = 'cd "$KERNEL_DIR"\n'
src = open(path).read()
if needle not in src:
    sys.exit("build/build-kernel.sh: cannot find anchor for local patch")
open(path, "w").write(src.replace(needle, needle + inject, 1))
PY
fi

./build/build.sh "$@"

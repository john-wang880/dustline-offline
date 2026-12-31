#!/usr/bin/env bash
# Build the two small launchers. The AS3 movie and Ruffle are separate files.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
dst=${1:?output directory}
mkdir -p "$dst"
tmp=$(mktemp -d)
trap 'rm -f -- "$tmp/resource.o" && rmdir "$tmp"' EXIT
options=()
# Icon embedding is optional for a bare developer build.
if [[ -f "${2:-$here}/dustline.ico" ]]; then
    options=(-DDUSTLINE_ICON -I "${2:-$here}")
fi
x86_64-w64-mingw32-windres "${options[@]}" "$here/dustline.rc" -O coff -o "$tmp/resource.o"
common=(-municode -mwindows -std=c11 -O2 -Wall -Wextra -s -static
        -Wl,--no-insert-timestamp "$here/dustline.c" "$tmp/resource.o" -lshell32 -luser32)
x86_64-w64-mingw32-gcc "${common[@]}" -o "$dst/Dustline.exe"
x86_64-w64-mingw32-gcc -DCOMPATIBLE_GL "${common[@]}" -o "$dst/Dustline-GL.exe"

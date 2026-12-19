#!/bin/sh
# SPDX-License-Identifier: GPL-2.0-or-later
# run.sh <original TOS.IMG> <outdir> <host ROM>: patch the package with milanfpu.py, then run
# FPUTEST.PRG under Hatari on a TT with a 68060 or a 68040, each with and without an FPU.
# The host ROM (e.g. EmuTOS 512k, etos512us.img) only has to boot a TT; the test runs
# MilanTOS's own code.  Needs Hatari, m68k-atari-mint-gcc and mtools.
[ -f "$1" ] && [ -n "$2" ] && [ -f "$3" ] || { echo "usage: run.sh <TOS.IMG> <outdir> <host rom>" >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$2" && out=$(cd "$2" && pwd) || exit 2
rom=$(cd "$(dirname "$3")" && pwd)/$(basename "$3")
python3 -I "$here/../milanfpu.py" "$1" "$out/NEWTOS.IMG" || exit 1
python3 -I - "$1" "$out/NEWTOS.IMG" "$out/routines.h" <<'PY' || exit 1
import struct, sys, zlib
def unpack(f):
    b = open(f, "rb").read(); clen = struct.unpack(">I", b[12:16])[0]
    return zlib.decompressobj(-15).decompress(b[92:92 + clen])[0x37d4:0x37d4 + 72]
with open(sys.argv[3], "w") as h:
    for name, f in (("orig_code", sys.argv[1]), ("new_code", sys.argv[2])):
        h.write("static const unsigned char %s[72] = {%s};\n" % (name, ",".join(str(x) for x in unpack(f))))
PY
m68k-atari-mint-gcc -O2 -s -Wall -nostdlib -nostartfiles -fno-builtin -m68020 -I"$out" \
	-o "$out/FPUTEST.PRG" "$here/prg.S" "$here/fputest.c" -lgcc || exit 2
rm -f "$out/a.st"
mformat -C -i "$out/a.st" -f 1440 :: && mmd -i "$out/a.st" ::AUTO && mcopy -i "$out/a.st" "$out/FPUTEST.PRG" ::AUTO/ || exit 2
mkdir -p "$out/home"
for cfg in "6 internal 060+fpu" "4 internal 040+fpu" "6 none 060-nofpu" "4 none 040-nofpu"; do
	set -- $cfg
	HOME="$out/home" SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy timeout 120 \
		hatari --machine tt --cpulevel "$1" --fpu "$2" --tos "$rom" --disk-a "$out/a.st" \
		--natfeats yes --fast-boot yes --sound off --confirm-quit no > "$out/$3.out" 2>&1
	printf '%-12s %s\n' "$3" "$(grep -a '^FPUTEST' "$out/$3.out" || echo 'no output')"
done

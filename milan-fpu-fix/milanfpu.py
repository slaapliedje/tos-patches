#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""milanfpu.py - fix the _FPU cookie of MilanTOS on a Milan060.

MilanTOS (the 20030309 release and the 20060514 test version) sets _FPU to
$00080000 (68040 FPU) whenever an FPU instruction doesn't trap, also on a
68060, where it should be $00100000.  This replaces the 38-byte check at
$E037F6 with one that uses the CPU type the ROM has just detected.  See
fpufix.S for the new code.

usage: milanfpu.py TOS.IMG NEWTOS.IMG

TOS.IMG is the Milan ROM package (MPKG) that FLASH.PRG writes.  The script
checks the package's CRCs and the exact original bytes before changing
anything, and builds the new package the way Milan's makerompkg does.
"""
import shutil
import struct
import subprocess
import sys
import zlib

ADDR = 0xE037F6
BASE = 0xE00000
OLD = bytes.fromhex("2f0970002238002c43fa001221c9002c224ff2800000"
                    "203c000800002e4921c1002c225f4e75")
NEW = bytes.fromhex("2238002c43fa001621c9002c224ff280000002400010"
                    "6602700848404240" "2e4921c1002c4e75")
HDR = ">4sHhhHIIII32s32s"
KNOWN = {b"Milan TOS 20030309", b"Milan TOS 20060514"}


def die(msg):
    sys.exit("milanfpu: " + msg)


def pack(tos):
    """The gzip stream without its 10-byte header, as makerompkg stores it.
    GNU gzip -9 gives the original packages to within a bit or two, so use it
    when it's installed; Python's zlib gives a valid, slightly bigger one."""
    gz = shutil.which("gzip")
    if gz:
        r = subprocess.run([gz, "-9", "-n", "-c"], input=tos, capture_output=True)
        if r.returncode == 0 and r.stdout[:4] == b"\x1f\x8b\x08\x00":
            return r.stdout[10:]
    z = zlib.compressobj(9, zlib.DEFLATED, -15)
    return z.compress(tos) + z.flush() + struct.pack("<II", zlib.crc32(tos), len(tos))


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__.strip().split("\n\n")[2])
    src, dst = sys.argv[1], sys.argv[2]
    data = open(src, "rb").read()
    if len(data) < 92 or data[:4] != b"MPKG":
        die(f"{src} is not a Milan ROM package")
    (magic, hver, ptype, pid, ctype, clen, ccrc, olen, ocrc,
     name, descr) = struct.unpack(HDR, data[:92])
    if ptype != 1 or ctype != 1:
        die(f"package type {ptype}, compression {ctype}: expected a gzip'ed TOS package")
    comp = data[92:92 + clen]
    if len(comp) != clen or zlib.crc32(comp) != ccrc:
        die("the compressed data's CRC is wrong: damaged file?")
    tos = zlib.decompressobj(-15).decompress(comp)
    if len(tos) != olen or zlib.crc32(tos) != ocrc:
        die("the unpacked TOS's CRC is wrong: damaged file?")
    descr_s = descr.split(b"\0")[0]
    off = ADDR - BASE
    cur = tos[off:off + len(OLD)]
    if cur == NEW:
        die(f"{descr_s.decode('latin-1')} already has the fix")
    if cur != OLD:
        die(f"{descr_s.decode('latin-1')}: the bytes at ${ADDR:X} are not the known FPU check; "
            "this version isn't supported")
    if descr_s not in KNOWN:
        print(f"note: {descr_s.decode('latin-1')} isn't one of the tested versions, "
              "but the FPU check matches")

    tos = tos[:off] + NEW + tos[off + len(NEW):]
    ocrc = zlib.crc32(tos)
    comp = pack(tos)
    hdr = struct.pack(HDR, magic, hver, ptype, pid, ctype, len(comp),
                      zlib.crc32(comp), len(tos), ocrc, name, descr)
    out = hdr + comp
    out += b"\0" * (-len(out) % 16)

    # read it back the way the loader will
    chk = zlib.decompressobj(-15).decompress(out[92:92 + len(comp)])
    if chk != tos or chk[off:off + len(NEW)] != NEW:
        die("self-check of the new package failed; nothing written")
    open(dst, "wb").write(out)
    print(f"{dst}: {descr_s.decode('latin-1')} with the 68060 _FPU fix at ${ADDR:X}")


if __name__ == "__main__":
    main()

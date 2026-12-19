# MilanTOS 68060 _FPU fix

On a Milan060, MilanTOS sets the `_FPU` cookie to `$00080000` (68040 FPU). It
should be `$00100000` (68060), the value TOS 5, EmuTOS and FreeMiNT use. The ROM's FPU check
returns the 68040 value whenever an FPU instruction doesn't trap, without
looking at the CPU it found a moment earlier. `_CPU` is correct (60).

`milanfpu.py` patches your own `TOS.IMG` (the package `FLASH.PRG` writes) so the
check returns the right value. It changes only those 38 bytes at `$E037F6`, the
FPU check, rewritten in the same space (`fpufix.S`):

| CPU | before | after |
|---|---|---|
| 68060 with FPU | `$00080000` | `$00100000` |
| 68040 with FPU | `$00080000` | `$00080000` |
| no FPU (LC040/LC060) | `0` | `0` |

Works on MilanTOS 20030309 (release) and 20060514 (test version); it refuses any
other bytes at that address.

## Use

    python3 milanfpu.py TOS.IMG NEWTOS.IMG

Then flash `NEWTOS.IMG` with `FLASH.PRG` like any MilanTOS update. Keep the
original `TOS.IMG` so you can flash it back.

The script checks both CRCs of the package before and after, and rebuilds it
the way Milan's `makerompkg` does (with GNU gzip -9 if installed, giving a
package of the same size as the original).

## Tested

Under Hatari only (no Milan here): `test/run.sh TOS.IMG outdir HOSTROM` runs the ROM's
own CPU check and then the old and the new FPU check, taken from the unpacked
images, on a 68060 and a 68040, each with and without an FPU (host ROM: EmuTOS 1.4
`etos512us.img`, or any TOS that boots a TT). Both versions:

    060+fpu      cpu=3c old=00080000 new=00100000
    040+fpu      cpu=28 old=00080000 new=00080000
    060-nofpu    cpu=3c old=00000000 new=00000000
    040-nofpu    cpu=28 old=00000000 new=00000000

Not yet tried on a real Milan.

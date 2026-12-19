| SPDX-License-Identifier: GPL-2.0-or-later
| MilanTOS _FPU cookie fix: the replacement for the 38-byte FPU check at $E037F6
| (the same address and bytes in the 20030309 release and the 20060514 test version).
|
| Called right after the CPU check (bsr $E037D4), with d0 still holding its result:
| 40 or 60, upper word zero.  Returns the _FPU cookie value:
|   no FPU (F-line trap)  0
|   68040                 $00080000
|   68060                 $00100000  (the original returned $00080000 here as well)
| a1 is no longer saved: the CPU check just before already overwrites a1 and a2.
	.text
	.globl	fpufix, fpufix_end
fpufix:
	move.l	0x2c.w,d1		| save the F-line vector
	lea	done(pc),a1
	move.l	a1,0x2c.w
	move.l	sp,a1
	fnop				| traps to done when there is no FPU, d0 = 40 or 60
	andi.w	#0x10,d0		| 60 = $3C has bit 4 set, 40 = $28 does not
	bne.s	1f
	moveq	#8,d0
1:	swap	d0			| $00100000 or $00080000, low word zero
done:	clr.w	d0			| after a trap: d0 = 40 or 60 becomes 0
	move.l	a1,sp
	move.l	d1,0x2c.w
	rts
fpufix_end:

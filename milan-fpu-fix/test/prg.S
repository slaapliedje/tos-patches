| SPDX-License-Identifier: GPL-2.0-or-later
| minimal start: shrink, run prg_main, terminate
	.text
	.globl	__start
__start:
	move.l	4(sp),a0
	lea	stacktop,sp
	move.l	#256,d0
	add.l	12(a0),d0
	add.l	20(a0),d0
	add.l	28(a0),d0
	move.l	d0,-(sp)
	move.l	a0,-(sp)
	clr.w	-(sp)
	move.w	#0x4a,-(sp)
	trap	#1
	lea	12(sp),sp
	jsr	_prg_main
	clr.w	-(sp)
	trap	#1
	.bss
	.ds.b	4096
stacktop:

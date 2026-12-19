/* SPDX-License-Identifier: GPL-2.0-or-later */
/* FPUTEST.PRG: run MilanTOS's CPU check and then its FPU check, the original and the
 * patched one, the way the ROM's cookie code calls them, and print what they return.
 * routines.h (made by run.sh from the two images) holds the 72 bytes at $E037D4:
 * the CPU check (34 bytes) followed by the FPU check (38 bytes).  Output on NatFeats
 * stderr: "FPUTEST cpu=.. old=........ new=........ cookie_cpu=.. cookie_fpu=........". */
#include "routines.h"

long nf_id_fn(const char *name);
long nf_call2(long id, long arg);
long run(const unsigned char *code);
__asm__(
	".text\n"
	"_nf_id_fn:\n\t.dc.w 0x7300\n\trts\n"
	"_nf_call2:\n\t.dc.w 0x7301\n\trts\n"
	/* run(code): bsr cpu; bsr fpu; return cpu<<24 | fpu>>16 */
	"_run:\n\tmovem.l d2-d7/a2-a6,-(sp)\n\tmove.l 48(sp),a3\n"
	"\tjsr (a3)\n\tmove.l d0,d7\n\tjsr 34(a3)\n"
	"\tswap d0\n\tror.l #8,d7\n\tor.l d7,d0\n"
	"\tmovem.l (sp)+,d2-d7/a2-a6\n\trts\n");

static char line[120];
static int pos;
static void put(const char *s) { while (*s) line[pos++] = *s++; }
static void hex(unsigned long v, int n) { while (n--) line[pos++] = "0123456789abcdef"[(v >> (4 * n)) & 15]; }
static long cookie(unsigned long id)
{
	unsigned long *p = *(unsigned long **)0x5a0;
	for (; p && p[0]; p += 2) if (p[0] == id) return p[1];
	return -1;
}
/* in supervisor mode */
static long test(void)
{
	static unsigned char o[72], n[72];	/* copies in RAM, as the routines run in RAM on a Milan */
	long a, b, i, id, ex;
	for (i = 0; i < 72; i++) { o[i] = orig_code[i]; n[i] = new_code[i]; }
	a = run(o); b = run(n);
	put("FPUTEST cpu="); hex((unsigned long)a >> 24, 2);
	put(" old="); hex((a & 0xffff) << 16, 8);
	put(" new="); hex((b & 0xffff) << 16, 8);
	put(" cookie_cpu="); hex(cookie(0x5f435055), 2);
	put(" cookie_fpu="); hex(cookie(0x5f465055), 8);
	put("\n"); line[pos] = 0;
	id = nf_id_fn("NF_STDERR"); if (id) nf_call2(id, (long)line);
	ex = nf_id_fn("NF_EXIT"); if (ex) nf_call2(ex, 0);
	return 0;
}
void prg_main(void)
{
	__asm__ volatile("move.l %0,-(sp)\n\tmove.w #38,-(sp)\n\ttrap #14\n\taddq.l #6,sp"
		:: "r"(test) : "d0", "d1", "d2", "a0", "a1", "a2", "memory");
}

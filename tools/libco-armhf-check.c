/* SPDX-License-Identifier: GPL-3.0-only */
/* tools/libco-check.c for 32-bit ARM: a libco co_switch keeps d8-d15 on
 * armhf, both ways (mk/patches/armhf/libco-armeabi-vfp.patch).
 *
 * The ARM procedure call standard (AAPCS, 6.1.2.1) makes d8-d15 callee-
 * saved, as AAPCS64 does on aarch64: co_switch is a call on each side, so
 * it must hand each side its own d8-d15 back. libretro-common's
 * libco/armeabi.c before 0dba360 saved r4-r11, sp and lr and no VFP
 * register. probe() puts its own numbers in d8-d15, switches, and on its
 * return says which of the eight came back changed, a bit each; each side
 * runs it with numbers of its own. Linked with the libco/armeabi.c under
 * test; exit 0 when every switch kept them, 1 when one did not.
 * mk/build-armhf-cores.sh runs it on the libco each cothread core is built
 * with, in a linux/arm/v7 container. */
#include <stdint.h>
#include <stdio.h>

#include "libco.h"

uint64_t probe(cothread_t to, double base);

__asm__(
	".text\n"
	".arm\n"
	".p2align 2\n"
	".globl probe\n"
	".type probe, %function\n"
	"probe:\n"
	"  push {r4, lr}\n"
	"  vpush {d8-d15}\n"
	"  sub sp, sp, #8\n"
	"  vstr d0, [sp]\n"
	/* d8 = base, d9 = base + 1, ... d15 = base + 7 */
	"  vmov.f64 d1, #1.0\n"
	"  vmov.f64 d8, d0\n"
	"  vadd.f64 d9, d8, d1\n"
	"  vadd.f64 d10, d9, d1\n"
	"  vadd.f64 d11, d10, d1\n"
	"  vadd.f64 d12, d11, d1\n"
	"  vadd.f64 d13, d12, d1\n"
	"  vadd.f64 d14, d13, d1\n"
	"  vadd.f64 d15, d14, d1\n"
	"  bl co_switch\n"
	/* bit i set when d(8+i) is no longer base + i; the result in r0, r1 = 0 */
	"  mov r0, #0\n"
	"  mov r1, #0\n"
	"  vldr d0, [sp]\n"
	"  vmov.f64 d1, #1.0\n"
	"  vcmp.f64 d8, d0\n  vmrs APSR_nzcv, fpscr\n  orrne r0, r0, #1\n  vadd.f64 d0, d0, d1\n"
	"  vcmp.f64 d9, d0\n  vmrs APSR_nzcv, fpscr\n  orrne r0, r0, #2\n  vadd.f64 d0, d0, d1\n"
	"  vcmp.f64 d10, d0\n  vmrs APSR_nzcv, fpscr\n  orrne r0, r0, #4\n  vadd.f64 d0, d0, d1\n"
	"  vcmp.f64 d11, d0\n  vmrs APSR_nzcv, fpscr\n  orrne r0, r0, #8\n  vadd.f64 d0, d0, d1\n"
	"  vcmp.f64 d12, d0\n  vmrs APSR_nzcv, fpscr\n  orrne r0, r0, #16\n  vadd.f64 d0, d0, d1\n"
	"  vcmp.f64 d13, d0\n  vmrs APSR_nzcv, fpscr\n  orrne r0, r0, #32\n  vadd.f64 d0, d0, d1\n"
	"  vcmp.f64 d14, d0\n  vmrs APSR_nzcv, fpscr\n  orrne r0, r0, #64\n  vadd.f64 d0, d0, d1\n"
	"  vcmp.f64 d15, d0\n  vmrs APSR_nzcv, fpscr\n  orrne r0, r0, #128\n"
	"  add sp, sp, #8\n"
	"  vpop {d8-d15}\n"
	"  pop {r4, pc}\n"
	".size probe, .-probe\n");

static cothread_t frontend, core;
static uint64_t core_lost;
static int core_runs;

/* The core's side: its own numbers in d8-d15 at each switch back, as a
 * core function with values live there across a switch has them */
static void core_main(void)
{
	for (;;) {
		core_lost |= probe(frontend, 100.0 + core_runs);
		core_runs++;
	}
}

int main(void)
{
	uint64_t lost = 0;
	int i;

	frontend = co_active();
	core = co_create(65536, core_main);
	if (!core) {
		printf("  FAIL co_create\n");
		return 1;
	}
	/* The first switch starts the core; the rest resume it inside probe(),
	 * as each retro_run resumes a core where its last switch left it */
	for (i = 0; i < 4; i++)
		lost |= probe(core, 1.0 + i);

	if (lost || core_lost) {
		printf("  lost d8-d15 across co_switch: frontend side mask 0x%02x, core side mask 0x%02x\n",
		       (unsigned)lost, (unsigned)core_lost);
		return 1;
	}
	printf("  co_switch kept d8-d15 on both sides (%d switches back from the core)\n", core_runs);
	return 0;
}

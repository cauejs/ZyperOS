/* SPDX-License-Identifier: GPL-3.0-only */
/* The GA36-MB's core options (src/device/profile.h, coreopts), given at run
 * time under the player's own rows (src/coreopts.h); the ones every device
 * takes are in src/coreopts.c.
 *
 * ParallelN64, the Nintendo 64's one core here (its GPU frames are OpenGL
 * ES 2.0 alone, config/systems.cfg's gles lines; df52ac4 on armhf,
 * mk/build-armhf-cores.sh), set as ROGUE OS set it and
 * as the Pixel 2 and the R36S have it (src/device/pixel2_coreopts.c says
 * what was measured there): Glide64 at medium accuracy, the HLE RSP and
 * the dynarec, at the N64's own 320x240. Without them the core took its
 * own defaults, Glide64 at "veryhigh", which no firmware it was tested on
 * runs (2026-12-20). Left out: the Pixel 2's frame rate row (df52ac4 has
 * no such option) and its Rumble Pak (the GA36-MB has no motor). */
#include "profile.h"

const dev_default dev_coreopts_ga36[] = {
	{ "coreopt.N64.parallel-n64-gfxplugin", "glide64" },
	{ "coreopt.N64.parallel-n64-gfxplugin-accuracy", "medium" },
	{ "coreopt.N64.parallel-n64-rspplugin", "hle" },
	{ "coreopt.N64.parallel-n64-cpucore", "dynamic_recompiler" },
	{ "coreopt.N64.parallel-n64-screensize", "320x240" },
	{ NULL, NULL },
};

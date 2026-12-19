/* SPDX-License-Identifier: GPL-3.0-only */
/* The GA36-MB's build and card (src/device/build.h): Allwinner's A33, four
 * Cortex-A7s, 32-bit ARM, the first handheld ZyperOS builds for armhf; its
 * platform layer the Pixel 2's with its own parts (src/device/ga36.c) and its
 * Diatom port the same (diatom/port/ga36.c); and the R36S's card layout:
 * MBR, GA36BOOT at 1, root A at 2, games at 3, root B at 4 (plastron's
 * board/ga36/genimage.cfg, which says why the card boots with the stock
 * boot loader).
 *
 * Its helpers for a first test card: Home (MENU+START, tools/zyhome.c).
 * Not System Update: the stock boot loader boots root A alone, so a second
 * slot has nothing to choose it. Not yet PortMaster's ports, NES Player 2 or
 * your PICO-8's Shader and Border: each when it is tried on one. */
#include "build.h"

const dev_build device_build_ga36 = {
	.id = "ga36",
	.arch = "armhf",
	.mcpu = "cortex-a7",
	.cpu = "cortex-a7",
	.backend = "ga36",
	.diatom_port = "ga36",
	.table = "mbr",
	.part_boot = 1,
	.part_root_a = 2,
	.part_root_b = 4,
	.part_games = 3,
	.helpers = DEV_HELPER_ZYHOME,
	/* Its 640x480 panel as it scans: the Shader list's pictures for it */
	.shaderdemo = "640x480",
	/* Lima's OpenGL ES 2.0: no GPU frames (ga36_profile.c), so no core for
	 * the systems that need them on its card */
	.no_gpu_frames = true,
};

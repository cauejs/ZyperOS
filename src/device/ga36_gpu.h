/* SPDX-License-Identifier: GPL-3.0-only */
#ifndef ZYPEROS_GA36_GPU_H
#define ZYPEROS_GA36_GPU_H

/* The GA36-MB's Mali-400 MP2 as the kernel's devfreq sees it: Lima's on the
 * A33's gpu@1c40000, with the three OPPs of mainline's sun8i-a33.dtsi
 * (mali_opp_table: 144, 240 and 384 MHz). Light the lowest and Medium the
 * second, as the Pixel 2's are of its five, Fast Forward's floor the top.
 * WHICH STEPS the levels should take on the A33 is NOT MEASURED ON A UNIT. */
#define GA36_GPU_NODE   "1c40000.gpu"
#define GA36_GPU_LIGHT  144000000
#define GA36_GPU_MEDIUM 240000000
#define GA36_GPU_HIGHEST 384000000

#endif

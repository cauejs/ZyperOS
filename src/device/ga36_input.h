/* SPDX-License-Identifier: GPL-3.0-only */
#ifndef ZYPEROS_GA36_INPUT_H
#define ZYPEROS_GA36_INPUT_H

/* The GA36-MB's controls as its kernel sends them: one input device, "GA36-MB
 * Gamepad", goodluckOS's driver (plastron's board/ga36/patches/linux/0100,
 * ga36mb-gamepad.c), which polls the keys' GPIOs and reads the two sticks
 * from the board's microcontroller over UART1; the volume keys on the A33's
 * LRADC (sun4i-lradc-keys, the tree's two buttons on channel 0); POWER on
 * the AXP223's axp20x-pek.
 *
 * Each key's code is the driver's own for the GPIO goodluckOS's tree names
 * (plastron's board/ga36/dts/ga36mb.dtsi): btn-a-gpios (PE12) sends BTN_A,
 * which is BTN_SOUTH, btn-b (PE13) BTN_B (BTN_EAST), btn-x BTN_X
 * (BTN_NORTH), btn-y BTN_Y (BTN_WEST); the d-pad as BTN_DPAD_*; L1, L2, R1,
 * R2 as BTN_TL, BTN_TL2, BTN_TR, BTN_TR2; the sticks' clicks BTN_THUMBL and
 * BTN_THUMBR; SELECT, START and FN as BTN_SELECT, BTN_START and BTN_MODE.
 * The tree names the four by position, as a Linux gamepad's codes are
 * (BTN_SOUTH the bottom one), not by the caps, which sit as a Super
 * Nintendo's: the A cap is the right one, BTN_EAST, and the B cap the bottom
 * one, BTN_SOUTH, as on the R36S and not the Pixel 2. On a unit the A cap
 * went back in the launcher's menus while this table had BTN_SOUTH as A
 * (2026-12-21), and goodluckOS's own RetroArch autoconfig
 * (ga36-mb-gamepad.cfg) gives the RetroPad's A udev's button 1, BTN_EAST,
 * and its B button 0, BTN_SOUTH. Diatom's GA36 port reads this table, so a
 * game's A and B are the caps' too.
 *
 * The sticks: ABS_X and ABS_Y the left, ABS_RX and ABS_RY the right, 0 to
 * 255 with the middle at about 128, fuzz 15 and flat 2 (the driver's
 * input_set_abs_params). Which way is + on each is the driver's (it turns
 * the left stick's two round, 255 minus the byte) and not seen on a unit. */
#include "devinput.h"
#include "evcode.h"

static const dev_code GA36_KEYS[] = {
	{ EVC_BTN_DPAD_UP,    IN_UP },     { EVC_BTN_DPAD_DOWN,  IN_DOWN },
	{ EVC_BTN_DPAD_LEFT,  IN_LEFT },   { EVC_BTN_DPAD_RIGHT, IN_RIGHT },
	{ EVC_BTN_EAST,       IN_ACCEPT }, { EVC_BTN_SOUTH,      IN_BACK },
	{ EVC_BTN_NORTH,      IN_X },      { EVC_BTN_WEST,       IN_Y },
	{ EVC_BTN_TL,         IN_L1 },     { EVC_BTN_TR,         IN_R1 },
	{ EVC_BTN_TL2,        IN_L2 },     { EVC_BTN_TR2,        IN_R2 },
	{ EVC_BTN_THUMBL,     IN_L3 },     { EVC_BTN_THUMBR,     IN_R3 },
	{ EVC_BTN_SELECT,     IN_SELECT }, { EVC_BTN_START,      IN_START },
	{ EVC_BTN_MODE,       IN_MENU },
	{ EVC_KEY_VOLUMEUP,   IN_VOLUP },  { EVC_KEY_VOLUMEDOWN, IN_VOLDN },
	{ EVC_KEY_POWER,      IN_POWER },
};

/* 16 of the 128 each side of the middle: past the driver's fuzz of 15, so
 * the jitter it lets through at rest is not a push */
#define GA36_STICK_DEAD 16
#define GA36_INPUT { DEV_KEYS(GA36_KEYS), { \
	{ true, EVC_ABS_X,  EVC_ABS_Y,  IN_LEFT,    GA36_STICK_DEAD }, \
	{ true, EVC_ABS_RX, EVC_ABS_RY, IN_RS_LEFT, GA36_STICK_DEAD } } }
/* What Home reads on its image (tools/zyhome.c): the GA36-MB's pad, the one
 * handheld its image runs */
#define GA36_IMAGE_INPUT GA36_INPUT

#endif

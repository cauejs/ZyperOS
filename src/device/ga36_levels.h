/* SPDX-License-Identifier: GPL-3.0-only */
#ifndef ZYPEROS_GA36_LEVELS_H
#define ZYPEROS_GA36_LEVELS_H

/* The GA36-MB's levels (src/device/pixel2.c's RK_LEVELS_H), for the A33's
 * own codec in mainline Linux (sun8i-codec and sun8i-codec-analog) and its
 * pwm-backlight. Nothing here is set by ear on a unit yet: the windows are
 * the Pixel 2's, in dB, on this codec's steps.
 *
 * The level is "Headphone Playback Volume", the analog part's headphone
 * amplifier: 0 to 63, 1 dB a step, 63 at 0 dB, 0 the mute
 * (sun8i-codec-analog.c: sun8i_codec_hp_vol_scale, -6300, 100, mute). The
 * speaker hangs off the same output: goodluckOS's tree routes the
 * headphone amplifier's HP into the speaker's amplifier on PH9 (plastron's
 * board/ga36/dts/ga36mb-a33.dtsi), so one control sets both, and with no
 * jack detect on this board the speaker's window is the one used. */
#include "../audioout.h"

#define SPK_ATT_TOP    0      /* 0 dB at level 20 */
#define SPK_ATT_BOTTOM 36     /* 36 dB under it at level 0, the Pixel 2's 97 x 0.375 dB */
#define HP_ATT_TOP     5      /* 5 dB, the Pixel 2's 11 x 0.375 dB, to a whole step */
#define HP_ATT_BOTTOM  62     /* the codec's quietest step; the Pixel 2's 70.8 dB is past it */

#define GAIN_CTL      "Headphone Playback Volume"
#define GAIN_RAW_MAX  63
#define VOL_MAX       20     /* PLAT_VOL_MAX: 21 positions, 0..20 */

/* A USB-C DAC's software volume, as on the Pixel 2 */
#include "usbdac_levels.h"

/* Its pwm-backlight, "backlight" in its tree, 0 to 255 in 256 linear steps
 * (plastron's board/ga36/dts: ZyperOS's brightness-levels over
 * goodluckOS's) */
#define BACKLIGHT       "/sys/class/backlight/backlight/brightness"
#define BACKLIGHT_POWER "/sys/class/backlight/backlight/bl_power"

static inline long px2_gain_raw(int v, int headphones)
{
	return v == 0 ? 0
	     : GAIN_RAW_MAX - aout_level_to_raw(v, VOL_MAX,
	                                        headphones ? HP_ATT_TOP : SPK_ATT_TOP,
	                                        headphones ? HP_ATT_BOTTOM : SPK_ATT_BOTTOM);
}

/* The backlight's rungs: the Pixel 2's, equal ratios from 17 to 255. Where
 * this panel goes black is not measured on a unit. */
static const unsigned char bright_ladder[] __attribute__((unused)) = {
	17, 22, 28, 36, 46, 58, 74, 95, 122, 156, 199, 255
};
#define BRIGHT_MAX ((int)(sizeof bright_ladder / sizeof bright_ladder[0]) - 1)

#endif

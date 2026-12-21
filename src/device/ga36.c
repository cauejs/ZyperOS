/* SPDX-License-Identifier: GPL-3.0-only */
/* The GA36-MB (Allwinner A33): the GKD Pixel 2's device file
 * (src/device/pixel2.c), whose display, GPU and input path it shares:
 * DRM/KMS (mainline sun4i-drm over the A33's MIPI-DSI), GBM, EGL and GLES
 * (Mesa's Lima on its Mali-400 MP2), every control on evdev. What is its own,
 * by the switches pixel2.c takes:
 *
 * - its folder on the card, .userdata/ga36;
 * - its levels (src/device/ga36_levels.h): the A33 codec's headphone
 *   amplifier, which the speaker hangs off too, and its pwm-backlight;
 * - its battery and charger, the AXP223's in mainline Linux (axp20x-battery
 *   and axp20x-usb, axp20x_battery.c and axp20x_usb_power.c);
 * - its jack, the A33's headset detector (plastron's board/ga36 kernel patch
 *   0110, after the stock firmware's), read as the Pixel 2's; its speaker
 *   hangs off the headphone amplifier and nothing in the kernel switches it
 *   by the jack, so the card's "Speaker Switch" follows the jack here
 *   (RK_JACK_SPEAKER_CTL), off with headphones in, as the stock firmware's
 *   speaker stops;
 * - its USB cable's link's owner, plastron's usbrole (RK_LINK_OWNER, its
 *   board's /etc/default/usbrole), as on the RG35XX SP: the A33's PHY follows
 *   the ID pin itself and there is no role switch;
 * - its playback route (RK_AUDIO_ROUTE, src/device/ga36_route.h): the A33
 *   codec comes up with the DAC, the output mixers and the headphone
 *   amplifier all switched off, and the speaker hangs off that amplifier.
 *
 * Its controls come from goodluckOS's gamepad driver, the volume keys from
 * the LRADC, POWER from the AXP223 (src/device/ga36_input.h). Its 640x480
 * panel scans as it is seen. First run on a GA36-MB on 2026-12-19: it
 * booted with no sound, which the route above is for. */
#define RK_ID            "ga36"
#define RK_LEVELS_H      "ga36_levels.h"
#define RK_JACK_SPEAKER_CTL GA36_ROUTE_SPEAKER_CTL
#define RK_BATTERY       "/sys/class/power_supply/axp20x-battery"
#define RK_CHARGER       "/sys/class/power_supply/axp20x-usb"
#define RK_BACKLIGHT_DIR "/sys/class/backlight/backlight"
#define RK_LINK_OWNER    "/run/usbrole"
#define RK_AUDIO_ROUTE() ga36_audio_route()
static void ga36_audio_route(void);

#include "ga36_route.h"
#include "pixel2.c"

/* An enumerated control's items, both channels: ctl_write fills the
 * value union's integer member, which only lines up with the enumerated
 * one where long and unsigned int are the same size, so this writes the
 * member the kernel reads for an enumerated control. */
static void ctl_write_enum(const char *name, unsigned int item)
{
	struct px_ctl_elem_value c;

	if (mixer_fd < 0) return;
	memset(&c, 0, sizeof c);
	c.id.iface = 2;                                 /* SNDRV_CTL_ELEM_IFACE_MIXER */
	snprintf((char *)c.id.name, sizeof c.id.name, "%s", name);
	c.value.enumerated.item[0] = item;
	c.value.enumerated.item[1] = item;
	if (ioctl(mixer_fd, PX_CTL_ELEM_WRITE, &c) < 0)
		fprintf(stderr, "settings: mixer rejected '%s' = item %u\n", name, item);
}

/* The A33 codec's route, from the DAC to the headphone amplifier the
 * speaker hangs off (ga36_route.h says why each is written). A rejection is
 * logged by the writer and the rest is still written. */
static void ga36_audio_route(void)
{
	ctl_write(GA36_ROUTE_AIF1_DAC_CTL, GA36_ROUTE_AIF1_DAC_EN);
	ctl_write(GA36_ROUTE_MIXER_DAC_CTL, GA36_ROUTE_MIXER_DAC_EN);
	ctl_write_enum(GA36_ROUTE_HP_SOURCE_CTL, GA36_ROUTE_HP_SOURCE_MIXER);
	ctl_write(GA36_ROUTE_HP_SWITCH_CTL, GA36_ROUTE_HP_SWITCH_EN);
	ctl_write(GA36_ROUTE_AIF1_VOL_CTL, GA36_ROUTE_VOL_0DB);
	ctl_write(GA36_ROUTE_DAC_VOL_CTL, GA36_ROUTE_VOL_0DB);
}

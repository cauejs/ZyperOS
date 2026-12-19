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
 * - no jack read: goodluckOS's tree has no jack detect for the codec, the
 *   board's line not being known (plastron's board/ga36/dts/ga36mb-a33.dtsi:
 *   "no jack detection");
 * - its USB cable's link's owner, plastron's usbrole (RK_LINK_OWNER, its
 *   board's /etc/default/usbrole), as on the RG35XX SP: the A33's PHY follows
 *   the ID pin itself and there is no role switch.
 *
 * Its controls come from goodluckOS's gamepad driver, the volume keys from
 * the LRADC, POWER from the AXP223 (src/device/ga36_input.h). Its 640x480
 * panel scans as it is seen. Not yet run on a GA36-MB. */
#define RK_ID            "ga36"
#define RK_LEVELS_H      "ga36_levels.h"
#define RK_JACK          0
#define RK_BATTERY       "/sys/class/power_supply/axp20x-battery"
#define RK_CHARGER       "/sys/class/power_supply/axp20x-usb"
#define RK_BACKLIGHT_DIR "/sys/class/backlight/backlight"
#define RK_LINK_OWNER    "/run/usbrole"

#include "pixel2.c"

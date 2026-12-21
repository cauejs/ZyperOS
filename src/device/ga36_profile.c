/* SPDX-License-Identifier: GPL-3.0-only */
/* The GA36-MB as a profile (src/device/profile.h): an "R36" clone sold as an
 * R36S, in the R36S's body, on a board of its own with Allwinner's A33 (four
 * Cortex-A7, a Mali-400 MP2 under Mesa's Lima, 512 MB of RAM) where the R36S
 * has a Rockchip RK3326 (handhelds.wiki's "R36S Clones": "GA36-MB
 * V1.0-20250730 and GA36-MB V1.1-20251025", "Allwinner A33"). Its own image
 * (plastron's board/ga36, the first 32-bit one), its kernel mainline 7.2.9
 * with goodluckOS's panel and gamepad drivers, so its platform layer and
 * Diatom port are the Pixel 2's KMS, GBM and EGL path with its own parts
 * (src/device/ga36.c, diatom/port/ga36.c).
 *
 * Facts from the stock card's script.bin (a GA36-MB V1.1-20251025, the board
 * goodluckOS calls "GA36-MB A33 Rhododendron", 2026-12-19) and goodluckOS's
 * tree, unless a line says otherwise. Under the port's kernel on that unit
 * (a test card, 2026-12-19, docs/devices/ga36.md): panel 1, every key's
 * code, the sticks' 0 to 255, the battery; the launcher not yet. A feature
 * is on when ZyperOS has what runs it on this board; the rest stays off
 * until it has. */
#include "profile.h"
#include "ga36_input.h"
#include "ga36_gpio.h"

/* Its core options (src/device/ga36_coreopts.c), linked in its build alone */
extern const dev_default dev_coreopts_ga36[];

/* The controls as the R36S prints them, in the same body: A, B, X, Y, the
 * d-pad, L1, L2, R1, R2, the two sticks (L3 and R3 when pressed), SELECT,
 * START, FN, a volume rocker and POWER. goodluckOS's tree names a GPIO for
 * each (plastron's board/ga36/dts/ga36mb.dtsi) */
static const dev_button ga36_buttons[] = {
	{ IN_UP,     "UP",     DEV_CAP_DPAD,     DEV_ICON_NONE, 0 },
	{ IN_DOWN,   "DOWN",   DEV_CAP_DPAD,     DEV_ICON_NONE, 0 },
	{ IN_LEFT,   "LEFT",   DEV_CAP_DPAD,     DEV_ICON_NONE, 0 },
	{ IN_RIGHT,  "RIGHT",  DEV_CAP_DPAD,     DEV_ICON_NONE, 0 },
	{ IN_ACCEPT, "A",      DEV_CAP_ROUND,    DEV_ICON_NONE, 0 },
	{ IN_BACK,   "B",      DEV_CAP_ROUND,    DEV_ICON_NONE, 0 },
	{ IN_X,      "X",      DEV_CAP_ROUND,    DEV_ICON_NONE, 0 },
	{ IN_Y,      "Y",      DEV_CAP_ROUND,    DEV_ICON_NONE, 0 },
	{ IN_L1,     "L1",     DEV_CAP_SHOULDER, DEV_ICON_NONE, 0 },
	{ IN_R1,     "R1",     DEV_CAP_SHOULDER, DEV_ICON_NONE, 0 },
	{ IN_L2,     "L2",     DEV_CAP_SHOULDER, DEV_ICON_NONE, 0 },
	{ IN_R2,     "R2",     DEV_CAP_SHOULDER, DEV_ICON_NONE, 0 },
	{ IN_L3,     "L3",     DEV_CAP_STICK,    DEV_ICON_NONE, 0 },
	{ IN_R3,     "R3",     DEV_CAP_STICK,    DEV_ICON_NONE, 0 },
	{ IN_SELECT, "SELECT", DEV_CAP_ROUND,    DEV_ICON_NONE, 0 },
	{ IN_START,  "START",  DEV_CAP_ROUND,    DEV_ICON_NONE, 0 },
	/* FN, printed over a round blank key, as on the R36S */
	{ IN_MENU,   "FN",     DEV_CAP_ROUND,    DEV_ICON_NONE, 0 },
	{ IN_VOLUP,  "VOL+",   DEV_CAP_ROCKER,   DEV_ICON_NONE, 0 },
	{ IN_VOLDN,  "VOL-",   DEV_CAP_ROCKER,   DEV_ICON_NONE, 0 },
	{ IN_POWER,  "POWER",  DEV_CAP_PILL,     DEV_ICON_NONE, 0 },
};

/* The A33's one sensor as sun8i-a33.dtsi names its zone */
static const char *const ga36_zones[] = { "cpu-thermal", NULL };

const device_profile device_profile_ga36 = {
	.id = "ga36",
	.name = "GA36-MB",
	.short_name = "GA36-MB",
	/* kernel.org's 7.2.9 with goodluckOS's drivers (plastron's
	 * board/ga36/patches/linux) */
	.kernel = "goodluckOS",
	.userdata = "ga36",
	.boot_label = "GA36BOOT",
	.screen = {
		/* 640x480 as it scans (script.bin: lcd_x 640, lcd_y 480, two DSI
		 * lanes), the R36S's 3.5 in glass at 4:3, 70 x 52.5 mm, in the
		 * R36S's body. script.bin gives no size (lcd_width and
		 * lcd_height 0): the lit area is not measured on a unit. */
		.panel_w = 640, .panel_h = 480, .turn = 0,
		.active_w_mm = 70.0f, .active_h_mm = 52.5f,
		.aspect_w = 4, .aspect_h = 3,
		.still = true,
	},
	/* The R36S's chords: no brightness keys, so FN with a volume key; Home
	 * on FN+START; the left stick moves as the d-pad */
	.chords = {
		.bright = DEV_BRIGHT_MENU_VOL,
		.menu_on_release = false,
		.lr2_taps = false,
		.home_chord = true,
		.battery_chord = false,
		.stick_dpad = true,
	},
	.input = GA36_INPUT,
	.buttons = ga36_buttons,
	.n_buttons = (int)(sizeof ga36_buttons / sizeof ga36_buttons[0]),
	/* No drawing of its own yet (docs/porting.md, step 5): the body is the
	 * R36S's, but a profile's model is never another handheld's
	 * (profile.h) */
	.model = NULL,
	.bluetooth = false,     /* no radio on the board */
	/* Lima on the Mali-400 has OpenGL ES 2.0 alone. The launcher's GPU
	 * shaders are off until they are tried on one. A core's own GPU
	 * drawing on ES 2 is on: Diatom's GPU frames make an ES 2 context
	 * where 3 is not there (port/gles_gpu.h), ParallelN64's Glide64 is
	 * ES 2 (mk/build-armhf-cores.sh), and a core that needs ES 3 has no
	 * shelf here (gpu_frames_gles2) */
	.gpu_shaders = false,
	.gpu_frames = true,
	.gpu_frames_gles2 = true,
	.coreopts = dev_coreopts_ga36,
	.speaker_mono = true,   /* one speaker, one amplifier (PH9) */
	.fn_switch = false,
	/* Two card slots (goodluckOS's TF-2 support, its tree's mmc1); the
	 * second is not read yet */
	.card_slots = 1,
	/* The port's 5 V: the AXP223's DRIVEVBUS (goodluckOS's tree:
	 * reg_drivevbus, "usb0-vbus") */
	.usb_5v = "usb0-vbus",
	.rumble = false,        /* no motor */
	.player2 = false,
	.usb_shared_port = false,
	/* Mainline sun4i-drm has no GAMMA_LUT, as on the RG35XX SP */
	.screen_colors = false,
	/* The GPIO lines its tree names, for Developer Tools' GPIO page
	 * (ga36_gpio.h) */
	.gpio = GA36_GPIO,
	.n_gpio = (int)(sizeof GA36_GPIO / sizeof GA36_GPIO[0]),
	.wifi = DEV_WIFI_NONE,
	.thermal_zones = ga36_zones,
	/* None until a unit's cutoff is measured: the level's rule alone */
	.batt_empty_mv = 0,
};

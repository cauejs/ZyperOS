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
#define RK_JACK          0
#define RK_BATTERY       "/sys/class/power_supply/axp20x-battery"
#define RK_CHARGER       "/sys/class/power_supply/axp20x-usb"
#define RK_BACKLIGHT_DIR "/sys/class/backlight/backlight"
#define RK_LINK_OWNER    "/run/usbrole"
#define RK_AUDIO_ROUTE() ga36_audio_route()
static void ga36_audio_route(void);
#define RK_AUDIO_STATE(why) ga36_audio_state(why)
static void ga36_audio_state(const char *why);

#include "pixel2.c"
#include "ga36_route.h"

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
	ctl_write(GA36_ROUTE_SPEAKER_CTL, GA36_ROUTE_SPEAKER_EN);
	ctl_write(GA36_ROUTE_AIF1_VOL_CTL, GA36_ROUTE_VOL_0DB);
	ctl_write(GA36_ROUTE_DAC_VOL_CTL, GA36_ROUTE_VOL_0DB);
	ga36_audio_state("the route written");
}

/* ---------- the sound's state, in the log ---------------------------------
 * With the route above written and accepted, the first unit still played
 * nothing (2026-12-19), and the log could not say where the sound stops.
 * Until it is found, the launcher logs, after the route and at each level
 * written (the first four times: the start's, then the volume keys pressed while music
 * plays), what `amixer contents` and the kernel's DAPM and GPIO pages would
 * show: every control of the codec with its value, each DAPM widget's power
 * (the DAC, the mixers, the headphone amplifier, "Speaker Amp"), and the
 * speaker amplifier's enable line, PH9 (gpio 233). Reads only; debugfs is
 * mounted read-only for it where it is not, as Developer Tools' GPIO page
 * does (src/devtools_gpio.c), and unmounted after. */
struct ga36_ctl_list {
	unsigned int offset, space, used, count;
	struct px_ctl_elem_id *pids;
	unsigned char reserved[50];
};
#define GA36_CTL_ELEM_LIST _IOWR('U', 0x10, struct ga36_ctl_list)
#define GA36_CTL_ELEM_READ _IOWR('U', 0x12, struct px_ctl_elem_value)
#define GA36_DEBUGFS       "/sys/kernel/debug"

static void ga36_log_controls(void)
{
	struct px_ctl_elem_id ids[128];
	struct ga36_ctl_list list;
	unsigned int i;

	memset(&list, 0, sizeof list);
	list.space = 128;
	list.pids = ids;
	if (ioctl(mixer_fd, GA36_CTL_ELEM_LIST, &list) < 0) {
		fprintf(stderr, "audio state: no control list (%s)\n", strerror(errno));
		return;
	}
	for (i = 0; i < list.used; i++) {
		struct px_ctl_elem_info info;
		struct px_ctl_elem_value v;
		char vals[96] = "";
		unsigned int c;
		size_t n = 0;

		memset(&info, 0, sizeof info);
		info.id = ids[i];
		memset(&v, 0, sizeof v);
		v.id = ids[i];
		if (ioctl(mixer_fd, PX_CTL_ELEM_INFO, &info) < 0 ||
		    ioctl(mixer_fd, GA36_CTL_ELEM_READ, &v) < 0) {
			fprintf(stderr, "audio state: '%s' unreadable (%s)\n", ids[i].name, strerror(errno));
			continue;
		}
		for (c = 0; c < info.count && c < 2 && n < sizeof vals; c++)
			n += (size_t)snprintf(vals + n, sizeof vals - n, " %ld",
			                      info.type == 3 ? (long)v.value.enumerated.item[c]
			                                     : v.value.integer.value[c]);
		fprintf(stderr, "audio state: control '%s' (type %d, %ld..%ld) =%s\n", ids[i].name,
		        info.type, info.type == 2 ? info.value.integer.min : 0,
		        info.type == 2 ? info.value.integer.max : 0, vals);
	}
}

/* Each DAPM widget's first line ("Speaker Amp: On  in 1 out 1"), every
 * component of the card */
static void ga36_log_dapm(const char *dir, int depth)
{
	DIR *d = opendir(dir);
	struct dirent *e;

	if (!d) return;
	while ((e = readdir(d))) {
		char path[512], line[160];
		struct stat st;
		FILE *f;

		if (e->d_name[0] == '.') continue;
		snprintf(path, sizeof path, "%s/%s", dir, e->d_name);
		if (stat(path, &st) != 0) continue;
		if (S_ISDIR(st.st_mode)) {
			if (depth < 3) ga36_log_dapm(path, depth + 1);
			continue;
		}
		if (!strstr(dir, "/dapm")) continue;
		f = fopen(path, "r");
		if (!f) continue;
		if (fgets(line, sizeof line, f)) {
			line[strcspn(line, "\n")] = '\0';
			fprintf(stderr, "audio state: dapm %s: %s\n", path + strlen(GA36_DEBUGFS "/asoc/"), line);
		}
		fclose(f);
	}
	closedir(d);
}

static void ga36_audio_state(const char *why)
{
	static int levels;
	bool mounted = false;
	char line[200];
	FILE *f;

	if (strcmp(why, "a level written") == 0 && ++levels > 4) return;
	fprintf(stderr, "audio state: %s\n", why);
	if (mixer_fd >= 0) ga36_log_controls();
	if (access(GA36_DEBUGFS "/asoc", R_OK) != 0 &&
	    mount("debugfs", GA36_DEBUGFS, "debugfs", MS_RDONLY, NULL) == 0)
		mounted = true;
	ga36_log_dapm(GA36_DEBUGFS "/asoc", 0);
	f = fopen(GA36_DEBUGFS "/gpio", "r");
	if (f) {
		while (fgets(line, sizeof line, f))
			if (strstr(line, "gpio-233 ") || strstr(line, "PH9") || strstr(line, "amplifier")) {
				line[strcspn(line, "\n")] = '\0';
				fprintf(stderr, "audio state: gpio %s\n", line);
			}
		fclose(f);
	} else {
		fprintf(stderr, "audio state: no %s/gpio (%s)\n", GA36_DEBUGFS, strerror(errno));
	}
	if (mounted) umount2(GA36_DEBUGFS, MNT_DETACH);
}

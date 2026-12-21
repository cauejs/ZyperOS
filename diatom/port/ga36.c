/* GA36-MB port: the GKD Pixel 2's (port/pixel2.c), whose KMS flip thread,
 * GBM and EGL path it shares, on the Allwinner A33's sun4i-drm display and
 * Mesa's Lima for its Mali-400 MP2, with the GA36-MB's keys as the launcher's
 * own table of them (ZyperOS's src/device/ga36_input.h) and its folder on the
 * card. Its panel scans 640x480 as it is seen, so pixel2.c's turn is none.
 *
 * Two sticks (RK_STICKS 1), goodluckOS's driver's ABS_X/ABS_Y and
 * ABS_RX/ABS_RY, 0 to 255, with the launcher's dead middle.
 *
 * Its headphone jack is the A33's headset detector (plastron's board/ga36
 * kernel patch 0110), read as the Pixel 2's, and the card's "Speaker
 * Switch" follows it (RK_JACK_SPEAKER_CTL), off with headphones in, as the
 * launcher's (ZyperOS's src/device/ga36.c).
 *
 * No DDR ceiling (RK_DMC 0): no DMC devfreq on the A33.
 *
 * Its GPU is Lima's gpu@1c40000 with mainline's three OPPs (ZyperOS's
 * src/device/ga36_gpu.h). The CPU's Medium and Light ceilings are the Pixel
 * 2's 1008 and 816 MHz, both OPPs of the A33's table (sun8i-a33.dtsi).
 *
 * Its On-Screen Stats read the A33's one zone, cpu-thermal, and the AXP223's
 * battery.
 *
 * Its levels are the A33 codec's headphone amplifier, which the speaker
 * hangs off too, and its pwm-backlight's 0..255 (ZyperOS's
 * src/device/ga36_levels.h). Its 2 dB headroom is the RK817's figure, a
 * conservative start on this codec, not a measurement.
 *
 * Lima has OpenGL ES 2.0 alone, and pixel2.c's gl_start finds no 3.0 config
 * here: the picture is drawn on 2.0 (port/gles_compat.h). Asking for 3.0
 * alone, the first build drew nothing and every game exited at start
 * ("no ARGB8888 EGL config", 2026-12-19). A core's own GPU drawing is on
 * for a core that draws on ES 2 (the N64's ParallelN64): its context is
 * 2.0 too (port/gles_gpu.h), and a core that needs ES 3 has no shelf here
 * (the profile's gpu_frames_gles2). The launcher's GPU shaders stay off
 * (gpu_shaders).
 *
 * Its playback route (RK_AUDIO_ROUTE, ZyperOS's src/device/ga36_route.h):
 * the A33 codec comes up with the DAC, the output mixers and the headphone
 * amplifier switched off, and the speaker hangs off that amplifier. Written
 * once after the mixer opens, the same as the launcher's. */
#define RK_PORT          "ga36"
#include "../../src/device/ga36_input.h"
#include "../../src/device/ga36_gpu.h"
#include "../../src/device/ga36_route.h"
#define RK_KEYS          GA36_KEYS
#define RK_STICKS        1
#define RK_STICK_DEAD    GA36_STICK_DEAD
#define RK_JACK_SPEAKER_CTL GA36_ROUTE_SPEAKER_CTL
#define RK_DMC           0

/* The launcher's windows and controls (src/device/ga36_levels.h), here as
 * the numbers pixel2.c takes, as the Smart Pro S's port gives its own */
#define RK_LEVELS        1
#define SPK_ATT_TOP      0
#define SPK_ATT_BOTTOM   36
#define HP_ATT_TOP       5
#define HP_ATT_BOTTOM    62
#define RK_GAIN_CTL      "Headphone Playback Volume"
#define RK_GAIN_RAW_MAX  63
#define RK_BACKLIGHT     "/sys/class/backlight/backlight/brightness"
#define RK_BRIGHT_LADDER { 17, 22, 28, 36, 46, 58, 74, 95, 122, 156, 199, 255 }

#define RK_GPU_NODE      GA36_GPU_NODE
#define RK_GPU_LIGHT     GA36_GPU_LIGHT
#define RK_GPU_MEDIUM    GA36_GPU_MEDIUM
#define RK_GPU_TOP       GA36_GPU_HIGHEST

#define RK_HUD_ZONE_A    "cpu-thermal"
#define RK_HUD_ZONE_B    "cpu-thermal"
#define RK_HUD_BATTERY   "/sys/class/power_supply/axp20x-battery/capacity"
#define RK_AUDIO_ROUTE() ga36_audio_route()
static void ga36_audio_route(void);

#include "pixel2.c"

/* An enumerated control's items, both channels: ctl_io fills the value
 * union's integer member, which only lines up with the enumerated one where
 * long and unsigned int are the same size, so this writes the member the
 * kernel reads for an enumerated control. */
static void ctl_enum_write(const char *name, unsigned int item)
{
	struct dm_ctl_elem_value v;

	if (g_mixer_fd < 0) return;
	memset(&v, 0, sizeof v);
	v.id.iface = 2;                                 /* SNDRV_CTL_ELEM_IFACE_MIXER */
	snprintf((char *)v.id.name, sizeof v.id.name, "%s", name);
	v.value.enumerated.item[0] = item;
	v.value.enumerated.item[1] = item;
	if (ioctl(g_mixer_fd, DM_CTL_ELEM_WRITE, &v) < 0)
		port_logf(DIATOM_LOG_WARN, RK_PORT ": mixer rejected '%s' = item %u",
		          name, item);
}

/* The A33 codec's route, from the DAC to the headphone amplifier the
 * speaker hangs off; a rejection is logged and the rest is still written */
static void ga36_audio_route(void)
{
	long v;

	v = GA36_ROUTE_AIF1_DAC_EN;
	ctl_io(GA36_ROUTE_AIF1_DAC_CTL, &v, 1);
	v = GA36_ROUTE_MIXER_DAC_EN;
	ctl_io(GA36_ROUTE_MIXER_DAC_CTL, &v, 1);
	ctl_enum_write(GA36_ROUTE_HP_SOURCE_CTL, GA36_ROUTE_HP_SOURCE_MIXER);
	v = GA36_ROUTE_HP_SWITCH_EN;
	ctl_io(GA36_ROUTE_HP_SWITCH_CTL, &v, 1);
	v = GA36_ROUTE_VOL_0DB;
	ctl_io(GA36_ROUTE_AIF1_VOL_CTL, &v, 1);
	ctl_io(GA36_ROUTE_DAC_VOL_CTL, &v, 1);
}

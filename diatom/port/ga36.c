/* GA36-MB port: the GKD Pixel 2's (port/pixel2.c), whose KMS flip thread,
 * GBM and EGL path it shares, on the Allwinner A33's sun4i-drm display and
 * Mesa's Lima for its Mali-400 MP2, with the GA36-MB's keys as the launcher's
 * own table of them (ZyperOS's src/device/ga36_input.h) and its folder on the
 * card. Its panel scans 640x480 as it is seen, so pixel2.c's turn is none.
 *
 * Two sticks (RK_STICKS 1), goodluckOS's driver's ABS_X/ABS_Y and
 * ABS_RX/ABS_RY, 0 to 255, with the launcher's dead middle.
 *
 * No headphone jack read (RK_JACK 0): goodluckOS's tree has no jack detect.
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
 * Lima has OpenGL ES 2.0 alone: a GPU path that asks for ES 3 finds no
 * context here (the profile's gpu_shaders and gpu_frames are off). */
#define RK_PORT          "ga36"
#include "../../src/device/ga36_input.h"
#include "../../src/device/ga36_gpu.h"
#define RK_KEYS          GA36_KEYS
#define RK_STICKS        1
#define RK_STICK_DEAD    GA36_STICK_DEAD
#define RK_JACK          0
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

#include "pixel2.c"

/* SPDX-License-Identifier: GPL-3.0-only */
#ifndef ZYPEROS_GA36_ROUTE_H
#define ZYPEROS_GA36_ROUTE_H

/* The GA36-MB's playback route, written once after the mixer opens, by the
 * launcher (src/device/ga36.c) and by Diatom (diatom/port/ga36.c), as the
 * RG35XX SP writes its own (rg35xxsp_levels.h).
 *
 * The A33 codec's driver in mainline Linux (sound/soc/sunxi/sun8i-codec.c
 * and sun8i-codec-analog.c) gives these registers no defaults and never
 * writes them, so they keep the chip's reset values, all 0: DAC_MXR_SRC
 * (0x130) takes no source into the DAC, the analog output mixers (LOMIXSC,
 * ROMIXSC) take nothing from it, and DAC_PA_SRC mutes the headphone
 * amplifier (LHPPAMUTE and RHPPAMUTE, 1 unmuted) with its source on the DAC.
 * The speaker's amplifier (PH9, the stock script.bin's audio_pa_ctrl) takes
 * the headphone amplifier's HP (plastron's board/ga36/dts/ga36mb-a33.dtsi),
 * so with these at reset nothing is heard on either, however the level is
 * set.
 *
 * The values are goodluckOS's for this board (CodeZombie/goodluckOS
 * b0ced460: rootfs/board/my-device/rootfs-overlay/var/lib/alsa/asound.state,
 * restored by its S40alsa, and its audio-output.sh for the speaker pin):
 * both AIF1 slot 0 channels into the DAC, the DAC into both output mixers,
 * the headphone amplifier unmuted and fed from those mixers. The speaker pin
 * is not part of it: it follows the headphone jack, off with headphones in
 * (RK_JACK_SPEAKER_CTL in src/device/ga36.c and diatom/port/ga36.c).
 *
 * And the two digital volumes in front of the DAC, "AIF1 DA0 Playback
 * Volume" (AIF1_VOL_CTRL3, 0x50) and "DAC Playback Volume" (DAC_VOL_CTRL,
 * 0x124): the chip resets them to 0xA0, 0 dB, but the driver's register
 * cache is REGCACHE_FLAT with no defaults (sun8i_codec_regmap_config; the
 * kernel says "using zero-initialized flat cache" at probe), and the
 * codec's runtime resume, before each playback, writes that cache back to
 * the chip (regcache_mark_dirty at suspend, regcache_sync at resume). A
 * register no one has written is written 0, which on these two is the
 * TLV's mute step (sun8i_codec_vol_scale: -120 dB, mute at 0). The first
 * unit showed it: with the whole DAPM path on, PH9 high and the playback
 * route as above, both read 0 and nothing was heard (2026-12-19).
 * goodluckOS's asound.state writes them (179 and 125); written here to the
 * chip's own reset, 160 (0 dB), since ZyperOS's level windows
 * (ga36_levels.h) are in dB from 0 dB on "Headphone Playback Volume". */
#define GA36_ROUTE_AIF1_VOL_CTL   "AIF1 DA0 Playback Volume"
#define GA36_ROUTE_DAC_VOL_CTL    "DAC Playback Volume"
#define GA36_ROUTE_VOL_0DB        160
#define GA36_ROUTE_AIF1_DAC_CTL   "AIF1 Slot 0 Digital DAC Playback Switch"
#define GA36_ROUTE_AIF1_DAC_EN    1
#define GA36_ROUTE_MIXER_DAC_CTL  "DAC Playback Switch"
#define GA36_ROUTE_MIXER_DAC_EN   1
#define GA36_ROUTE_HP_SWITCH_CTL  "Headphone Playback Switch"
#define GA36_ROUTE_HP_SWITCH_EN   1
#define GA36_ROUTE_SPEAKER_CTL    "Speaker Switch"
/* An enumerated control: items "DAC" (0) and "Mixer" (1),
 * sun8i_codec_hp_src_enum_text */
#define GA36_ROUTE_HP_SOURCE_CTL  "Headphone Source Playback Route"
#define GA36_ROUTE_HP_SOURCE_MIXER 1

#endif

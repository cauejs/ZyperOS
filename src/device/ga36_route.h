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
 * the headphone amplifier unmuted and fed from those mixers, the speaker pin
 * connected. Its asound.state also raises "AIF1 DA0 Playback Volume" to 179;
 * that stays at its reset 0 dB here, since ZyperOS's level windows
 * (ga36_levels.h) are in dB from 0 dB on "Headphone Playback Volume". */
#define GA36_ROUTE_AIF1_DAC_CTL   "AIF1 Slot 0 Digital DAC Playback Switch"
#define GA36_ROUTE_AIF1_DAC_EN    1
#define GA36_ROUTE_MIXER_DAC_CTL  "DAC Playback Switch"
#define GA36_ROUTE_MIXER_DAC_EN   1
#define GA36_ROUTE_HP_SWITCH_CTL  "Headphone Playback Switch"
#define GA36_ROUTE_HP_SWITCH_EN   1
#define GA36_ROUTE_SPEAKER_CTL    "Speaker Switch"
#define GA36_ROUTE_SPEAKER_EN     1
/* An enumerated control: items "DAC" (0) and "Mixer" (1),
 * sun8i_codec_hp_src_enum_text */
#define GA36_ROUTE_HP_SOURCE_CTL  "Headphone Source Playback Route"
#define GA36_ROUTE_HP_SOURCE_MIXER 1

#endif

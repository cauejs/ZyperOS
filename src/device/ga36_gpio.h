/* SPDX-License-Identifier: GPL-3.0-only */
#ifndef ZYPEROS_GA36_GPIO_H
#define ZYPEROS_GA36_GPIO_H

/* The GA36-MB's GPIO lines (src/device/devgpio.h), as goodluckOS's tree
 * names them (plastron's board/ga36/dts/ga36mb.dtsi and ga36mb-a33.dtsi):
 * the gamepad's 17 keys, each active low, which goodluckOS's driver polls
 * (ga36mb-gamepad, its node serial-gamepad under UART1; the tree gives no
 * pull, the pins' default), the red LED, the speaker's amplifier, the
 * panel's reset, the card's detect and the USB port's ID pin. The blue LED
 * is on the PL bank's own controller (r_pio PL4), which this table's
 * numbering (port x 32 + pin on the main one) does not name; POWER is the
 * AXP223's key and the volume keys the LRADC's, no GPIO. */
#include "devgpio.h"

static const dev_gpio GA36_GPIO[] = {
	{ 137, "PE9",  "dpad-up-gpios",     DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_UP },
	{ 136, "PE8",  "dpad-down-gpios",   DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_DOWN },
	{ 135, "PE7",  "dpad-left-gpios",   DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_LEFT },
	{ 134, "PE6",  "dpad-right-gpios",  DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_RIGHT },
	{ 140, "PE12", "btn-a-gpios",       DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_ACCEPT },
	{ 141, "PE13", "btn-b-gpios",       DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_BACK },
	{ 139, "PE11", "btn-x-gpios",       DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_X },
	{ 138, "PE10", "btn-y-gpios",       DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_Y },
	{ 145, "PE17", "btn-rb-gpios",      DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_R1 },
	{ 144, "PE16", "btn-rt-gpios",      DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_R2 },
	{ 143, "PE15", "btn-lb-gpios",      DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_L1 },
	{ 142, "PE14", "btn-lt-gpios",      DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_L2 },
	{  34, "PB2",  "btn-thumbr-gpios",  DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_R3 },
	{  35, "PB3",  "btn-thumbl-gpios",  DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_L3 },
	{ 132, "PE4",  "btn-start-gpios",   DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_START },
	{ 133, "PE5",  "btn-select-gpios",  DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_SELECT },
	{ 129, "PE1",  "btn-fn-gpios",      DEV_GPIO_KEYS, false, true, DEV_PULL_NONE, "serial-gamepad", IN_MENU },
	{ 205, "PG13", "led-red",           DEV_GPIO_LIGHTS, true, false, DEV_PULL_NONE, "gpio-leds", IN_NONE },
	{ 233, "PH9",  "audio-amplifier",   DEV_GPIO_POWER, true, false, DEV_PULL_NONE, "simple-audio-amplifier", IN_NONE },
	{ 231, "PH7",  "panel reset",       DEV_GPIO_OTHER, true, true, DEV_PULL_NONE, "boe,jd9366", IN_NONE },
	{  36, "PB4",  "mmc0 cd-gpios",     DEV_GPIO_OTHER, false, true, DEV_PULL_NONE, "sunxi-mmc", IN_NONE },
	{ 232, "PH8",  "usb0_id_det-gpios", DEV_GPIO_OTHER, false, false, DEV_PULL_NONE, "sun4i-usb-phy", IN_NONE },
};

#endif

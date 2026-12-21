# The GA36-MB's part of boot.scr, before board/zyperos/bootstate.cmd (which
# slot boots) and board/ga36/boot-slot.cmd (the slot's kernel, initramfs and
# device tree): what board/zyperos/post-image-slots.sh puts in front of them.
# The RG35XX SP's (board/rg35xxsp/boot-prelude.cmd), with the A33's
# addresses and the GA36's two panels.

# No wait before the boot command (the fragment's BOOTDELAY is 0 already,
# and an env saved on the card could carry another value)
setenv bootdelay 0

# Where bootstate.cmd reads and writes: the boot partition, partition 1 of
# the SD card (mmc 0), as distro boot sets them when it finds boot.scr
setenv devtype mmc
setenv devnum 0
setenv distro_bootpart 1

# No charger starts the GA36: U-Boot powers it off again when a plug alone
# brought it up (CONFIG_AXP_DISABLE_BOOT_ON_POWERON, board/ga36/u-boot/
# u-boot-ga36.fragment), so a start here is the power button's and is
# counted by bootstate.cmd's trial, as on the RG35XX SP
setenv zy_charge 0

# The panel: GA36-MB units come with one of two JD9366 panels and nothing on
# the board tells them apart (docs/devices/ga36.md, "The panel"). Both trees
# are on the card; panel 1 is the default, and ga36-boot.txt on the boot
# partition picks the other with zy_panel=2. Loaded where the kernel goes
# next: nothing else is there yet.
setenv zy_panel_default 1
if load ${devtype} ${devnum}:${distro_bootpart} ${kernel_addr_r} /ga36-boot.txt; then
	env import -t ${kernel_addr_r} ${filesize}
fi
if test -z "${zy_panel}"; then
	setenv zy_panel ${zy_panel_default}
fi
if test "${zy_panel}" = "2"; then
	setenv zy_dtb ga36-panel2.dtb
else
	setenv zy_dtb ga36-panel1.dtb
fi

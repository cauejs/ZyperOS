# The GA36-MB's load and boot, after board/zyperos/bootstate.cmd chose
# ${slot} (a or b) and ${zy_part} (root A's partition 2 or root B's 4): the
# RG35XX SP's (board/rg35xxsp/boot-slot.cmd) for a 32-bit kernel. The
# slot's kernel is a zImage under the name Image, the name System Update
# writes a slot's kernel under (ZyperOS's docs/updates.md), started with
# bootz; U-Boot's own sun8i addresses: the zImage at 0x42000000 unpacks
# itself to 0x40008000 and its 17.6 MB end well below it, the tree at
# 0x43000000, the initramfs at 0x43400000. The initramfs is rootswitch
# (/rdinit), which mounts ${zy_part} as the root. The kernel's other
# arguments are the ones its own line had when the stock loader started it
# (linux-ga36.fragment before the slots).
#
# One slot's load and boot, in a variable so the other slot can follow it,
# as the SP's: a boot command that returns has failed.
setenv zy_slot_boot 'if load ${devtype} ${devnum}:${distro_bootpart} ${kernel_addr_r} /${slot}/Image &&
   load ${devtype} ${devnum}:${distro_bootpart} ${ramdisk_addr_r} /${slot}/initramfs.cpio.gz && setenv rdsize ${filesize} &&
   load ${devtype} ${devnum}:${distro_bootpart} ${fdt_addr_r} /${slot}/${zy_dtb}; then
	setenv bootargs "console=ttyS1,115200 loglevel=1 rdinit=/rdinit cma=64M coherent_pool=4m zyperos.root=/dev/mmcblk0p${zy_part} zyperos.slot=${slot} zyperos.trial=${trial} ${zy_theme}"
	bootz ${kernel_addr_r} ${ramdisk_addr_r}:${rdsize} ${fdt_addr_r}
fi'
run zy_slot_boot
echo "boot: slot ${slot} did not boot"
if test "${slot}" = "a"; then setenv slot b; setenv zy_part 4; else setenv slot a; setenv zy_part 2; fi
run zy_slot_boot
echo "boot: slot ${slot} did not boot"
echo "boot: neither slot booted"

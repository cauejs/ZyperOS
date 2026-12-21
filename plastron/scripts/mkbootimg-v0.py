#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""An Android boot image, header version 0, as AOSP's mkbootimg writes it
(system/tools/mkbootimg: boot_img_hdr_v0), for the GA36-MB's BSP U-Boot,
which loads one from the card (board/ga36/genimage.cfg).

    mkbootimg-v0.py KERNEL RAMDISK OUT

The addresses are mkbootimg's defaults over --base 0x40000000, the A33's
RAM, the ones goodluckOS's image uses (--base 0x40000000 --board sun8i
--pagesize 2048) and the stock card's own boot image has at sector 172032:
kernel 0x40008000, second 0x40f00000, tags 0x40000100. All but the
ramdisk's: mkbootimg's 0x41000000 is 16 MiB above the kernel's load
address, and the kernel this board builds is bigger than that once
decompressed (7.2.9 with board/ga36's config: _text 0xc0008000 to _end
0xc11224c4, 17.6 MiB), so the decompressor would write over the initramfs.
goodluckOS's ramdisk is empty and the stock kernel smaller, so neither
meets it. The ramdisk goes where Linux's Documentation/arch/arm/booting.rst
says an initramfs is safe, just above the 128 MiB boundary from the start
of RAM: 0x48000000, inside the A33's 512 MiB and its low-memory mapping.
No command line: the kernel's own is forced (board/ga36/linux-ga36.fragment).
"""
import hashlib
import struct
import sys

BASE = 0x40000000
PAGE = 2048
# Above 128 MiB, past the decompressed kernel (the docstring)
RAMDISK = 0x08000000


def pad(n):
    return (PAGE - n % PAGE) % PAGE


def main():
    kernel, ramdisk, out = sys.argv[1:4]
    k = open(kernel, "rb").read()
    r = open(ramdisk, "rb").read()
    sha = hashlib.sha1()
    for blob in (k, r, b""):
        sha.update(blob)
        sha.update(struct.pack("<I", len(blob)))
    ident = sha.digest() + bytes(12)
    hdr = struct.pack("<8s10I16s512s32s1024s", b"ANDROID!",
                      len(k), BASE + 0x00008000,
                      len(r), BASE + RAMDISK,
                      0, BASE + 0x00f00000,
                      BASE + 0x00000100, PAGE, 0, 0,
                      b"sun8i", b"", ident, b"")
    with open(out, "wb") as f:
        f.write(hdr + bytes(pad(len(hdr))))
        f.write(k + bytes(pad(len(k))))
        f.write(r + bytes(pad(len(r))))


if __name__ == "__main__":
    main()

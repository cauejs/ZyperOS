CHECKS += check-ga36-boot
#| the GA36-MB's boot (`board/ga36/boot-prelude.cmd` and `boot-slot.cmd`) run the way U-Boot runs
#| it, the few commands it uses stubbed over a made-up card: panel 1's tree with the card's own
#| `ga36-boot.txt`, with none, and for a value it does not know, panel 2's for `zy_panel=2`; a whole
#| slot boots its zImage with `bootz`; a slot whose `Image` is missing falls back to the other one
#| with that slot's root and slot on the kernel's line; a card with neither slot boots nothing

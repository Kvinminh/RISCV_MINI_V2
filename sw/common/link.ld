/* IMEM và SRAM là hai bộ nhớ riêng. SRAM lặp địa chỉ trong vùng 0x0xxx_xxxx,
   nên RAM đặt ở 0x0001_0000 để không trùng địa chỉ với mã lệnh trong ELF. */
OUTPUT_ARCH(riscv)
ENTRY(_start)
MEMORY {
    IMEM (rx) : ORIGIN = 0x00000000, LENGTH = 16K
    RAM  (rw) : ORIGIN = 0x00010000, LENGTH = 16K - 16
}
_stack_top = 0x00013FF0;
tohost     = 0x00013FF0;
SECTIONS {
    .text : { *(.text.init) *(.text .text.*) } > IMEM
    .data : { *(.data .data.* .sdata .sdata.*) *(.rodata .rodata.* .srodata .srodata.*) . = ALIGN(4); } > RAM
    .bss (NOLOAD) : { __bss_start = .; *(.sbss .sbss.* .bss .bss.* COMMON) . = ALIGN(4); __bss_end = .; } > RAM
    ASSERT(__bss_end + 1K <= _stack_top, "RAM khong con du 1KB cho stack")
}

# Khởi động: đặt stack, xóa .bss, gọi main, báo kết quả qua tohost
    .section .text.init
    .globl _start
_start:
    la   sp, _stack_top
    la   t0, __bss_start
    la   t1, __bss_end
1:  bgeu t0, t1, 2f
    sw   zero, 0(t0)
    addi t0, t0, 4
    j    1b
2:  call main
    slli a0, a0, 1          # main trả 0 -> tohost = 1 (PASS)
    ori  a0, a0, 1
    la   t0, tohost
    sw   a0, 0(t0)
3:  j    3b

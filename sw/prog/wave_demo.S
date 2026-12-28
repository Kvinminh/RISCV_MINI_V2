# Ba tình huống hay gặp nhất của pipeline, dùng để xem sóng (make wave-demo)
    .data
value: .word 5
    .text
    .globl main
main:
    la   t0, value
    nop
    nop
    nop
load_use:                       # lệnh sau cần ngay dữ liệu của load -> stall 1 chu kỳ
    lw   a1, 0(t0)
    addi a2, a1, 1
    nop
    nop
    nop
forwarding:                     # a3, a4 chưa ghi vào regfile -> lấy từ MEM và WB
    addi a3, zero, 7
    addi a4, a3, 1
    add  a5, a3, a4
    nop
    nop
    nop
branch_taken:                   # lệnh ngay sau branch đã được nạp -> phải xóa
    beq  a3, a3, target
    addi a6, zero, 99
    nop
target:
    addi a7, zero, 3
    nop
    nop
    nop
    # Tự kiểm tra: a2 = 6, a5 = 15, a7 = 3
    li   t1, 6
    li   a0, 1
    bne  a2, t1, 1f
    li   t1, 15
    li   a0, 2
    bne  a5, t1, 1f
    li   t1, 3
    li   a0, 3
    bne  a7, t1, 1f
    li   a0, 0
1:  ret

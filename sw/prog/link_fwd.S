# Đích của JAL/JALR đọc ngay thanh ghi link: MEM phải forward pc+4, không phải địa chỉ đích
    .globl main
main:
    mv   s0, ra
    la   t0, 1f
    jal  ra, 2f
1:  li   a0, 1              # mã lỗi 1: JAL
    j    9f
2:  beq  ra, t0, 3f
    j    1b
3:  la   t0, 4f
    la   t1, 5f
    jalr ra, t1, 0
4:  li   a0, 2              # mã lỗi 2: JALR
    j    9f
5:  beq  ra, t0, 6f
    j    4b
6:  li   a0, 0
9:  mv   ra, s0
    ret

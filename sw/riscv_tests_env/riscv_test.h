// Môi trường tối giản cho riscv-tests: core chưa có CSR/ECALL,
// nên bỏ phần khởi tạo CSR và báo kết quả bằng store vào tohost.
#ifndef RISCV_TEST_H
#define RISCV_TEST_H

#define RVTEST_RV32U
#define RVTEST_RV64U
#define TESTNUM gp

#define RVTEST_CODE_BEGIN       \
    .section .text.init;        \
    .globl _start;              \
_start:                         \
    li TESTNUM, 0;

#define RVTEST_CODE_END

#define RVTEST_PASS             \
    li t0, 1;                   \
    la t1, tohost;              \
    sw t0, 0(t1);               \
1:  j 1b;

// tohost = (số thứ tự test case sai << 1) | 1
#define RVTEST_FAIL             \
    slli t0, TESTNUM, 1;        \
    ori t0, t0, 1;              \
    la t1, tohost;              \
    sw t0, 0(t1);               \
1:  j 1b;

#define EXTRA_DATA
#define RVTEST_DATA_BEGIN .align 4; .global begin_signature; begin_signature:
#define RVTEST_DATA_END   .align 4; .global end_signature; end_signature:
#endif

// SoC tối giản: core + IMEM + SRAM + UART.
//   IMEM : nạp từ program.mem, địa chỉ bắt đầu 0x0000_0000
//   SRAM : 0x0xxx_xxxx, lặp lại theo dung lượng (phần mềm dùng từ 0x0001_0000)
//   UART : 0x4000_0000, ghi 1 byte để gửi
module riscv_top
    import ctrl_pkg::*;
    import core_pkg::*;
#(
    parameter int IMEM_WORDS = 1024,
    parameter int SRAM_WORDS = 1024
)
(
    input  logic       clk,
    input  logic       rst_n,
    output logic [7:0] uart_tx_data_o,
    output logic       uart_tx_valid_o
);
    logic [XLEN-1:0] imem_addr, imem_ins;
    logic [XLEN-1:0] dmem_addr;
    dev_sel_e        dev_sel;
    logic [31:0]     sram_rdata, sram_wdata, uart_rdata;
    logic [3:0]      sram_mask;
    logic            sram_we;

    riscv_core u_core (
        .clk             (clk),
        .rst_n           (rst_n),
        .imem_addr_o     (imem_addr),
        .imem_ins_i      (imem_ins),
        .dmem_addr_o     (dmem_addr),
        .dev_sel_o       (dev_sel),
        .sram_rdata_i    (sram_rdata),
        .sram_wdata_o    (sram_wdata),
        .sram_mask_o     (sram_mask),
        .sram_we_o       (sram_we),
        .uart_rdata_i    (uart_rdata),
        .uart_tx_data_o  (uart_tx_data_o),
        .uart_tx_valid_o (uart_tx_valid_o)
    );

    imem #(.IMEM_DEPTH(IMEM_WORDS)) u_imem (
        .pc_cur_i (imem_addr),
        .ins_o    (imem_ins)
    );

    sram #(.DEPTH(SRAM_WORDS)) u_sram (
        .clk          (clk),
        .addr         (dmem_addr),
        .sram_wdata_i (sram_wdata),
        .sram_mask_i  (sram_mask),
        .sram_we_i    (sram_we),
        .dev_sel_i    (dev_sel),
        .rdata_o      (sram_rdata)
    );

    uart u_uart (
        .clk          (clk),
        .tx_data_i    (uart_tx_data_o),
        .tx_valid_i   (uart_tx_valid_o),
        .uart_rdata_o (uart_rdata)
    );
endmodule

// interface mem_stage_if( logic clk);
//     ex_mem_reg_t  reg_mem;

//     // Read data từ memory/peripheral bên ngoài
//     logic [31:0]  sram_rdata;
//     logic [31:0]  uart_rdata;
    
//     dev_sel_e    dev_sel;

//     mem_wb_reg_t  mem_reg;
//     fornfo_t    for_mem_reg;

//     // Store s
//     logic [31:0]  sram_wdata;
//     logic [3:0]   sram_mask;
//     logic         sram_we;
//     logic [7:0]   uart_tx_data;
//     logic         uart_tx_valid;

//     // data trong dut 

//     logic [3:0] mask;
//     logic [31:0] mem_rdata_raw;
//     logic [31:0] mem_rdata;


//     clocking drv_cb @(posedge clk);
//         default input #1step output #1;
//         output reg_mem,sram_rdata,uart_rdata;
//     endclocking


//     clocking mon_cb@(posedge clk);
//         default input #1step output #1;
//         input reg_mem,sram_rdata,uart_rdata;
//         input dev_sel,mem_reg,for_mem_reg;
//         input sram_wdata,sram_mask,sram_we,uart_tx_data,uart_tx_valid;
//         input mask, mem_rdata_raw,mem_rdata;
//     endclocking

//     modport DRV ( clocking drv_cb, input clk);
//     modport MON ( clocking mon_cb, input clk);
// endinterface



import core_pkg::*;
import ctrl_pkg::*;
import isa_pkg::*;

interface mem_stage_if (input logic clk);

    // Input vào DUT
    ex_mem_reg_t  reg_mem;
    logic [31:0]  sram_rdata;
    logic [31:0]  uart_rdata;

    // Output từ DUT
    dev_sel_e     dev_sel;
    mem_wb_reg_t  mem_reg;
    for_info_t    for_mem_reg;

    logic [31:0]  sram_wdata;
    logic [3:0]   sram_mask;
    logic         sram_we;
    logic [7:0]   uart_tx_data;
    logic         uart_tx_valid;

    // Probe nội bộ
    logic [3:0]   mask;
    logic [31:0]  mem_rdata_raw;
    logic [31:0]  mem_rdata;

    // RTL hiện chưa có port này. Tie 0 ở top. Chỉ bật CHK_MISALIGN khi đã thêm port.
    logic         trap_misaligned;

    clocking drv_cb @(posedge clk);
        default input #1step output #1;
        output reg_mem, sram_rdata, uart_rdata;
    endclocking

    clocking mon_cb @(posedge clk);
        default input #1step output #1;
        input reg_mem, sram_rdata, uart_rdata;
        input dev_sel, mem_reg, for_mem_reg;
        input sram_wdata, sram_mask, sram_we, uart_tx_data, uart_tx_valid;
        input mask, mem_rdata_raw, mem_rdata;
        input trap_misaligned;
    endclocking

    modport DRV (clocking drv_cb, input clk);
    modport MON (clocking mon_cb, input clk);

endinterface
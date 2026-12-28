// Toàn bộ output của DUT gom lại, để so sánh một lần
typedef struct packed {
    dev_sel_e        dev_sel;
    mem_wb_reg_t     mem_reg;
    for_info_t       for_mem_reg;
    logic [XLEN-1:0] sram_wdata;
    logic [3:0]      sram_mask;
    logic            sram_we;
    logic [7:0]      uart_tx_data;
    logic            uart_tx_valid;
} mem_stage_out_t;
// Vùng địa chỉ
typedef enum { MEM_SRAM, MEM_UART, MEM_GPIO, MEM_UNMAP } MEM_region_e;
class mem_stage_txn;
    // ---- input, được random ----
    rand ex_mem_reg_t     reg_mem;
    rand logic [XLEN-1:0] sram_rdata;
    rand logic [XLEN-1:0] uart_rdata;
    rand MEM_region_e region;       // vùng địa chỉ, chỉ dùng để random
    // ---- output của DUT, monitor điền ----
    mem_stage_out_t out;

    // ---- KQ do ref model tính ----
    mem_stage_out_t expected;

    // ---- KQ viết tay, chỉ direct test dùng ----
    string    name        = "RANDOM";
    bit       has_direct  = 0;
    mem_stage_out_t direct;
    mem_stage_out_t direct_mask = '1;      // bit = 0: VR này không quan tâm bit đó

    constraint c_data {
        sram_rdata dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
        uart_rdata dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
        reg_mem.rs2_data dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
    }
    constraint c_region {
        (region == MEM_SRAM)  -> reg_mem.alu[31:12] == 20'h00000;                       // 4KB SRAM
        (region == MEM_UART)  -> reg_mem.alu[31:12] == 20'h40000;
        (region == MEM_GPIO)  -> reg_mem.alu[31:12] == 20'h40001;
        (region == MEM_UNMAP) -> reg_mem.alu[31:12] inside {20'h10000, 20'h40002, 20'h80000, 20'hF0000};
        solve region before reg_mem;
    }
    // Truy cập lệch địa chỉ không được hỗ trợ nên không sinh ra
    constraint c_align {
        (reg_mem.f3 inside {F3_001, F3_101}) -> reg_mem.alu[0] == 0;
        (reg_mem.f3 == F3_010)               -> reg_mem.alu[1:0] == 0;
    }
    constraint c_op {
        reg_mem.f3 inside {F3_000, F3_001, F3_010, F3_100, F3_101};
        !(reg_mem.mem_ctrl.dmem_re && reg_mem.mem_ctrl.dmem_wri);
        reg_mem.mem_ctrl.dmem_wri -> reg_mem.f3 inside {F3_000, F3_001, F3_010};
        reg_mem.extension == (reg_mem.f3 inside {F3_000, F3_001, F3_010});
    }

    function void copy(mem_stage_txn rhs);
        if (rhs == null) return;
        reg_mem = rhs.reg_mem;
        sram_rdata = rhs.sram_rdata;
        uart_rdata = rhs.uart_rdata;
        out         = rhs.out;
        expected    = rhs.expected;
        name        = rhs.name;
        has_direct  = rhs.has_direct;
        direct      = rhs.direct;
        direct_mask = rhs.direct_mask;
    endfunction

    function mem_stage_txn clone();
        mem_stage_txn t = new();
        t.copy(this);
        return t;
    endfunction

    // 1 nếu input của hai txn giống hệt nhau
    function bit same_in(mem_stage_txn rhs);
        return {reg_mem, sram_rdata, uart_rdata} === {rhs.reg_mem, rhs.sram_rdata, rhs.uart_rdata};
    endfunction

    function string cover2string();
        return $sformatf("%s: reg_mem=%0h sram_rdata=%0h uart_rdata=%0h",
                         name, reg_mem, sram_rdata, uart_rdata);
    endfunction
endclass

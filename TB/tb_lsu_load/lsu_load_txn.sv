// Toàn bộ output của DUT gom lại, để so sánh một lần
typedef struct packed {
    logic [3:0]      mask;
    dev_sel_e        dev_sel;
    logic [XLEN-1:0] rdata_raw;
    logic [XLEN-1:0] mem_rdata;
} lsu_load_out_t;
// Vùng địa chỉ
typedef enum { LD_SRAM, LD_UART, LD_GPIO, LD_UNMAP } LD_region_e;
class lsu_load_txn;
    // ---- input, được random ----
    rand f3_e             f3;
    rand logic [XLEN-1:0] addr;
    rand logic            mem_re;
    rand logic            mem_wri;
    rand logic            extension;
    rand logic [XLEN-1:0] sram_rdata;
    rand logic [XLEN-1:0] uart_rdata;
    rand LD_region_e region;        // vùng địa chỉ, chỉ dùng để random
    // ---- output của DUT, monitor điền ----
    lsu_load_out_t out;

    // ---- KQ do ref model tính ----
    lsu_load_out_t expected;

    // ---- KQ viết tay, chỉ direct test dùng ----
    string    name        = "RANDOM";
    bit       has_direct  = 0;
    lsu_load_out_t direct;
    lsu_load_out_t direct_mask = '1;      // bit = 0: VR này không quan tâm bit đó

    constraint c_data {
        sram_rdata dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
        uart_rdata dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
    }
    constraint c_region {
        (region == LD_SRAM)  -> addr[31:12] == 20'h00000;                       // 4KB SRAM
        (region == LD_UART)  -> addr[31:12] == 20'h40000;
        (region == LD_GPIO)  -> addr[31:12] == 20'h40001;
        (region == LD_UNMAP) -> addr[31:12] inside {20'h10000, 20'h40002, 20'h80000, 20'hF0000};
        solve region before addr;
    }
    // Truy cập lệch địa chỉ không được hỗ trợ nên không sinh ra
    constraint c_align {
        (f3 inside {F3_001, F3_101}) -> addr[0] == 0;
        (f3 == F3_010)               -> addr[1:0] == 0;
    }
    constraint c_op {
        f3 inside {F3_000, F3_001, F3_010, F3_100, F3_101};
        !(mem_re && mem_wri);
        extension == !f3[2];             // decode đặt: LB/LH/LW = 1, LBU/LHU = 0
    }

    function void copy(lsu_load_txn rhs);
        if (rhs == null) return;
        f3 = rhs.f3;
        addr = rhs.addr;
        mem_re = rhs.mem_re;
        mem_wri = rhs.mem_wri;
        extension = rhs.extension;
        sram_rdata = rhs.sram_rdata;
        uart_rdata = rhs.uart_rdata;
        out         = rhs.out;
        expected    = rhs.expected;
        name        = rhs.name;
        has_direct  = rhs.has_direct;
        direct      = rhs.direct;
        direct_mask = rhs.direct_mask;
    endfunction

    function lsu_load_txn clone();
        lsu_load_txn t = new();
        t.copy(this);
        return t;
    endfunction

    // 1 nếu input của hai txn giống hệt nhau
    function bit same_in(lsu_load_txn rhs);
        return {f3, addr, mem_re, mem_wri, extension, sram_rdata, uart_rdata} === {rhs.f3, rhs.addr, rhs.mem_re, rhs.mem_wri, rhs.extension, rhs.sram_rdata, rhs.uart_rdata};
    endfunction

    function string cover2string();
        return $sformatf("%s: f3=%0h addr=%0h mem_re=%0h mem_wri=%0h extension=%0h sram_rdata=%0h uart_rdata=%0h",
                         name, f3, addr, mem_re, mem_wri, extension, sram_rdata, uart_rdata);
    endfunction
endclass

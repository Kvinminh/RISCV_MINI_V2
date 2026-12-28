// Toàn bộ output của DUT gom lại, để so sánh một lần
typedef struct packed {
    logic [3:0]      mask;
    dev_sel_e        dev_sel;
    logic [XLEN-1:0] sram_wdata;
    logic [3:0]      sram_mask;
    logic            sram_we;
    logic [7:0]      uart_tx_data;
    logic            uart_tx_valid;
} lsu_store_out_t;
// Vùng địa chỉ
typedef enum { ST_SRAM, ST_UART, ST_GPIO, ST_UNMAP } ST_region_e;
class lsu_store_txn;
    // ---- input, được random ----
    rand f3_e             f3;
    rand logic [XLEN-1:0] addr;
    rand logic [XLEN-1:0] rs2_data;
    rand logic            mem_re;
    rand logic            mem_wri;
    rand ST_region_e region;        // vùng địa chỉ, chỉ dùng để random
    // ---- output của DUT, monitor điền ----
    lsu_store_out_t out;

    // ---- KQ do ref model tính ----
    lsu_store_out_t expected;

    // ---- KQ viết tay, chỉ direct test dùng ----
    string    name        = "RANDOM";
    bit       has_direct  = 0;
    lsu_store_out_t direct;
    lsu_store_out_t direct_mask = '1;      // bit = 0: VR này không quan tâm bit đó

    constraint c_data {
        rs2_data dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
    }
    constraint c_region {
        (region == ST_SRAM)  -> addr[31:12] == 20'h00000;                       // 4KB SRAM
        (region == ST_UART)  -> addr[31:12] == 20'h40000;
        (region == ST_GPIO)  -> addr[31:12] == 20'h40001;
        (region == ST_UNMAP) -> addr[31:12] inside {20'h10000, 20'h40002, 20'h80000, 20'hF0000};
        solve region before addr;
    }
    // Truy cập lệch địa chỉ không được hỗ trợ nên không sinh ra
    constraint c_align {
        (f3 inside {F3_001, F3_101}) -> addr[0] == 0;
        (f3 == F3_010)               -> addr[1:0] == 0;
    }
    constraint c_op {
        f3 inside {F3_000, F3_001, F3_010};
        !(mem_re && mem_wri);
    }

    function void copy(lsu_store_txn rhs);
        if (rhs == null) return;
        f3 = rhs.f3;
        addr = rhs.addr;
        rs2_data = rhs.rs2_data;
        mem_re = rhs.mem_re;
        mem_wri = rhs.mem_wri;
        out         = rhs.out;
        expected    = rhs.expected;
        name        = rhs.name;
        has_direct  = rhs.has_direct;
        direct      = rhs.direct;
        direct_mask = rhs.direct_mask;
    endfunction

    function lsu_store_txn clone();
        lsu_store_txn t = new();
        t.copy(this);
        return t;
    endfunction

    // 1 nếu input của hai txn giống hệt nhau
    function bit same_in(lsu_store_txn rhs);
        return {f3, addr, rs2_data, mem_re, mem_wri} === {rhs.f3, rhs.addr, rhs.rs2_data, rhs.mem_re, rhs.mem_wri};
    endfunction

    function string cover2string();
        return $sformatf("%s: f3=%0h addr=%0h rs2_data=%0h mem_re=%0h mem_wri=%0h",
                         name, f3, addr, rs2_data, mem_re, mem_wri);
    endfunction
endclass

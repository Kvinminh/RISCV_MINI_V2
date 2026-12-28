// Toàn bộ output của DUT gom lại, để so sánh một lần
typedef struct packed {
    logic [XLEN-1:0] rdata_raw;
    logic            uart_tx_valid;
    logic [7:0]      uart_tx_data;
} sram_uart_out_t;

class sram_uart_txn;
    // ---- input, được random ----
    rand logic [XLEN-1:0] addr;
    rand logic [XLEN-1:0] rs2_data;
    rand logic            mem_wri;
    rand logic [3:0]      mask;
    rand dev_sel_e        dev_sel;
    rand logic [3:0] word;          // chọn 1 trong 16 word của SRAM
    // ---- output của DUT, monitor điền ----
    sram_uart_out_t out;

    // ---- KQ do ref model tính ----
    sram_uart_out_t expected;

    // ---- KQ viết tay, chỉ direct test dùng ----
    string    name        = "RANDOM";
    bit       has_direct  = 0;
    sram_uart_out_t direct;
    sram_uart_out_t direct_mask = '1;      // bit = 0: VR này không quan tâm bit đó

    // 14 word đầu và 2 word cuối SRAM. Ít word thì mới hay đọc lại chỗ vừa ghi
    constraint c_addr {
        dev_sel inside {DEV_SRAM, DEV_UART, DEV_GPIO, DEV_NONE};
        addr[31:12] == ((dev_sel == DEV_UART) ? 20'h40000 : 20'h00000);
        addr[11:2]  == ((word < 14) ? {6'h0, word} : {6'h3F, word});
    }
    // mask luôn khớp với offset, giống lsu_ctrl sinh ra
    constraint c_mask {
        mask inside {4'b0001, 4'b0010, 4'b0100, 4'b1000, 4'b0011, 4'b1100, 4'b1111};
        addr[1:0] == ((mask == 4'b0010) ? 2'd1 : (mask == 4'b0100 || mask == 4'b1100) ? 2'd2 :
                      (mask == 4'b1000) ? 2'd3 : 2'd0);
    }
    // uart.sv in ký tự ra màn hình, nên chỉ gửi ký tự in được
    constraint c_uart { (dev_sel == DEV_UART) -> rs2_data[7:0] inside {[8'h41:8'h5A]}; }

    function void copy(sram_uart_txn rhs);
        if (rhs == null) return;
        addr = rhs.addr;
        rs2_data = rhs.rs2_data;
        mem_wri = rhs.mem_wri;
        mask = rhs.mask;
        dev_sel = rhs.dev_sel;
        out         = rhs.out;
        expected    = rhs.expected;
        name        = rhs.name;
        has_direct  = rhs.has_direct;
        direct      = rhs.direct;
        direct_mask = rhs.direct_mask;
    endfunction

    function sram_uart_txn clone();
        sram_uart_txn t = new();
        t.copy(this);
        return t;
    endfunction

    // 1 nếu input của hai txn giống hệt nhau
    function bit same_in(sram_uart_txn rhs);
        return {addr, rs2_data, mem_wri, mask, dev_sel} === {rhs.addr, rhs.rs2_data, rhs.mem_wri, rhs.mask, rhs.dev_sel};
    endfunction

    function string cover2string();
        return $sformatf("%s: addr=%0h rs2_data=%0h mem_wri=%0h mask=%0h dev_sel=%0h",
                         name, addr, rs2_data, mem_wri, mask, dev_sel);
    endfunction
endclass

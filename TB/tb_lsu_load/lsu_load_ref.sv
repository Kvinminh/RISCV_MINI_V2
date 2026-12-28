class lsu_load_ref;

    // Địa chỉ nào thuộc thiết bị nào
    function dev_sel_e dev_of(logic [31:0] addr, bit re, bit wri);
        if (!re && !wri)                 return DEV_NONE;
        if (addr[31:12] == 20'h00000)    return DEV_SRAM;
        if (addr[31:12] == 20'h40000)    return DEV_UART;
        if (addr[31:12] == 20'h40001)    return DEV_GPIO;
        return DEV_NONE;
    endfunction

    // Byte nào trong word được truy cập
    function logic [3:0] mask_of(f3_e f3, logic [1:0] off);
        case (f3)
            F3_000, F3_100: return 4'b0001 << off;             // byte
            F3_001, F3_101: return 4'b0011 << {off[1], 1'b0};  // half
            F3_010:         return 4'b1111;                    // word
            default:        return 4'b0000;
        endcase
    endfunction

    function void predict(lsu_load_txn txn);
        dev_sel_e    dev;
        logic [31:0] raw, v;
        logic [3:0]  m;

        dev = dev_of(txn.addr, txn.mem_re, txn.mem_wri);
        m   = mask_of(txn.f3, txn.addr[1:0]);
        raw = (dev == DEV_SRAM) ? txn.sram_rdata :
              (dev == DEV_UART) ? txn.uart_rdata : 32'h0;

        // Kéo byte/half cần đọc về bit 0, rồi mở rộng dấu
        v = raw >> (8 * int'(txn.addr[1:0]));
        case (txn.f3)
            F3_000, F3_100: v = (txn.extension && v[7])  ? {24'hFF_FFFF, v[7:0]} : {24'h0, v[7:0]};
            F3_001, F3_101: begin
                v = raw >> (txn.addr[1] ? 16 : 0);
                v = (txn.extension && v[15]) ? {16'hFFFF, v[15:0]} : {16'h0, v[15:0]};
            end
            F3_010:         v = raw;
            default:        v = 32'h0;
        endcase

        txn.expected.mask      = m;
        txn.expected.dev_sel   = dev;
        txn.expected.rdata_raw = raw;
        txn.expected.mem_rdata = v;
    endfunction
endclass

class lsu_store_ref;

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

    function void predict(lsu_store_txn txn);
        dev_sel_e   dev;
        logic [3:0] m;

        dev = dev_of(txn.addr, txn.mem_re, txn.mem_wri);
        m   = mask_of(txn.f3, txn.addr[1:0]);

        txn.expected.mask          = m;
        txn.expected.dev_sel       = dev;
        txn.expected.sram_wdata    = txn.rs2_data << (8 * int'(txn.addr[1:0]));
        txn.expected.sram_mask     = (dev == DEV_SRAM) ? m : 4'b0000;
        txn.expected.sram_we       = (dev == DEV_SRAM) && txn.mem_wri;
        txn.expected.uart_tx_data  = txn.rs2_data[7:0];
        txn.expected.uart_tx_valid = (dev == DEV_UART) && txn.mem_wri;
    endfunction
endclass

class sram_uart_ref;

    logic [7:0] mem [int];       // mô hình SRAM theo từng byte

    function void predict(sram_uart_txn txn);
        int          base;
        logic [31:0] rd, wd;

        base = int'({txn.addr[31:2], 2'b00});

        // Đọc tổ hợp: thấy giá trị TRƯỚC khi ghi của chu kỳ này
        rd = 32'h0;
        if (txn.dev_sel == DEV_SRAM)
            for (int b = 0; b < 4; b++)
                if (mem.exists(base + b)) rd[8*b +: 8] = mem[base + b];
                else                      rd[8*b +: 8] = txn.out.rdata_raw[8*b +: 8];  // chưa ghi: không so

        txn.expected.rdata_raw     = rd;          // UART đọc ra luôn = 0
        txn.expected.uart_tx_valid = (txn.dev_sel == DEV_UART) && txn.mem_wri;
        txn.expected.uart_tx_data  = txn.rs2_data[7:0];

        // Ghi ở cạnh clock, chỉ những byte có mask
        if (txn.dev_sel == DEV_SRAM && txn.mem_wri) begin
            wd = txn.rs2_data << (8 * int'(txn.addr[1:0]));
            for (int b = 0; b < 4; b++)
                if (txn.mask[b]) mem[base + b] = wd[8*b +: 8];
        end
    endfunction
endclass

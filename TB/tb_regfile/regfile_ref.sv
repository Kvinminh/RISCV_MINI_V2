class regfile_ref;

    localparam int REG_COUNT = 32;
    logic [XLEN-1:0] mem [0:REG_COUNT-1];

    function new();
        reset();
    endfunction

    function void reset();
        foreach (mem[i]) mem[i] = '0;
    endfunction

    

    function void predict(regfile_txn txn);
    if (txn == null) return;

    if (!txn.rst_n) begin
        reset();
        txn.expected_rs1_data = '0;
        txn.expected_rs2_data = '0;
        return;
    end

    // Ghi trước
    if (txn.wb.reg_en && (txn.wb.rd_addr != REG_ZERO))
        mem[txn.wb.rd_addr] = txn.wb.rd_data;

    // Đọc sau
    txn.expected_rs1_data =
        (txn.rs1_addr == REG_ZERO) ? '0 : mem[txn.rs1_addr];

    txn.expected_rs2_data =
        (txn.rs2_addr == REG_ZERO) ? '0 : mem[txn.rs2_addr];
endfunction

endclass
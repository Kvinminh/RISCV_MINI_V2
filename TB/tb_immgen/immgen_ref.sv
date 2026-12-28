class immgen_ref;

    // Tính theo trọng số từng bit trong spec RV32I, không chép cách ghép bit của RTL
    function void predict(immgen_txn txn);
        int          v;
        logic [31:0] i;

        i = txn.ins;
        v = 0;
        case (txn.imm_sel)
            IMMGEN_I: v = int'(i[30:20]) - (i[31] ? 2048 : 0);
            IMMGEN_S: v = int'(i[30:25]) * 32 + int'(i[11:7]) - (i[31] ? 2048 : 0);
            IMMGEN_B: v = int'(i[7]) * 2048 + int'(i[30:25]) * 32 + int'(i[11:8]) * 2
                          - (i[31] ? 4096 : 0);
            IMMGEN_U: v = int'(i[31:12]) * 4096;
            IMMGEN_J: v = int'(i[19:12]) * 4096 + int'(i[20]) * 2048 + int'(i[30:21]) * 2
                          - (i[31] ? 1048576 : 0);
            default:  v = 0;
        endcase
        txn.expected.imm_out = v;
    endfunction
endclass

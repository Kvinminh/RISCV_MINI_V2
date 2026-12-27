class alu_ref;

    // 1: đủ RV32I (mặc định, tb_ex_stage đang dùng class này)
    // 0: SLT/SLTU/SRA trả về 0, đúng với RTL hiện tại (VR-F02-39)
    // Khi RTL làm xong 3 phép này: để lại 1 trong alu_scoreboard
    bit co_slt_sra = 1;

    function void predict(alu_txn txn);
        bit [4:0]            shamt;
        bit [XLEN-1:0]       a, b;
        bit signed [XLEN-1:0] sa, sb;

        a     = txn.A;
        b     = txn.B;
        sa    = txn.A;          // bản có dấu, dùng cho SLT và SRA
        sb    = txn.B;
        shamt = txn.B[4:0];

        case (txn.alu_ctrl)
            ALU_ADD:  txn.expected_alu = a + b;
            ALU_SUB:  txn.expected_alu = a - b;
            ALU_SLL:  txn.expected_alu = a << shamt;
            ALU_XOR:  txn.expected_alu = a ^ b;
            ALU_SRL:  txn.expected_alu = a >> shamt;
            ALU_OR:   txn.expected_alu = a | b;
            ALU_AND:  txn.expected_alu = a & b;
            ALU_SLT:  txn.expected_alu = (co_slt_sra && (sa < sb)) ? 32'd1 : 32'd0;
            ALU_SLTU: txn.expected_alu = (co_slt_sra && (a < b))   ? 32'd1 : 32'd0;
            ALU_SRA: begin
                txn.expected_alu = sa >>> shamt;
                if (!co_slt_sra) txn.expected_alu = '0;
            end
            default:  txn.expected_alu = '0;
        endcase
    endfunction
endclass
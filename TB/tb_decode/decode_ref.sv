class decode_ref;

    function new();
    endfunction

    // ------------------------------------------------------------
    // Sinh control word cho EX / MEM / WB, mirror always_comb #1 của decode.sv
    // ------------------------------------------------------------
    function void deco_ctrl_ref(decode_txn t);
        logic [6:0] opcode;
        decode_s    deco;

        opcode = t.ins[6:0];

        // Default an toàn, giống RTL (deco_o = '0 rồi gán mặc định)
        deco = '0;
        deco.imm_sel        = IMMGEN_I;
        deco.ex_ctrl.alu_op = ALU_ADD_SUB;
        deco.ex_ctrl.sel_a  = RS1_EX;
        deco.ex_ctrl.sel_b  = RS2_EX;
        deco.wb_ctrl.sel_wb = ALU_MEM;

        case (opcode)
            // R-type: rd = rs1 OP rs2
            OPCODE_OP: begin
                deco.ex_ctrl.sel_a  = RS1_EX;
                deco.ex_ctrl.sel_b  = RS2_EX;
                deco.ex_ctrl.alu_op = ALU_RTYPE;
                deco.wb_ctrl.reg_en = 1'b1;
                deco.wb_ctrl.sel_wb = ALU_MEM;
            end

            // I-type ALU: rd = rs1 OP imm
            OPCODE_OP_IMM: begin
                deco.imm_sel        = IMMGEN_I;
                deco.ex_ctrl.sel_a  = RS1_EX;
                deco.ex_ctrl.sel_b  = IMM_EX;
                deco.ex_ctrl.alu_op = ALU_ITYPE;
                deco.wb_ctrl.reg_en = 1'b1;
                deco.wb_ctrl.sel_wb = ALU_MEM;
            end

            // Load: addr = rs1 + imm
            OPCODE_LOAD: begin
                deco.imm_sel          = IMMGEN_I;
                deco.ex_ctrl.sel_a    = RS1_EX;
                deco.ex_ctrl.sel_b    = IMM_EX;
                deco.ex_ctrl.alu_op   = ALU_ADD_SUB;
                deco.mem_ctrl.dmem_re = 1'b1;
                deco.extension        = !t.ins[14];   // funct3[2] -> signed/unsigned
                deco.wb_ctrl.reg_en   = 1'b1;
                deco.wb_ctrl.sel_wb   = MEM_RDATA;
            end

            // Store: addr = rs1 + imm
            OPCODE_STORE: begin
                deco.imm_sel           = IMMGEN_S;
                deco.ex_ctrl.sel_a     = RS1_EX;
                deco.ex_ctrl.sel_b     = IMM_EX;
                deco.ex_ctrl.alu_op    = ALU_ADD_SUB;
                deco.mem_ctrl.dmem_wri = 1'b1;
            end

            // Branch: so sánh xử lý ở EX, decode chỉ báo br_en
            OPCODE_BRANCH: begin
                deco.imm_sel        = IMMGEN_B;
                deco.ex_ctrl.sel_a  = RS1_EX;
                deco.ex_ctrl.sel_b  = RS2_EX;
                deco.ex_ctrl.alu_op = ALU_ADD_SUB;
                deco.br_en          = 1'b1;
            end

            // JAL: rd = pc+4, target = pc + imm
            OPCODE_JAL: begin
                deco.imm_sel        = IMMGEN_J;
                deco.jal_en         = 1'b1;
                deco.ex_ctrl.sel_a  = PC_CUR_EX;
                deco.ex_ctrl.sel_b  = IMM_EX;
                deco.ex_ctrl.alu_op = ALU_ADD_SUB;
                deco.wb_ctrl.reg_en = 1'b1;
                deco.wb_ctrl.sel_wb = PC4_MEM;
            end

            // JALR: rd = pc+4, target = rs1 + imm
            OPCODE_JALR: begin
                deco.imm_sel        = IMMGEN_I;
                deco.ex_ctrl.sel_a  = RS1_EX;
                deco.ex_ctrl.sel_b  = IMM_EX;
                deco.ex_ctrl.alu_op = ALU_ADD_SUB;
                deco.jalr_en        = 1'b1;
                deco.wb_ctrl.reg_en = 1'b1;
                deco.wb_ctrl.sel_wb = PC4_MEM;
            end

            // LUI: rd = 0 + (imm << 12)
            OPCODE_LUI: begin
                deco.imm_sel        = IMMGEN_U;
                deco.ex_ctrl.sel_a  = ZERO_EX;
                deco.ex_ctrl.sel_b  = IMM_EX;
                deco.ex_ctrl.alu_op = ALU_ADD_SUB;
                deco.wb_ctrl.reg_en = 1'b1;
                deco.wb_ctrl.sel_wb = ALU_MEM;
            end

            // AUIPC: rd = pc + (imm << 12)
            OPCODE_AUIPC: begin
                deco.imm_sel        = IMMGEN_U;
                deco.ex_ctrl.sel_a  = PC_CUR_EX;
                deco.ex_ctrl.sel_b  = IMM_EX;
                deco.ex_ctrl.alu_op = ALU_ADD_SUB;
                deco.wb_ctrl.reg_en = 1'b1;
                deco.wb_ctrl.sel_wb = ALU_MEM;
            end

            default: begin
                // Giữ nguyên default, giống RTL
            end
        endcase

        t.expected.deco = deco;
    endfunction

   
    function void rs_used_ref(decode_txn t);
        logic [6:0] opcode;

        opcode = t.ins[6:0];
        t.expected.rs1_used = 1'b0;
        t.expected.rs2_used = 1'b0;

        case (opcode)
            // Dùng cả rs1 và rs2
            OPCODE_OP,
            OPCODE_BRANCH,
            OPCODE_STORE: begin
                t.expected.rs1_used = 1'b1;
                t.expected.rs2_used = 1'b1;
            end

            // Chỉ dùng rs1
            OPCODE_OP_IMM,
            OPCODE_LOAD,
            OPCODE_JALR: begin
                t.expected.rs1_used = 1'b1;
            end

            default: begin
                t.expected.rs1_used = 1'b0;
                t.expected.rs2_used = 1'b0;
            end
        endcase
    endfunction

    
    function void jump_en_ref(decode_txn t);
        t.expected.jump_en = t.expected.deco.jalr_en || t.expected.deco.jal_en;
    endfunction

    
    function void predict(decode_txn t);
        deco_ctrl_ref(t);
        rs_used_ref(t);
        jump_en_ref(t);
    endfunction

endclass

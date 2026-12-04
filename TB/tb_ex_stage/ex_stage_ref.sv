// class ex_stage_ref;
//     alu_ref_model alu_r;   // env phải gán handle này
//     alu_txn       a_t;

//     function new();
//         a_t = new();
//     endfunction

//     // ============================================================
//     // Mỗi hàm: đọc input từ txn, ghi kết quả kỳ vọng vào txn.
//     // Thứ tự gọi được quản lý trong predict().
//     // ============================================================

//     // ---------- 1) ALU control ----------
//     // Đọc: reg_ex.ex_ctrl.alu_op, reg_ex.f3, reg_ex.f7_5
//     // Ghi: expected_alu_ctrl
//     function void alu_ctrl_ref(ex_stage_txn t);
//         alu_op_e    alu_op;
//         logic [2:0] f3;
//         logic       f7_5;

//         alu_op = t.reg_ex.ex_ctrl.alu_op;
//         f3     = t.reg_ex.f3;
//         f7_5   = t.reg_ex.f7_5;

//         t.expected_alu_ctrl = ALU_ADD;   // default an toàn

//         case (alu_op)
//             // Load, Store, JAL, JALR, AUIPC, LUI -> luôn cộng
//             ALU_ADD_SUB: t.expected_alu_ctrl = ALU_ADD;

//             // R-type: f3 + f7_5
//             ALU_RTYPE: begin
//                 case (f3)
//                     F3_000: t.expected_alu_ctrl = f7_5 ? ALU_SUB : ALU_ADD; // ADD / SUB
//                     F3_001: t.expected_alu_ctrl = ALU_SLL;
//                     F3_010: t.expected_alu_ctrl = ALU_SLT;
//                     F3_011: t.expected_alu_ctrl = ALU_SLTU;
//                     F3_100: t.expected_alu_ctrl = ALU_XOR;
//                     F3_101: t.expected_alu_ctrl = f7_5 ? ALU_SRA : ALU_SRL; // SRL / SRA
//                     F3_110: t.expected_alu_ctrl = ALU_OR;
//                     F3_111: t.expected_alu_ctrl = ALU_AND;
//                     default: t.expected_alu_ctrl = ALU_ADD;
//                 endcase
//             end

//             // I-type: f7_5 là imm[10] với ADDI/SLTI/..., chỉ có ý nghĩa với SRLI/SRAI
//             ALU_ITYPE: begin
//                 case (f3)
//                     F3_000: t.expected_alu_ctrl = ALU_ADD;   // ADDI: bỏ qua f7_5
//                     F3_001: t.expected_alu_ctrl = ALU_SLL;   // SLLI
//                     F3_010: t.expected_alu_ctrl = ALU_SLT;   // SLTI
//                     F3_011: t.expected_alu_ctrl = ALU_SLTU;  // SLTIU
//                     F3_100: t.expected_alu_ctrl = ALU_XOR;   // XORI
//                     F3_101: t.expected_alu_ctrl = f7_5 ? ALU_SRA : ALU_SRL; // SRLI / SRAI
//                     F3_110: t.expected_alu_ctrl = ALU_OR;    // ORI
//                     F3_111: t.expected_alu_ctrl = ALU_AND;   // ANDI
//                     default: t.expected_alu_ctrl = ALU_ADD;
//                 endcase
//             end

//             default: t.expected_alu_ctrl = ALU_ADD;
//         endcase
//     endfunction

//     // ---------- 2) Forwarding select ----------
//     // Đọc: reg_ex.rs1_addr, reg_ex.rs2_addr, for_info_mem, for_info_wb
//     // Ghi: expected_for_ex_a, expected_for_ex_b
//     function void forward_ex_ref(ex_stage_txn t);
//         riscv_reg_e rs1, rs2;
//         for_info_t  mem, wb;

//         rs1 = t.reg_ex.rs1_addr;
//         rs2 = t.reg_ex.rs2_addr;
//         mem = t.for_info_mem;
//         wb  = t.for_info_wb;

//         // ----- Operand A (rs1), MEM ưu tiên hơn WB -----
//         t.expected_for_ex_a = RD_EX;
//         if (rs1 != REG_ZERO) begin
//             if (mem.reg_en && (mem.rd_addr != REG_ZERO) && (rs1 == mem.rd_addr))
//                 t.expected_for_ex_a = RD_MEM;
//             else if (wb.reg_en && (wb.rd_addr != REG_ZERO) && (rs1 == wb.rd_addr))
//                 t.expected_for_ex_a = RD_WB;
//         end

//         // ----- Operand B (rs2), MEM ưu tiên hơn WB -----
//         t.expected_for_ex_b = RD_EX;
//         if (rs2 != REG_ZERO) begin
//             if (mem.reg_en && (mem.rd_addr != REG_ZERO) && (rs2 == mem.rd_addr))
//                 t.expected_for_ex_b = RD_MEM;
//             else if (wb.reg_en && (wb.rd_addr != REG_ZERO) && (rs2 == wb.rd_addr))
//                 t.expected_for_ex_b = RD_WB;
//         end
//     endfunction

//     // ---------- 3) Operand A ----------
//     // Đọc: expected_for_ex_a, alu_mem, rd_data_wb, reg_ex.rs1_data, reg_ex.ex_ctrl.sel_a, reg_ex.pc_cur
//     // Ghi: expected_A
//     function void opA_ref(ex_stage_txn t);
//         logic [XLEN-1:0] rs1_fwd;

//         case (t.expected_for_ex_a)
//             RD_MEM:  rs1_fwd = t.alu_mem;
//             RD_WB:   rs1_fwd = t.rd_data_wb;
//             default: rs1_fwd = t.reg_ex.rs1_data;
//         endcase

//         case (t.reg_ex.ex_ctrl.sel_a)
//             RS1_EX:    t.expected_A = rs1_fwd;
//             PC_CUR_EX: t.expected_A = t.reg_ex.pc_cur;
//             ZERO_EX:   t.expected_A = '0;
//             default:   t.expected_A = rs1_fwd;
//         endcase
//     endfunction

//     // ---------- 4) Operand B và rs2_fwd ----------
//     // rs2_fwd luôn theo for_ex_b, không phụ thuộc sel_b (đường store data).
//     // B chọn rs2_fwd khi sel_b = RS2_EX, chọn immgen khi sel_b = IMM_EX.
//     // Ghi: expected_rs2_fwd, expected_B
//     function void opB_ref(ex_stage_txn t);
//         logic [XLEN-1:0] rs2_fwd;

//         case (t.expected_for_ex_b)
//             RD_MEM:  rs2_fwd = t.alu_mem;
//             RD_WB:   rs2_fwd = t.rd_data_wb;
//             default: rs2_fwd = t.reg_ex.rs2_data;
//         endcase

//         t.expected_rs2_fwd = rs2_fwd;

//         case (t.reg_ex.ex_ctrl.sel_b)
//             RS2_EX:  t.expected_B = rs2_fwd;
//             IMM_EX:  t.expected_B = t.reg_ex.imm_out;
//             default: t.expected_B = rs2_fwd;
//         endcase
//     endfunction

//     // ---------- 5) ALU result ----------
//     // Ghi: expected_alu
//     function void alu_ref(ex_stage_txn t);
//         a_t.A        = t.expected_A;
//         a_t.B        = t.expected_B;
//         a_t.alu_ctrl = t.expected_alu_ctrl;

//         alu_r.predict(a_t);                  // kết quả được ghi vào a_t.expected_alu
//         t.expected_alu = a_t.expected_alu;
//     endfunction

//     // ---------- 6) EX/MEM pipeline register ----------
//     // Pass-through từ reg_ex, alu và rs2_data lấy từ kết quả đã tính.
//     // Ghi: expected_ex_reg
//     function void ex_reg_ref(ex_stage_txn t);
//         ex_mem_reg_t e;

//         e = '0;
//         e.pc_4      = t.reg_ex.pc_4;
//         e.alu       = t.expected_alu;
//         e.rs2_data  = t.expected_rs2_fwd;
//         e.rd_addr   = t.reg_ex.rd_addr;
//         e.extension = t.reg_ex.extension;
//         e.mem_ctrl  = t.reg_ex.mem_ctrl;
//         e.wb_ctrl   = t.reg_ex.wb_ctrl;
//         e.f3        = t.reg_ex.f3;

//         t.expected_ex_reg = e;
//     endfunction

//     // ---------- Điều phối ----------
//     function void predict(ex_stage_txn t);
//         alu_ctrl_ref(t);
//         forward_ex_ref(t);
//         opA_ref(t);
//         opB_ref(t);
//         alu_ref(t);
//         ex_reg_ref(t);
//     endfunction

// endclass




class ex_stage_ref;
    alu_ref_model a_r;
    alu_txn a_t;

    function new();
        a_t = new();
    endfunction

    function void alu_ctrl_ref(ex_stage_txn t);
        alu_op_e    alu_op;
        logic [2:0] f3;
        logic       f7_5;

        alu_op = t.reg_ex.ex_ctrl.alu_op;
        f3     = t.reg_ex.f3;
        f7_5   = t.reg_ex.f7_5;

        t.expected_alu_ctrl = ALU_ADD;   // default an toàn

        case (alu_op)
            // Load, Store, JAL, JALR, AUIPC, LUI -> luôn cộng
            ALU_ADD_SUB: t.expected_alu_ctrl = ALU_ADD;

            // R-type: f3 + f7_5
            ALU_RTYPE: begin
                case (f3)
                    F3_000: t.expected_alu_ctrl = f7_5 ? ALU_SUB : ALU_ADD; // ADD / SUB
                    F3_001: t.expected_alu_ctrl = ALU_SLL;
                    F3_010: t.expected_alu_ctrl = ALU_SLT;
                    F3_011: t.expected_alu_ctrl = ALU_SLTU;
                    F3_100: t.expected_alu_ctrl = ALU_XOR;
                    F3_101: t.expected_alu_ctrl = f7_5 ? ALU_SRA : ALU_SRL; // SRL / SRA
                    F3_110: t.expected_alu_ctrl = ALU_OR;
                    F3_111: t.expected_alu_ctrl = ALU_AND;
                    default: t.expected_alu_ctrl = ALU_ADD;
                endcase
            end

            // I-type: f7_5 là imm[10] với ADDI/SLTI/..., chỉ có ý nghĩa với SRLI/SRAI
            ALU_ITYPE: begin
                case (f3)
                    F3_000: t.expected_alu_ctrl = ALU_ADD;   // ADDI: bỏ qua f7_5
                    F3_001: t.expected_alu_ctrl = ALU_SLL;   // SLLI
                    F3_010: t.expected_alu_ctrl = ALU_SLT;   // SLTI
                    F3_011: t.expected_alu_ctrl = ALU_SLTU;  // SLTIU
                    F3_100: t.expected_alu_ctrl = ALU_XOR;   // XORI
                    F3_101: t.expected_alu_ctrl = f7_5 ? ALU_SRA : ALU_SRL; // SRLI / SRAI
                    F3_110: t.expected_alu_ctrl = ALU_OR;    // ORI
                    F3_111: t.expected_alu_ctrl = ALU_AND;   // ANDI
                    default: t.expected_alu_ctrl = ALU_ADD;
                endcase
            end

            default: t.expected_alu_ctrl = ALU_ADD;
        endcase
    endfunction


    function void forward_ex_ref(ex_stage_txn t);
        riscv_reg_e rs1, rs2;
        for_info_t  mem, wb;

        rs1 = t.reg_ex.rs1_addr;
        rs2 = t.reg_ex.rs2_addr;
        mem = t.for_info_mem;
        wb  = t.for_info_wb;

        // ----- Operand A (rs1), MEM ưu tiên hơn WB -----
        t.expected_for_ex_a = RD_EX;
        if (rs1 != REG_ZERO) begin
            if (mem.reg_en && (mem.rd_addr != REG_ZERO) && (rs1 == mem.rd_addr))
                t.expected_for_ex_a = RD_MEM;
            else if (wb.reg_en && (wb.rd_addr != REG_ZERO) && (rs1 == wb.rd_addr))
                t.expected_for_ex_a = RD_WB;
        end

        // ----- Operand B (rs2), MEM ưu tiên hơn WB -----
        t.expected_for_ex_b = RD_EX;
        if (rs2 != REG_ZERO) begin
            if (mem.reg_en && (mem.rd_addr != REG_ZERO) && (rs2 == mem.rd_addr))
                t.expected_for_ex_b = RD_MEM;
            else if (wb.reg_en && (wb.rd_addr != REG_ZERO) && (rs2 == wb.rd_addr))
                t.expected_for_ex_b = RD_WB;
        end
    endfunction


     function void opA_ref(ex_stage_txn t);
        logic [XLEN-1:0] rs1_fwd;

        case (t.expected_for_ex_a)
            RD_MEM:  rs1_fwd = t.alu_mem;
            RD_WB:   rs1_fwd = t.alu_wb;
            default: rs1_fwd = t.reg_ex.rs1_data;
        endcase

        case (t.reg_ex.ex_ctrl.sel_a)
            RS1_EX:    t.expected_A = rs1_fwd;
            PC_CUR_EX: t.expected_A = t.reg_ex.pc_cur;
            ZERO_EX:   t.expected_A = '0;
            default:   t.expected_A = rs1_fwd;
        endcase
    endfunction


      function void opB_ref(ex_stage_txn t);
        logic [XLEN-1:0] rs2_fwd;

        case (t.expected_for_ex_b)
            RD_MEM:  rs2_fwd = t.alu_mem;
            RD_WB:   rs2_fwd = t.alu_wb;
            default: rs2_fwd = t.reg_ex.rs2_data;
        endcase

        case (t.reg_ex.ex_ctrl.sel_b)
            RS2_EX:  t.expected_B = rs2_fwd;
            IMM_EX:  t.expected_B = t.reg_ex.imm_out;
            default: t.expected_B = rs2_fwd;
        endcase
        
    endfunction

    function void alu_ref(ex_stage_txn t );
       a_t.A        = t.expected_A;
        a_t.B        = t.expected_B;
        a_t.alu_ctrl = t.expected_alu_ctrl;

        a_r.predict(a_t);
        
        t.expected_alu_result = a_t.expected_alu;
        //$display("[REF_AFTER] expected_alu_result=%0d", t.expected_alu_result);
    endfunction

    function void predict(ex_stage_txn t);
        alu_ctrl_ref(t);
        forward_ex_ref(t);
        opA_ref(t);
        opB_ref(t);
        alu_ref(t);
    endfunction
endclass
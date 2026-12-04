// class ex_stage_txn;

//     // ===== INPUT (rand) =====
//     rand id_ex_reg_t       reg_ex;
//     rand for_info_t        for_info_mem;
//     rand for_info_t        for_info_wb;
//     rand sel_a_decode_e     src_a;       // knob điều khiển forward_ex
//     rand sel_b_decode_e     src_b;

//     rand logic [1:0]       sel_a, sel_b;          // -> alu_mux.sel_a_i / sel_b_i
//     rand logic [31:0]      immgen;                // -> alu_mux.immgen_i
//     rand logic [XLEN-1:0]  alu_mem;               // -> alu_mux.alu_mem_i
//     rand logic [XLEN-1:0]  alu_wb;               // -> alu_mux.alu_mem_i
//     rand logic [XLEN-1:0]  rd_data_wb;            // -> alu_mux.alu_wb_i

//     rand alu_ctrl_e        alu_ctrl_in;           // -> alu.alu_ctrl_i (dùng khi test riêng ALU)

//     rand wb_sel_e          sel_wb_mem;            // pass-through sang ex_mem
//     rand logic [XLEN-1:0]  pc4_mem;               // pass-through sang ex_mem

//     // ===== DUT OUTPUT (monitor lấy) =====
//     ex_mem_reg_t           ex_reg;
//     logic [1:0]            for_ex_a, for_ex_b;
//     logic [XLEN-1:0]       A, B;
//     logic [XLEN-1:0]       rs2_fwd;
//     alu_ctrl_e             alu_ctrl;

//     // ===== EXPECTED (ref tính) =====
//     forward_e              expected_for_ex_a, expected_for_ex_b;
//     logic [XLEN-1:0]       expected_A, expected_B;
//     logic [XLEN-1:0]       expected_rs2_fwd;
//     alu_ctrl_e             expected_alu_ctrl;
//     logic [XLEN-1:0]       expected_alu;
//     ex_mem_reg_t           expected_ex_reg;


//     // constraint c_alu_ctrl {
//     //     // ---- alu_op: 3 nhóm ----
//     //     reg_ex.ex_ctrl.alu_op inside {ALU_ADD_SUB, ALU_RTYPE, ALU_ITYPE};

//     //     // ================================================================
//     //     // ADD_SUB: alu_ctrl luôn ra ALU_ADD, f3/f7_5 không ảnh hưởng output
//     //     // ================================================================
//     //     (reg_ex.ex_ctrl.alu_op == ALU_ADD_SUB) -> reg_ex.f3   inside {F3_000, F3_001, F3_010, F3_011,
//     //                                                                 F3_100, F3_101, F3_110, F3_111};
//     //     (reg_ex.ex_ctrl.alu_op == ALU_ADD_SUB) -> reg_ex.f7_5 inside {0, 1};

//     //     // ================================================================
//     //     // R-type: f3 là 1 trong 8 giá trị, f7_5 theo từng f3
//     //     // ================================================================
//     //     (reg_ex.ex_ctrl.alu_op == ALU_RTYPE) -> reg_ex.f3 inside {F3_000, F3_001, F3_010, F3_011,
//     //                                                             F3_100, F3_101, F3_110, F3_111};

//     //     (reg_ex.ex_ctrl.alu_op == ALU_RTYPE && reg_ex.f3 == F3_000) -> (reg_ex.f7_5 inside {0, 1}); // ADD / SUB
//     //     (reg_ex.ex_ctrl.alu_op == ALU_RTYPE && reg_ex.f3 == F3_001) -> (reg_ex.f7_5 == 1'b0);       // SLL
//     //     (reg_ex.ex_ctrl.alu_op == ALU_RTYPE && reg_ex.f3 == F3_010) -> (reg_ex.f7_5 == 1'b0);       // SLT
//     //     (reg_ex.ex_ctrl.alu_op == ALU_RTYPE && reg_ex.f3 == F3_011) -> (reg_ex.f7_5 == 1'b0);       // SLTU
//     //     (reg_ex.ex_ctrl.alu_op == ALU_RTYPE && reg_ex.f3 == F3_100) -> (reg_ex.f7_5 == 1'b0);       // XOR
//     //     (reg_ex.ex_ctrl.alu_op == ALU_RTYPE && reg_ex.f3 == F3_101) -> (reg_ex.f7_5 inside {0, 1}); // SRL / SRA
//     //     (reg_ex.ex_ctrl.alu_op == ALU_RTYPE && reg_ex.f3 == F3_110) -> (reg_ex.f7_5 == 1'b0);       // OR
//     //     (reg_ex.ex_ctrl.alu_op == ALU_RTYPE && reg_ex.f3 == F3_111) -> (reg_ex.f7_5 == 1'b0);       // AND

//     //     // ================================================================
//     //     // I-type: f3 là 1 trong 8 giá trị, f7_5 là imm[10] trừ shift
//     //     // ================================================================
//     //     (reg_ex.ex_ctrl.alu_op == ALU_ITYPE) -> reg_ex.f3 inside {F3_000, F3_001, F3_010, F3_011,
//     //                                                             F3_100, F3_101, F3_110, F3_111};

//     //     (reg_ex.ex_ctrl.alu_op == ALU_ITYPE && reg_ex.f3 == F3_000) -> (reg_ex.f7_5 inside {0, 1}); // ADDI
//     //     (reg_ex.ex_ctrl.alu_op == ALU_ITYPE && reg_ex.f3 == F3_001) -> (reg_ex.f7_5 == 1'b0);       // SLLI: imm[11:5]=0
//     //     (reg_ex.ex_ctrl.alu_op == ALU_ITYPE && reg_ex.f3 == F3_010) -> (reg_ex.f7_5 inside {0, 1}); // SLTI
//     //     (reg_ex.ex_ctrl.alu_op == ALU_ITYPE && reg_ex.f3 == F3_011) -> (reg_ex.f7_5 inside {0, 1}); // SLTIU
//     //     (reg_ex.ex_ctrl.alu_op == ALU_ITYPE && reg_ex.f3 == F3_100) -> (reg_ex.f7_5 inside {0, 1}); // XORI
//     //     (reg_ex.ex_ctrl.alu_op == ALU_ITYPE && reg_ex.f3 == F3_101) -> (reg_ex.f7_5 inside {0, 1}); // SRLI / SRAI
//     //     (reg_ex.ex_ctrl.alu_op == ALU_ITYPE && reg_ex.f3 == F3_110) -> (reg_ex.f7_5 inside {0, 1}); // ORI
//     //     (reg_ex.ex_ctrl.alu_op == ALU_ITYPE && reg_ex.f3 == F3_111) -> (reg_ex.f7_5 inside {0, 1}); // ANDI

//     //     // ---- phân phối f7_5 (chỉ ảnh hưởng các case đã cho phép 0 hoặc 1) ----
//     //     reg_ex.f7_5 dist {0 := 70, 1 := 30};
//     // }

//     constraint c_alu_ctrl {
//     // alu_op: chỉ 3 nhóm được dùng trong EX stage
//     reg_ex.ex_ctrl.alu_op inside {ALU_ADD_SUB, ALU_RTYPE, ALU_ITYPE};

//     // ADD_SUB: alu_ctrl luôn ra ALU_ADD, f3 và f7_5 không ảnh hưởng output
//     // nên không ràng buộc gì thêm

//     // R-type: f7_5 = 1 chỉ hợp lệ với ADD/SUB (000) và SRL/SRA (101)
//     (reg_ex.ex_ctrl.alu_op == ALU_RTYPE &&
//      reg_ex.f3 inside {F3_001, F3_010, F3_011, F3_100, F3_110, F3_111})
//         -> (reg_ex.f7_5 == 1'b0);

//     // I-type: chỉ SLLI cần imm[11:5] = 0, tức f7_5 = 0
//     (reg_ex.ex_ctrl.alu_op == ALU_ITYPE && reg_ex.f3 == F3_001)
//         -> (reg_ex.f7_5 == 1'b0);
//     }


//     // ===== Khai báo (đặt ở thân class, trước constraint) =====
//     localparam logic [31:0] EDGE_VALS [16] = '{
//         32'h0000_0000, 32'h0000_0001, 32'hFFFF_FFFF, 32'hFFFF_FFFE,
//         32'h7FFF_FFFF, 32'h8000_0000, 32'h8000_0001, 32'h0000_001F,
//         32'h0000_0020, 32'hFFFF_FFE0, 32'hFFFF_F800, 32'h0000_07FF,
//         32'h5555_5555, 32'hAAAA_AAAA, 32'h0000_FFFF, 32'hFFFF_0000
//     };

//     rand bit          use_edge_rs1, use_edge_rs2, use_edge_pc;
//     rand bit          use_edge_imm, use_edge_mem, use_edge_wb;
//     rand int unsigned idx_pc;

//     // ===== Constraint đã gộp =====
//     constraint c_alu_mux {
//         sel_a inside {RS1_EX, PC_CUR_EX, ZERO_EX};
//         sel_b inside {RS2_EX, IMM_EX};

//         // R-type lấy rs2, I-type lấy immediate
//         (reg_ex.ex_ctrl.alu_op == ALU_RTYPE) -> (sel_b == RS2_EX);
//         (reg_ex.ex_ctrl.alu_op == ALU_ITYPE) -> (sel_b == IMM_EX);

//         // PC phải căn 4 byte
//         reg_ex.pc_cur[1:0] == 2'b00;

//         // ----- Chọn biên: 20% bật, 80% tắt -----
//         use_edge_rs1 dist {1 := 20, 0 := 80};
//         use_edge_rs2 dist {1 := 20, 0 := 80};
//         use_edge_pc  dist {1 := 20, 0 := 80};
//         use_edge_imm dist {1 := 20, 0 := 80};
//         use_edge_mem dist {1 := 20, 0 := 80};
//         use_edge_wb  dist {1 := 20, 0 := 80};
//         idx_pc inside {[0:15]};

//         // ----- Data: khi bật thì lấy từ bảng biên -----
//         if (use_edge_rs1) reg_ex.rs1_data inside {EDGE_VALS};
//         if (use_edge_rs2) reg_ex.rs2_data inside {EDGE_VALS};
//         if (use_edge_pc)  reg_ex.pc_cur == (EDGE_VALS[idx_pc] & 32'hFFFF_FFFC);
//         if (use_edge_imm) immgen        inside {EDGE_VALS};
//         if (use_edge_mem) alu_mem       inside {EDGE_VALS};
//         if (use_edge_wb)  rd_data_wb    inside {EDGE_VALS};
//     }

    
//     constraint c_forward_ex {
//         soft reg_ex.rs1_addr      inside {[0:4]};
//         soft reg_ex.rs2_addr      inside {[0:4]};
//         soft for_info_mem.rd_addr inside {[0:4]};
//         soft for_info_wb.rd_addr  inside {[0:4]};

//         for_info_mem.reg_en dist {0 := 30, 1 := 70};
//         for_info_mem.mem_re dist {0 := 80, 1 := 20};
//         for_info_wb.reg_en  dist {0 := 30, 1 := 70};

//         src_a dist {0 := 35, 1 := 35, 2 := 30};
//         src_b dist {0 := 35, 1 := 35, 2 := 30};

//         if (src_a == 0) reg_ex.rs1_addr == for_info_mem.rd_addr;
//         if (src_a == 1) reg_ex.rs1_addr == for_info_wb.rd_addr;
//         if (src_b == 0) reg_ex.rs2_addr == for_info_mem.rd_addr;
//         if (src_b == 1) reg_ex.rs2_addr == for_info_wb.rd_addr;

//         // Load ở MEM mà EX dùng ngay: hazard unit đã stall, tổ hợp này không đến EX
//         (for_info_mem.mem_re && for_info_mem.reg_en && for_info_mem.rd_addr != REG_ZERO)
//             -> (reg_ex.rs1_addr != for_info_mem.rd_addr &&
//                 reg_ex.rs2_addr != for_info_mem.rd_addr);
//     }


//     constraint c_alu {
//         alu_ctrl_in inside {ALU_ADD, ALU_SUB, ALU_OR, ALU_AND, ALU_XOR, ALU_SLL, ALU_SRL};
//     }


//     constraint c_passthru {
//         sel_wb_mem != MEM_RDATA;
//         soft reg_ex.rd_addr inside {[0:4]};
//         reg_ex.pc_4 == reg_ex.pc_cur + 4;
//     }

//     // ===== COPY / CLONE =====
//     function void copy(ex_stage_txn rhs);
//         if (rhs == null) return;

//         reg_ex       = rhs.reg_ex;
//         for_info_mem = rhs.for_info_mem;
//         for_info_wb  = rhs.for_info_wb;
//         src_a        = rhs.src_a;
//         src_b        = rhs.src_b;

//         sel_a        = rhs.sel_a;
//         sel_b        = rhs.sel_b;
//         immgen       = rhs.immgen;
//         alu_mem      = rhs.alu_mem;
//         rd_data_wb   = rhs.rd_data_wb;

//         alu_ctrl_in  = rhs.alu_ctrl_in;
//         sel_wb_mem   = rhs.sel_wb_mem;
//         pc4_mem      = rhs.pc4_mem;

//         ex_reg       = rhs.ex_reg;
//         for_ex_a     = rhs.for_ex_a;
//         for_ex_b     = rhs.for_ex_b;
//         A            = rhs.A;
//         B            = rhs.B;
//         rs2_fwd      = rhs.rs2_fwd;
//         alu_ctrl     = rhs.alu_ctrl;

//         expected_for_ex_a = rhs.expected_for_ex_a;
//         expected_for_ex_b = rhs.expected_for_ex_b;
//         expected_A        = rhs.expected_A;
//         expected_B        = rhs.expected_B;
//         expected_rs2_fwd  = rhs.expected_rs2_fwd;
//         expected_alu_ctrl = rhs.expected_alu_ctrl;
//         expected_alu      = rhs.expected_alu;
//         expected_ex_reg   = rhs.expected_ex_reg;
//     endfunction

//     function ex_stage_txn clone();
//         ex_stage_txn t = new();
//         t.copy(this);
//         return t;
//     endfunction

// endclass
































// class ex_stage_txn;

//     // ===== INPUT (rand) =====
//     rand id_ex_reg_t       reg_ex;
//     rand for_info_t        for_info_mem;
//     rand for_info_t        for_info_wb;
//     rand sel_a_decode_e    src_a;       // knob điều khiển forward_ex
//     rand sel_b_decode_e    src_b;

//     rand logic [1:0]       sel_a, sel_b;          // = reg_ex.ex_ctrl.sel_a / sel_b (DUT đọc từ reg_ex)
//     rand logic [31:0]      immgen;                // = reg_ex.imm_out (DUT đọc từ reg_ex)
//     rand logic [XLEN-1:0]  alu_mem;               // -> alu_mem_i
//     rand logic [XLEN-1:0]  alu_wb;                // -> alu_wb_i
//     rand logic [XLEN-1:0]  rd_data_wb;            // = alu_wb (ref model dùng)

//     rand alu_ctrl_e        alu_ctrl_in;           // dùng khi test riêng ALU (không vào DUT)

//     rand wb_sel_e          sel_wb_mem;            // pass-through
//     rand logic [XLEN-1:0]  pc4_mem;               // pass-through

//     // ===== DUT OUTPUT (monitor lấy) =====
//     ex_mem_reg_t           ex_reg;
//     logic [1:0]            for_ex_a, for_ex_b;
//     logic [XLEN-1:0]       A, B;
//     logic [XLEN-1:0]       rs2_fwd;
//     alu_ctrl_e             alu_ctrl;

//     // ===== EXPECTED (ref tính) =====
//     forward_e              expected_for_ex_a, expected_for_ex_b;
//     logic [XLEN-1:0]       expected_A, expected_B;
//     logic [XLEN-1:0]       expected_rs2_fwd;
//     alu_ctrl_e             expected_alu_ctrl;
//     logic [XLEN-1:0]       expected_alu;
//     ex_mem_reg_t           expected_ex_reg;

//     // ===== Bảng giá trị biên =====
//     localparam logic [31:0] EDGE_VALS [16] = '{
//         32'h0000_0000, 32'h0000_0001, 32'hFFFF_FFFF, 32'hFFFF_FFFE,
//         32'h7FFF_FFFF, 32'h8000_0000, 32'h8000_0001, 32'h0000_001F,
//         32'h0000_0020, 32'hFFFF_FFE0, 32'hFFFF_F800, 32'h0000_07FF,
//         32'h5555_5555, 32'hAAAA_AAAA, 32'h0000_FFFF, 32'hFFFF_0000
//     };

//     rand bit          use_edge_rs1, use_edge_rs2, use_edge_pc;
//     rand bit          use_edge_imm, use_edge_mem, use_edge_wb;
//     rand int unsigned idx_pc;

//     // ===== Constraint: ALU control =====
//     constraint c_alu_ctrl {
//         reg_ex.ex_ctrl.alu_op inside {ALU_ADD_SUB, ALU_RTYPE, ALU_ITYPE};

//         // R-type: f7_5 = 1 chỉ hợp lệ với ADD/SUB (000) và SRA (101)
//         (reg_ex.ex_ctrl.alu_op == ALU_RTYPE &&
//          reg_ex.f3 inside {F3_001, F3_010, F3_011, F3_100, F3_110, F3_111})
//             -> (reg_ex.f7_5 == 1'b0);

//         // I-type: SLLI cần imm[11:5] = 0
//         (reg_ex.ex_ctrl.alu_op == ALU_ITYPE && reg_ex.f3 == F3_001)
//             -> (reg_ex.f7_5 == 1'b0);
//     }

//     // ===== Constraint: ALU mux (ràng buộc đúng field DUT đọc) =====
//     constraint c_alu_mux {
//         reg_ex.ex_ctrl.sel_a inside {RS1_EX, PC_CUR_EX, ZERO_EX};
//         reg_ex.ex_ctrl.sel_b inside {RS2_EX, IMM_EX};

//         // R-type lấy rs2, I-type lấy immediate
//         (reg_ex.ex_ctrl.alu_op == ALU_RTYPE) -> (reg_ex.ex_ctrl.sel_b == RS2_EX);
//         (reg_ex.ex_ctrl.alu_op == ALU_ITYPE) -> (reg_ex.ex_ctrl.sel_b == IMM_EX);

//         // Đồng bộ knob với field DUT đọc
//         sel_a == reg_ex.ex_ctrl.sel_a;
//         sel_b == reg_ex.ex_ctrl.sel_b;

//         // PC căn 4 byte
//         reg_ex.pc_cur[1:0] == 2'b00;
//     }

//     // ===== Constraint: chọn biên (20% bật) =====
//     constraint c_edge {
//         use_edge_rs1 dist {1 := 20, 0 := 80};
//         use_edge_rs2 dist {1 := 20, 0 := 80};
//         use_edge_pc  dist {1 := 20, 0 := 80};
//         use_edge_imm dist {1 := 20, 0 := 80};
//         use_edge_mem dist {1 := 20, 0 := 80};
//         use_edge_wb  dist {1 := 20, 0 := 80};
//         idx_pc inside {[0:15]};
//     }

//     // ===== Constraint: forwarding =====
//     constraint c_forward_ex {
//         soft reg_ex.rs1_addr      inside {[0:4]};
//         soft reg_ex.rs2_addr      inside {[0:4]};
//         soft for_info_mem.rd_addr inside {[0:4]};
//         soft for_info_wb.rd_addr  inside {[0:4]};

//         for_info_mem.reg_en dist {0 := 30, 1 := 70};
//         for_info_mem.mem_re dist {0 := 80, 1 := 20};
//         for_info_wb.reg_en  dist {0 := 30, 1 := 70};

//         src_a dist {0 := 35, 1 := 35, 2 := 30};
//         src_b dist {0 := 35, 1 := 35, 2 := 30};

//         if (src_a == 0) reg_ex.rs1_addr == for_info_mem.rd_addr;
//         if (src_a == 1) reg_ex.rs1_addr == for_info_wb.rd_addr;
//         if (src_b == 0) reg_ex.rs2_addr == for_info_mem.rd_addr;
//         if (src_b == 1) reg_ex.rs2_addr == for_info_wb.rd_addr;

//         // Load ở MEM mà EX dùng ngay: hazard unit đã stall, tổ hợp này không đến EX
//         (for_info_mem.mem_re && for_info_mem.reg_en && for_info_mem.rd_addr != REG_ZERO)
//             -> (reg_ex.rs1_addr != for_info_mem.rd_addr &&
//                 reg_ex.rs2_addr != for_info_mem.rd_addr);
//     }

//     // ===== Constraint: pass-through / PC / rd =====
//     constraint c_passthru {
//         sel_wb_mem != MEM_RDATA;
//         soft reg_ex.rd_addr inside {[0:4]};
//         reg_ex.pc_4 == reg_ex.pc_cur + 4;
//     }

//     // ===== Hàm phụ: lấy ngẫu nhiên 1 giá trị biên =====
//     function logic [31:0] pick_edge();
//         return EDGE_VALS[$urandom_range(0, 15)];
//     endfunction

//     // ===== Áp giá trị biên sau randomize, rồi đồng bộ các field trùng nghĩa =====
//     function void post_randomize();
//         if (use_edge_rs1) reg_ex.rs1_data = pick_edge();
//         if (use_edge_rs2) reg_ex.rs2_data = pick_edge();
//         if (use_edge_pc)  reg_ex.pc_cur   = EDGE_VALS[idx_pc] & 32'hFFFF_FFFC;
//         if (use_edge_imm) reg_ex.imm_out  = pick_edge();
//         if (use_edge_mem) alu_mem         = pick_edge();
//         if (use_edge_wb)  alu_wb          = pick_edge();

//         // Đồng bộ field trùng nghĩa để ref và DUT dùng cùng giá trị
//         immgen      = reg_ex.imm_out;
//         rd_data_wb  = alu_wb;
//         reg_ex.pc_4 = reg_ex.pc_cur + 4;
//     endfunction

//     // ===== COPY / CLONE =====
//     function void copy(ex_stage_txn rhs);
//         if (rhs == null) return;

//         reg_ex       = rhs.reg_ex;
//         for_info_mem = rhs.for_info_mem;
//         for_info_wb  = rhs.for_info_wb;
//         src_a        = rhs.src_a;
//         src_b        = rhs.src_b;

//         sel_a        = rhs.sel_a;
//         sel_b        = rhs.sel_b;
//         immgen       = rhs.immgen;
//         alu_mem      = rhs.alu_mem;
//         alu_wb       = rhs.alu_wb;
//         rd_data_wb   = rhs.rd_data_wb;

//         alu_ctrl_in  = rhs.alu_ctrl_in;
//         sel_wb_mem   = rhs.sel_wb_mem;
//         pc4_mem      = rhs.pc4_mem;

//         ex_reg       = rhs.ex_reg;
//         for_ex_a     = rhs.for_ex_a;
//         for_ex_b     = rhs.for_ex_b;
//         A            = rhs.A;
//         B            = rhs.B;
//         rs2_fwd      = rhs.rs2_fwd;
//         alu_ctrl     = rhs.alu_ctrl;

//         expected_for_ex_a = rhs.expected_for_ex_a;
//         expected_for_ex_b = rhs.expected_for_ex_b;
//         expected_A        = rhs.expected_A;
//         expected_B        = rhs.expected_B;
//         expected_rs2_fwd  = rhs.expected_rs2_fwd;
//         expected_alu_ctrl = rhs.expected_alu_ctrl;
//         expected_alu      = rhs.expected_alu;
//         expected_ex_reg   = rhs.expected_ex_reg;
//     endfunction

//     function ex_stage_txn clone();
//         ex_stage_txn t = new();
//         t.copy(this);
//         return t;
//     endfunction

// endclass
































class ex_stage_txn;

    rand id_ex_reg_t reg_ex;
    rand for_info_t  for_info_mem;
    rand for_info_t  for_info_wb;
    rand logic [XLEN-1:0] alu_mem;
    rand logic [XLEN-1:0] alu_wb;

    ex_mem_reg_t ex_reg;
    ex_mem_reg_t expected_ex_reg;

    alu_ctrl_e alu_ctrl;
    // logic [1:0] sel_a;
    // logic [1:0] sel_b;
    logic [1:0] for_ex_a;
    logic [1:0] for_ex_b;
    logic [31:0] A;
    logic [31:0] B;
    // logic [31:0] alu_result;


    alu_ctrl_e expected_alu_ctrl;
    // logic [1:0] sel_a;
    // logic [1:0] sel_b;
    logic [1:0] expected_for_ex_a;
    logic [1:0] expected_for_ex_b;
    logic [31:0] expected_A;
    logic [31:0] expected_B;
    logic [31:0] expected_alu_result;
    



    constraint c_alu_ctrl {
        reg_ex.ex_ctrl.alu_op inside {ALU_ADD_SUB, ALU_RTYPE, ALU_ITYPE};
        reg_ex.f3 inside {F3_001, F3_010, F3_011, F3_100, F3_110, F3_111};
        reg_ex.f7_5 dist { 1 := 50 , 0 := 50};
    };


    localparam logic [31:0] CASE_BIEN [16] = '{
        32'h0000_0000, 32'h0000_0001, 32'hFFFF_FFFF, 32'hFFFF_FFFE,
        32'h7FFF_FFFF, 32'h8000_0000, 32'h8000_0001, 32'h0000_001F,
        32'h0000_0020, 32'hFFFF_FFE0, 32'hFFFF_F800, 32'h0000_07FF,
        32'h5555_5555, 32'hAAAA_AAAA, 32'h0000_FFFF, 32'hFFFF_0000
    };

    //     localparam logic [31:0] CASE_BIEN_32 [] = '{
    //     // Mốc số học
    //     32'h0000_0000, 32'h0000_0001, 32'h0000_0002,
    //     32'hFFFF_FFFF, 32'hFFFF_FFFE,
    //     // Mốc có dấu
    //     32'h7FFF_FFFF, 32'h8000_0000, 32'h8000_0001,
    //     // Mốc không dấu
    //     32'hFFFF_FFFD,
    //     // Lũy thừa 2 và 2^k - 1
    //     32'h0000_00FF, 32'h0000_0100,
    //     32'h0000_FFFF, 32'h0001_0000,
    //     32'h7FFF_FFFE, 32'h8000_0000,
    //     // Mẫu bit
    //     32'h5555_5555, 32'hAAAA_AAAA
    // };

    rand bit rs1_corner, rs2_corner;
    rand bit alu_m_corner, alu_w_corner;
    rand bit pc_cur_corner, immgen_corner;

    constraint c_bien{
        rs1_corner dist {1 := 20, 0 := 80};
        rs2_corner dist {1 := 20, 0 := 80};
        alu_m_corner dist {1 := 20, 0 := 80};
        alu_w_corner dist {1 := 20, 0 := 80};
        pc_cur_corner dist {1 := 20, 0 := 80};
        immgen_corner dist {1 := 20, 0 := 80};
    }

    // những data 32 bit thì 70% random
    //30 là dùng những data biên 
    constraint c_alu_mux {
        reg_ex.ex_ctrl.sel_a inside {RS1_EX,PC_CUR_EX, ZERO_EX};
        reg_ex.ex_ctrl.sel_b inside {RS2_EX,IMM_EX};

        rs1_corner -> reg_ex.rs1_data inside {CASE_BIEN};
        rs2_corner -> reg_ex.rs2_data inside {CASE_BIEN};
        alu_m_corner -> alu_mem inside {CASE_BIEN};
        alu_w_corner -> alu_wb inside {CASE_BIEN};
        pc_cur_corner -> reg_ex.pc_cur inside {CASE_BIEN};
        immgen_corner -> reg_ex.imm_out inside {CASE_BIEN};
    }

    constraint c_fwd {
        for_info_mem.mem_re dist {0 := 70, 1 := 30};
        for_info_mem.reg_en dist {0 := 70, 1 := 30};

        for_info_wb.mem_re dist {0 := 70, 1 := 30};
        for_info_wb.reg_en dist {0 := 70, 1 := 30};
    }


    function void copy (ex_stage_txn rhs);
        if ( rhs == null ) return;
        reg_ex = rhs.reg_ex;
        for_info_mem = rhs.for_info_mem;
        for_info_wb = rhs.for_info_wb;
        alu_mem = rhs.alu_mem;
        alu_wb = rhs.alu_wb;

        ex_reg = rhs.ex_reg;
        expected_ex_reg = rhs.expected_ex_reg;

        alu_ctrl = rhs.alu_ctrl;
        for_ex_a = rhs.for_ex_a;
        for_ex_b = rhs.for_ex_b;
        A = rhs.A;
        B = rhs.B;

        expected_alu_ctrl = rhs.expected_alu_ctrl;
        expected_for_ex_a = rhs.expected_for_ex_a;
        expected_for_ex_b = rhs.expected_for_ex_b;
        expected_A = rhs.expected_A;
        expected_B = rhs.expected_B;
    endfunction

    function ex_stage_txn clone();
        ex_stage_txn t = new();
        t.copy(this);
        return t;
    endfunction
endclass









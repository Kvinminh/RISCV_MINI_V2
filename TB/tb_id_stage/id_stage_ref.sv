// Ghép từ ref của các TB nhỏ: decode, immgen, hz_fwd, br_jump. Chỉ thêm regfile
class id_stage_ref;

    logic [XLEN-1:0] rf [32];
    decode_ref  dec_m = new();
    immgen_ref  imm_m = new();
    hz_fwd_ref  hz_m  = new();
    br_jump_ref bj_m  = new();

    function new();
        foreach (rf[i]) rf[i] = '0;          // bắt đầu ở trạng thái reset
    endfunction

    // Đọc regfile: trùng thanh ghi WB đang ghi thì thấy luôn giá trị mới
    function logic [XLEN-1:0] rf_read(riscv_reg_e rs, id_stage_txn txn);
        if (rs == REG_ZERO) return '0;
        if (txn.rst_n && txn.wb.reg_en && txn.wb.rd_addr == rs) return txn.wb.rd_data;
        return rf[rs];
    endfunction

    function void predict(id_stage_txn txn);
        decode_txn  d  = new();
        immgen_txn  im = new();
        hz_fwd_txn  hz = new();
        br_jump_txn bj = new();
        logic [31:0] ins;
        riscv_reg_e  r1, r2;

        if (!txn.rst_n) foreach (rf[i]) rf[i] = '0;

        ins = txn.reg_id.ins;
        r1  = riscv_reg_e'(ins[19:15]);
        r2  = riscv_reg_e'(ins[24:20]);

        d.ins = ins;
        dec_m.predict(d);

        im.ins     = ins;
        im.imm_sel = d.expected.deco.imm_sel;
        imm_m.predict(im);

        // forward trước, vì branch cần toán hạng đã forward
        hz.rs1_addr = r1;                       hz.rs2_addr = r2;
        hz.rs1_used = d.expected.rs1_used;      hz.rs2_used = d.expected.rs2_used;
        hz.jump_en  = d.expected.jump_en;       hz.br_en    = d.expected.deco.br_en;
        hz.for_info_ex  = txn.for_info_ex;
        hz.for_info_mem = txn.for_info_mem;
        hz.for_info_wb  = txn.for_info_wb;
        hz.br_taken = 0;
        hz_m.predict(hz);

        bj.rs1_data = rf_read(r1, txn);         bj.rs2_data = rf_read(r2, txn);
        bj.alu_ex   = txn.alu_ex;  bj.alu_mem = txn.alu_mem;  bj.alu_wb = txn.alu_wb;
        bj.for_id_a = hz.expected.for_id_a;     bj.for_id_b = hz.expected.for_id_b;
        bj.f3       = f3_e'(ins[14:12]);
        bj.br_en    = d.expected.deco.br_en;    bj.jalr     = d.expected.deco.jalr_en;
        bj.pc_cur   = txn.reg_id.pc_cur;        bj.imm      = im.expected.imm_out;
        bj_m.predict(bj);

        hz.br_taken = bj.expected.br_taken;     // có kết quả branch rồi mới tính flush
        hz_m.predict(hz);

        txn.expected.jump     = {d.expected.deco.jal_en, d.expected.deco.jalr_en, d.expected.deco.br_en,
                                 bj.expected.br_taken, bj.expected.pc_jump};
        txn.expected.hzd_ctrl = hz.expected.hzd_ctrl;

        txn.expected.id_reg.f3        = f3_e'(ins[14:12]);
        txn.expected.id_reg.f7_5      = ins[30];
        txn.expected.id_reg.pc_cur    = txn.reg_id.pc_cur;
        txn.expected.id_reg.pc_4      = txn.reg_id.pc_4;
        txn.expected.id_reg.imm_out   = im.expected.imm_out;
        txn.expected.id_reg.rd_addr   = riscv_reg_e'(ins[11:7]);
        txn.expected.id_reg.rs1_addr  = r1;
        txn.expected.id_reg.rs2_addr  = r2;
        txn.expected.id_reg.rs1_data  = rf_read(r1, txn);
        txn.expected.id_reg.rs2_data  = rf_read(r2, txn);
        txn.expected.id_reg.ex_ctrl   = d.expected.deco.ex_ctrl;
        txn.expected.id_reg.mem_ctrl  = d.expected.deco.mem_ctrl;
        txn.expected.id_reg.extension = d.expected.deco.extension;
        txn.expected.id_reg.wb_ctrl   = d.expected.deco.wb_ctrl;

        // Regfile ghi ở cạnh clock, x0 luôn = 0
        if (txn.rst_n && txn.wb.reg_en && txn.wb.rd_addr != REG_ZERO)
            rf[txn.wb.rd_addr] = txn.wb.rd_data;
    endfunction
endclass

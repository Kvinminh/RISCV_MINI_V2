import isa_pkg::*;
import ctrl_pkg::*;
import core_pkg::*;

class mem_stage_test;
    virtual mem_stage_if vif;
    mem_stage_env env;

    int num_txn;
    int direct_pass = 0;
    int direct_fail = 0;
    int known_fail  = 0;
    bit known_mode  = 0;      // bật khi chạy case đã biết là sai trên RTL

    // Cờ bật khi đã chốt spec (VP: mục "điểm cần chốt")
    localparam bit CHK_MISALIGN = 1'b0;   // F01-V12/13, F02-V09/10
    localparam bit CHK_UNMAPPED = 1'b0;   // F01-V10/14/15

    // Địa chỉ
    localparam int SRAM_SIZE = 32'h1000;  // TODO: chỉnh theo SRAM thật
    localparam logic [XLEN-1:0] SRAM_BASE = 32'h0000_0000;
    localparam logic [XLEN-1:0] SRAM_A    = 32'h0000_0100;
    localparam logic [XLEN-1:0] SRAM_LAST = 32'(SRAM_SIZE - 4);
    localparam logic [XLEN-1:0] UART_A    = 32'h4000_0000;
    localparam logic [XLEN-1:0] UART_LAST = 32'h4000_0FFC;
    localparam logic [XLEN-1:0] GPIO_A    = 32'h4000_1000;
    localparam logic [XLEN-1:0] UNMAP_A   = 32'h1000_0000;
    localparam logic [XLEN-1:0] UNMAP2_A  = 32'h4000_2000;
    localparam logic [XLEN-1:0] ALIAS_A   = 32'h4010_0000;

    // Dữ liệu
    localparam logic [XLEN-1:0] PCV      = 32'h0000_1000;
    localparam logic [XLEN-1:0] RAW_MIX  = 32'h807F_C35A; // B3=80 B2=7F B1=C3 B0=5A
    localparam logic [XLEN-1:0] RAW_EXT  = 32'h7FFF_8000; // H0=8000 (âm), H1=7FFF
    localparam logic [XLEN-1:0] RAW_ZERO = 32'h0000_0000;
    localparam logic [XLEN-1:0] RAW_ONES = 32'hFFFF_FFFF;
    localparam logic [XLEN-1:0] WVAL     = 32'h1122_3344; // rs2 cho store
    localparam logic [XLEN-1:0] UVAL     = 32'h0000_00A5; // uart_rdata
    localparam logic [XLEN-1:0] JUNK     = 32'hDEAD_BEEF; // rác, kiểm tra mux chọn đúng
    localparam riscv_reg_e      RD0      = riscv_reg_e'(0);
    localparam riscv_reg_e      RD3      = riscv_reg_e'(3);

    // Pool dữ liệu biên (dùng cho sweep)
    logic [XLEN-1:0] data_pool [0:11] = '{
        32'h0000_0000, 32'hFFFF_FFFF, 32'h0000_0080, 32'h0000_007F,
        32'h0000_00FF, 32'h0000_8000, 32'h0000_7FFF, 32'h8000_0000,
        32'h7FFF_FFFF, 32'h807F_C35A, 32'h7FFF_8000, 32'h5555_5555
    };

    f3_e ld_f3s [5] = '{F3_000, F3_001, F3_010, F3_100, F3_101};
    f3_e st_f3s [3] = '{F3_000, F3_001, F3_010};

    // Ngữ cảnh case hiện tại, dùng để in input ngay dưới kết quả sai
    string           cur_name  = "";
    ex_mem_reg_t     cur_r;
    logic [XLEN-1:0] cur_srd   = '0;
    logic [XLEN-1:0] cur_urd   = '0;
    bit              cur_shown = 0;

    function new(virtual mem_stage_if vif, int num_txn);
        this.vif     = vif;
        this.num_txn = num_txn;
        env          = new(vif, num_txn);
    endfunction

    //////////////////////////////////////////
    // HELPERS
    //////////////////////////////////////////

    function ex_mem_reg_t mk(f3_e f3, logic [XLEN-1:0] alu_v, logic [XLEN-1:0] rs2v,
                             logic re, logic wri, logic en,
                             wb_sel_e sel, riscv_reg_e rd);
        ex_mem_reg_t r;
        r = '0;
        r.f3                = f3;
        r.pc_4              = PCV + 4;
        r.alu               = alu_v;
        r.rs2_data          = rs2v;
        r.rd_addr           = rd;
        r.extension         = (f3 == F3_000) || (f3 == F3_001); // LB/LH sign-extend
        r.mem_ctrl.dmem_re  = re;
        r.mem_ctrl.dmem_wri = wri;
        r.wb_ctrl.reg_en    = en;
        r.wb_ctrl.sel_wb    = sel;
        return r;
    endfunction

    // Load: rd=x3, reg_en=1, sel=MEM_RDATA
    function ex_mem_reg_t ld(f3_e f3, logic [XLEN-1:0] a);
        return mk(f3, a, '0, 1'b1, 1'b0, 1'b1, MEM_RDATA, RD3);
    endfunction

    // Store: rd=x3, reg_en=0
    function ex_mem_reg_t st(f3_e f3, logic [XLEN-1:0] a, logic [XLEN-1:0] d);
        return mk(f3, a, d, 1'b0, 1'b1, 1'b0, ALU_MEM, RD3);
    endfunction

    // Mask lane theo spec (địa chỉ đã căn chỉnh)
    function logic [3:0] ref_mask(f3_e f3, logic [1:0] off);
        case (f3)
            F3_000, F3_100: return 4'b0001 << off;
            F3_001, F3_101: return off[1] ? 4'b1100 : 4'b0011;
            F3_010:         return 4'b1111;
            default:        return '0;
        endcase
    endfunction

    // Dữ liệu ghi: rs2 dịch vào đúng lane
    function logic [XLEN-1:0] ref_wdata(logic [1:0] off, logic [XLEN-1:0] rs2v);
        return rs2v << (int'(off) * 8);
    endfunction

    // Thiết bị theo spec (decode đủ bit [31:12])
    function dev_sel_e ref_dev(logic [XLEN-1:0] a, logic re, logic wri);
        if (!(re || wri))          return DEV_NONE;
        if (a[31:28] == 4'h0)      return DEV_SRAM;  // TODO: kiểm tra SRAM_SIZE (F01-V10)
        if (a[31:12] == 20'h40000) return DEV_UART;
        if (a[31:12] == 20'h40001) return DEV_GPIO;
        return DEV_NONE;
    endfunction

    // Mô hình tham chiếu cho load: lane theo offset, mở rộng theo f3
    function logic [XLEN-1:0] ref_load(f3_e f3, logic [1:0] off, logic [XLEN-1:0] raw);
        logic [7:0]  b;
        logic [15:0] h;
        b = raw[int'(off)*8 +: 8];
        h = off[1] ? raw[31:16] : raw[15:0];
        case (f3)
            F3_000:  return {{24{b[7]}},  b};
            F3_001:  return {{16{h[15]}}, h};
            F3_010:  return raw;
            F3_100:  return {24'h0, b};
            F3_101:  return {16'h0, h};
            default: return '0;
        endcase
    endfunction

    // Chọn ngẫu nhiên: 50% lấy từ pool biên, 50% lấy số ngẫu nhiên
    function automatic logic [XLEN-1:0] rnd_or_pool();
        return ($urandom % 2 != 0) ? data_pool[$urandom % 12] : 32'($urandom);
    endfunction

    // Ghi lại ngữ cảnh case hiện tại
    task set_cur(string name, ex_mem_reg_t r, logic [XLEN-1:0] srd, logic [XLEN-1:0] urd);
        cur_name  = name;
        cur_r     = r;
        cur_srd   = srd;
        cur_urd   = urd;
        cur_shown = 0;
    endtask

    // In input của case đang lỗi, ngay dưới dòng kết quả sai (chỉ in 1 lần / case)
    task show_in();
        if (!cur_shown) begin
            cur_shown = 1;
            $display("      >> INPUT [%s]: f3=%0d alu=%08h rs2=%08h re=%0b wri=%0b en=%0b sel=%0d rd=%0d",
                     cur_name, cur_r.f3, cur_r.alu, cur_r.rs2_data,
                     cur_r.mem_ctrl.dmem_re, cur_r.mem_ctrl.dmem_wri,
                     cur_r.wb_ctrl.reg_en, cur_r.wb_ctrl.sel_wb, cur_r.rd_addr);
            $display("      >> sram_rdata=%08h uart_rdata=%08h", cur_srd, cur_urd);
        end
    endtask

    //////////////////////////////////////////
    // DRIVE / CHECK
    //////////////////////////////////////////

    // mem_stage là tổ hợp: gán input rồi chờ ổn định
    task drive(ex_mem_reg_t r, logic [XLEN-1:0] srd, logic [XLEN-1:0] urd);
        vif.reg_mem     = r;
        vif.sram_rdata  = srd;
        vif.uart_rdata  = urd;
        #1;
    endtask

    task chk(string tag, logic [XLEN-1:0] act, logic [XLEN-1:0] e_val);
        if (act !== e_val) begin
            if (known_mode) begin
                known_fail++;
                $display("[KNOWN][FAIL] %s actual=%08h expected=%08h", tag, act, e_val);
            end
            else begin
                direct_fail++;
                $display("[DIRECT][FAIL] %s actual=%08h expected=%08h", tag, act, e_val);
            end
            show_in();
        end
        else begin
            direct_pass++;
        end
    endtask

    // Một case: drive rồi kiểm tra toàn bộ output (F01, F02, F03, F04)
    // e_rd: giá trị mem_rdata kỳ vọng, chỉ kiểm tra khi là load
    task run_case(string name, ex_mem_reg_t r,
                  logic [XLEN-1:0] srd, logic [XLEN-1:0] urd,
                  logic [XLEN-1:0] e_rd);
        logic            re, wri;
        dev_sel_e        e_dev;
        logic [XLEN-1:0] e_raw;

        re    = r.mem_ctrl.dmem_re;
        wri   = r.mem_ctrl.dmem_wri;
        e_dev = ref_dev(r.alu, re, wri);
        e_raw = (e_dev == DEV_SRAM) ? srd :
                (e_dev == DEV_UART) ? urd : '0;

        set_cur(name, r, srd, urd);
        drive(r, srd, urd);

        // Decode và đường đọc
        chk($sformatf("%s.dev_sel", name), 32'(vif.dev_sel),  32'(e_dev));
        chk($sformatf("%s.raw",     name), vif.mem_rdata_raw, e_raw);

        // F03: data ra pipeline MEM/WB
        chk($sformatf("%s.pc_4",       name), vif.mem_reg.pc_4,                 r.pc_4);
        chk($sformatf("%s.alu_result", name), vif.mem_reg.alu_result,           r.alu);
        chk($sformatf("%s.rd",         name), 32'(vif.mem_reg.rd_addr),         32'(r.rd_addr));
        chk($sformatf("%s.reg_en",     name), 32'(vif.mem_reg.wb_ctrl.reg_en),  32'(r.wb_ctrl.reg_en));
        chk($sformatf("%s.sel_wb",     name), 32'(vif.mem_reg.wb_ctrl.sel_wb),  32'(r.wb_ctrl.sel_wb));
        if (re)
            chk($sformatf("%s.mem_rdata", name), vif.mem_reg.mem_rdata, e_rd);

        // F02: đường store
        if (wri && (e_dev == DEV_SRAM)) begin
            chk($sformatf("%s.sram_we",    name), 32'(vif.sram_we),   32'd1);
            chk($sformatf("%s.sram_mask",  name), 32'(vif.sram_mask), 32'(ref_mask(r.f3, r.alu[1:0])));
            chk($sformatf("%s.sram_wdata", name), vif.sram_wdata,     ref_wdata(r.alu[1:0], r.rs2_data));
        end
        else begin
            chk($sformatf("%s.sram_we", name), 32'(vif.sram_we), 32'd0);
        end

        if (wri && (e_dev == DEV_UART)) begin
            chk($sformatf("%s.uart_valid", name), 32'(vif.uart_tx_valid), 32'd1);
            chk($sformatf("%s.uart_data",  name), 32'(vif.uart_tx_data),  32'(r.rs2_data[7:0]));
        end
        else begin
            chk($sformatf("%s.uart_valid", name), 32'(vif.uart_tx_valid), 32'd0);
        end

        // F04: forward
        chk($sformatf("%s.for_rd",     name), 32'(vif.for_mem_reg.rd_addr), 32'(r.rd_addr));
        chk($sformatf("%s.for_reg_en", name), 32'(vif.for_mem_reg.reg_en), 32'(r.wb_ctrl.reg_en));
        chk($sformatf("%s.for_mem_re", name), 32'(vif.for_mem_reg.mem_re), 32'(re));
    endtask

    // Misaligned: policy = trap, không ghi memory
    task run_misalign(string name, ex_mem_reg_t r);
        set_cur(name, r, JUNK, UVAL);
        drive(r, JUNK, UVAL);
        chk($sformatf("%s.trap",  name), 32'(vif.trap_misaligned), 32'd1);
        chk($sformatf("%s.no_we", name), 32'(vif.sram_we),         32'd0);
    endtask

    //////////////////////////////////////////
    // VF-F01: LOAD
    //////////////////////////////////////////
    task run_f01();
        // V01 normal: LW
        run_case("VF-F01-01 LW", ld(F3_010, SRAM_A), RAW_MIX, JUNK, 32'h807F_C35A);

        // V02 LB, bit7=0 -> zero-extend
        run_case("VF-F01-02 LB off0", ld(F3_000, SRAM_A + 0), RAW_MIX, JUNK, 32'h0000_005A);
        run_case("VF-F01-02 LB off2", ld(F3_000, SRAM_A + 2), RAW_MIX, JUNK, 32'h0000_007F);

        // V03 LB, bit7=1 -> sign-extend
        run_case("VF-F01-03 LB off1", ld(F3_000, SRAM_A + 1), RAW_MIX, JUNK, 32'hFFFF_FFC3);
        run_case("VF-F01-03 LB off3", ld(F3_000, SRAM_A + 3), RAW_MIX, JUNK, 32'hFFFF_FF80);

        // V04 LBU, bit7=1 -> zero-extend
        run_case("VF-F01-04 LBU off1", ld(F3_100, SRAM_A + 1), RAW_MIX, JUNK, 32'h0000_00C3);
        run_case("VF-F01-04 LBU off3", ld(F3_100, SRAM_A + 3), RAW_MIX, JUNK, 32'h0000_0080);

        // V05 LH off0/off2, bit15=1 -> sign-extend
        run_case("VF-F01-05 LH off0", ld(F3_001, SRAM_A + 0), RAW_MIX, JUNK, 32'hFFFF_C35A);
        run_case("VF-F01-05 LH off2", ld(F3_001, SRAM_A + 2), RAW_MIX, JUNK, 32'hFFFF_807F);

        // V06 LHU, bit15=1 -> zero-extend
        run_case("VF-F01-06 LHU off0", ld(F3_101, SRAM_A + 0), RAW_MIX, JUNK, 32'h0000_C35A);
        run_case("VF-F01-06 LHU off2", ld(F3_101, SRAM_A + 2), RAW_MIX, JUNK, 32'h0000_807F);

        // V07 load từ UART (srd=JUNK để kiểm tra mux chọn đúng)
        run_case("VF-F01-07 LW UART",  ld(F3_010, UART_A), JUNK, UVAL, 32'h0000_00A5);
        run_case("VF-F01-07 LB UART",  ld(F3_000, UART_A), JUNK, UVAL, 32'hFFFF_FFA5);
        run_case("VF-F01-07 LBU UART", ld(F3_100, UART_A), JUNK, UVAL, 32'h0000_00A5);

        // V08 giá trị biên dấu
        run_case("VF-F01-08 LH 8000",  ld(F3_001, SRAM_A + 0), RAW_EXT,  JUNK, 32'hFFFF_8000);
        run_case("VF-F01-08 LH 7FFF",  ld(F3_001, SRAM_A + 2), RAW_EXT,  JUNK, 32'h0000_7FFF);
        run_case("VF-F01-08 LB 00",    ld(F3_000, SRAM_A),     RAW_ZERO, JUNK, 32'h0000_0000);
        run_case("VF-F01-08 LB FF",    ld(F3_000, SRAM_A),     RAW_ONES, JUNK, 32'hFFFF_FFFF);
        run_case("VF-F01-08 LBU FF",   ld(F3_100, SRAM_A),     RAW_ONES, JUNK, 32'h0000_00FF);

        // V09 biên SRAM
        run_case("VF-F01-09 LW base", ld(F3_010, SRAM_BASE), RAW_ZERO, JUNK, 32'h0000_0000);
        run_case("VF-F01-09 LW last", ld(F3_010, SRAM_LAST), RAW_ONES, JUNK, 32'hFFFF_FFFF);

        // V11 biên UART
        run_case("VF-F01-11 LBU UART last", ld(F3_100, UART_LAST), JUNK, UVAL, 32'h0000_00A5);
    endtask

    //////////////////////////////////////////
    // VF-F02: STORE
    //////////////////////////////////////////
    task run_f02();
        // V01 normal: SW
        run_case("VF-F02-01 SW", st(F3_010, SRAM_A, WVAL), JUNK, JUNK, '0);

        // V02 SB offset 0..3
        run_case("VF-F02-02 SB off0", st(F3_000, SRAM_A + 0, WVAL), JUNK, JUNK, '0);
        run_case("VF-F02-02 SB off1", st(F3_000, SRAM_A + 1, WVAL), JUNK, JUNK, '0);
        run_case("VF-F02-02 SB off2", st(F3_000, SRAM_A + 2, WVAL), JUNK, JUNK, '0);
        run_case("VF-F02-02 SB off3", st(F3_000, SRAM_A + 3, WVAL), JUNK, JUNK, '0);

        // V03 SH offset 0 và 2
        run_case("VF-F02-03 SH off0", st(F3_001, SRAM_A + 0, WVAL), JUNK, JUNK, '0);
        run_case("VF-F02-03 SH off2", st(F3_001, SRAM_A + 2, WVAL), JUNK, JUNK, '0);

        // V04 SB/SH/SW -> UART
        run_case("VF-F02-04 SB UART", st(F3_000, UART_A, WVAL), JUNK, JUNK, '0);
        run_case("VF-F02-04 SH UART", st(F3_001, UART_A, WVAL), JUNK, JUNK, '0);
        run_case("VF-F02-04 SW UART", st(F3_010, UART_A, WVAL), JUNK, JUNK, '0);

        // V05 store -> unmapped / GPIO: không ghi (spec đã rõ, không phụ thuộc policy trap)
        run_case("VF-F02-05 SW unmapped", st(F3_010, UNMAP_A, WVAL), JUNK, JUNK, '0);
        run_case("VF-F02-05 SW GPIO",     st(F3_010, GPIO_A,  WVAL), JUNK, JUNK, '0);

        // V06 biên data
        run_case("VF-F02-06 SW 0",        st(F3_010, SRAM_A + 0, 32'h0000_0000), JUNK, JUNK, '0);
        run_case("VF-F02-06 SW FFFFFFFF", st(F3_010, SRAM_A + 0, RAW_ONES),      JUNK, JUNK, '0);
        run_case("VF-F02-06 SB FF off3",  st(F3_000, SRAM_A + 3, 32'h0000_00FF), JUNK, JUNK, '0);

        // V07 biên SRAM / V08 biên UART
        run_case("VF-F02-07 SW last",      st(F3_010, SRAM_LAST, WVAL), JUNK, JUNK, '0);
        run_case("VF-F02-08 SW UART last", st(F3_010, UART_LAST, WVAL), JUNK, JUNK, '0);
    endtask

    //////////////////////////////////////////
    // VF-F03: DATA RA PIPELINE MEM/WB
    //////////////////////////////////////////
    task run_f03();
        // F03-01: ALU_MEM -> alu_result
        run_case("VF-F03-01 ALU_MEM",
                 mk(F3_000, 32'h0000_0077, WVAL, 1'b0, 1'b0, 1'b1, ALU_MEM, RD3),
                 JUNK, UVAL, '0);

        // F03-02: PC4_MEM -> pc_4 đi qua, sel giữ nguyên
        run_case("VF-F03-02 PC4_MEM",
                 mk(F3_000, 32'h0000_0000, '0, 1'b0, 1'b0, 1'b1, PC4_MEM, RD3),
                 JUNK, UVAL, '0);

        // F03-03: load write-back data (word)
        run_case("VF-F03-03 LW wb", ld(F3_010, SRAM_A), RAW_MIX, JUNK, 32'h807F_C35A);

        // F03-04: load write-back data (sign-extend)
        run_case("VF-F03-04 LB wb", ld(F3_000, SRAM_A + 1), RAW_MIX, JUNK, 32'hFFFF_FFC3);

        // F03-05: store -> reg_en=0 đi qua
        run_case("VF-F03-05 SW reg_en=0", st(F3_010, SRAM_A, WVAL), JUNK, UVAL, '0);

        // F03-06: rd=x0 đi qua, việc bỏ qua x0 nằm ở WB
        run_case("VF-F03-06 rd=x0",
                 mk(F3_000, 32'h0000_0077, '0, 1'b0, 1'b0, 1'b1, ALU_MEM, RD0),
                 JUNK, UVAL, '0);
    endtask

    //////////////////////////////////////////
    // VF-F04: THÔNG TIN FORWARD RA
    //////////////////////////////////////////
    task run_f04();
        // F04-01: load trong MEM -> mem_re=1 (nguồn stall/load-use)
        run_case("VF-F04-01 load SRAM", ld(F3_010, SRAM_A), RAW_MIX, JUNK, 32'h807F_C35A);
        run_case("VF-F04-01 load UART", ld(F3_010, UART_A), JUNK, UVAL, 32'h0000_00A5);

        // F04-02: ALU trong MEM -> mem_re=0, reg_en=1
        run_case("VF-F04-02 ALU",
                 mk(F3_000, 32'h0000_0077, WVAL, 1'b0, 1'b0, 1'b1, ALU_MEM, RD3),
                 JUNK, UVAL, '0);

        // F04-03: store trong MEM -> reg_en=0, mem_re=0 (không forward)
        run_case("VF-F04-03 store", st(F3_010, SRAM_A, WVAL), JUNK, UVAL, '0);

        // F04-04: PC4 write (JAL/JALR) -> rd và reg_en đi qua
        run_case("VF-F04-04 PC4",
                 mk(F3_000, 32'h0000_0000, '0, 1'b0, 1'b0, 1'b1, PC4_MEM, RD3),
                 JUNK, UVAL, '0);

        // F04-05: rd=x0 -> đi qua, forward unit phải tự gating
        run_case("VF-F04-05 rd=x0",
                 mk(F3_000, 32'h0000_0077, '0, 1'b0, 1'b0, 1'b1, ALU_MEM, RD0),
                 JUNK, UVAL, '0);

        // F04-06: NOP -> tất cả về 0
        run_case("VF-F04-06 NOP",
                 mk(F3_000, '0, '0, 1'b0, 1'b0, 1'b0, ALU_MEM, RD0),
                 JUNK, UVAL, '0);
    endtask

    //////////////////////////////////////////
    // CORNER / BOUNDARY
    //////////////////////////////////////////
    task run_corner();
        // F01-V16: aliasing UART (bit[27:16] bị bỏ qua trong decoder)
        // Kỳ vọng spec: NONE. Đang biết là FAIL trên RTL hiện tại.
        known_mode = 1;
        run_case("VF-F01-16 alias UART", ld(F3_010, ALIAS_A), RAW_MIX, UVAL, 32'h0000_0000);
        known_mode = 0;

        // F01-V17: funct3 không hợp lệ -> mask=0, data=0
        run_case("VF-F01-17 f3 invalid", ld(f3_e'(3'b011), SRAM_A), RAW_MIX, JUNK, 32'h0000_0000);

        // F01-V18: không read, không write -> dev=NONE
        run_case("VF-F01-18 no access",
                 mk(F3_010, SRAM_A, '0, 1'b0, 1'b0, 1'b0, ALU_MEM, RD3),
                 RAW_MIX, JUNK, 32'h0000_0000);

        // Misaligned (gated)
        if (CHK_MISALIGN) begin
            run_misalign("VF-F01-12 LW off1", ld(F3_010, SRAM_A + 1));
            run_misalign("VF-F01-13 LH off1", ld(F3_001, SRAM_A + 1));
            run_misalign("VF-F02-09 SW off1", st(F3_010, SRAM_A + 1, WVAL));
            run_misalign("VF-F02-10 SH off1", st(F3_001, SRAM_A + 1, WVAL));
        end
        else begin
            $display("[SKIP] misaligned: chờ chốt policy (F01-V12/13, F02-V09/10)");
        end

        // Unmapped / GPIO load (gated: policy trả 0 hay trap chưa chốt)
        if (CHK_UNMAPPED) begin
            run_case("VF-F01-10 unmapped", ld(F3_010, UNMAP_A),  RAW_MIX, JUNK, 32'h0);
            run_case("VF-F01-14 unmapped", ld(F3_010, UNMAP2_A), RAW_MIX, JUNK, 32'h0);
            run_case("VF-F01-15 GPIO load", ld(F3_010, GPIO_A),  RAW_MIX, JUNK, 32'h0);
        end
        else begin
            $display("[SKIP] unmapped/GPIO load: chờ chốt policy (F01-V10/14/15)");
        end
    endtask

    //////////////////////////////////////////
    // SWEEP RANDOM (kỳ vọng từ mô hình tham chiếu)
    //////////////////////////////////////////

    // Load từ SRAM: địa chỉ + offset + dữ liệu ngẫu nhiên hoặc lấy từ pool biên
    task sweep_load_sram(int n);
        f3_e             f3;
        logic [1:0]      off;
        logic [XLEN-1:0] a, raw, urd;
        for (int i = 0; i < n; i++) begin
            f3  = ld_f3s[$urandom % 5];
            off = 2'($urandom);
            if (f3 == F3_001 || f3 == F3_101) off = {off[1], 1'b0};  // LH/LHU: căn 2 byte
            if (f3 == F3_010)                 off = 2'b00;           // LW: căn 4 byte
            a   = SRAM_BASE + ((32'($urandom) % (SRAM_SIZE/4)) << 2) + 32'(off);
            raw = rnd_or_pool();
            urd = 32'($urandom);
            run_case($sformatf("SW-LD-SRAM %0d f3=%0d a=%08h", i, f3, a),
                     ld(f3, a), raw, urd, ref_load(f3, a[1:0], raw));
        end
    endtask

    // Load từ UART: offset 0, kiểm tra mux chọn uart_rdata
    task sweep_load_uart(int n);
        f3_e             f3;
        logic [XLEN-1:0] a, srd, urd;
        for (int i = 0; i < n; i++) begin
            f3  = ld_f3s[$urandom % 5];
            a   = UART_A + ((32'($urandom) % 1024) << 2);
            srd = 32'($urandom);
            urd = rnd_or_pool();
            run_case($sformatf("SW-LD-UART %0d f3=%0d a=%08h", i, f3, a),
                     ld(f3, a), srd, urd, ref_load(f3, 2'b00, urd));
        end
    endtask

    // Store vào SRAM (70%) và UART (30%)
    task sweep_store(int n);
        f3_e             f3;
        logic [1:0]      off;
        logic [XLEN-1:0] a, d;
        for (int i = 0; i < n; i++) begin
            f3 = st_f3s[$urandom % 3];
            d  = rnd_or_pool();
            if (($urandom % 10) < 7) begin
                off = 2'($urandom);
                if (f3 == F3_001) off = {off[1], 1'b0};
                if (f3 == F3_010) off = 2'b00;
                a = SRAM_BASE + ((32'($urandom) % (SRAM_SIZE/4)) << 2) + 32'(off);
            end
            else begin
                off = 2'b00;
                a   = UART_A + ((32'($urandom) % 1024) << 2);
            end
            run_case($sformatf("SW-ST %0d f3=%0d a=%08h d=%08h", i, f3, a, d),
                     st(f3, a, d), JUNK, JUNK, '0);
        end
    endtask

    task run_sweep(int n);
        sweep_load_sram(n);
        sweep_load_uart(n / 2);
        sweep_store(n);

        // f3 không hợp lệ -> data=0 (đồng bộ với F01-V17)
        run_case("VF-F01-17b f3=110", ld(f3_e'(3'b110), SRAM_A), RAW_MIX, JUNK, '0);
        run_case("VF-F01-17c f3=111", ld(f3_e'(3'b111), SRAM_A), RAW_MIX, JUNK, '0);
    endtask

    //////////////////////////////////////////
    // DIRECT TEST
    //////////////////////////////////////////

    task direct_idle();
        drive(mk(F3_000, '0, '0, 1'b0, 1'b0, 1'b0, ALU_MEM, RD0), '0, '0);
    endtask

    task run_direct_tests();
        direct_pass = 0;
        direct_fail = 0;
        known_fail  = 0;

        direct_idle();

        run_f01();
        run_f02();
        run_f03();
        run_f04();
        run_corner();
        run_sweep(200);      // tăng lên 2000 nếu cần phủ rộng hơn

        $display("========================================");
        $display("[DIRECT] PASS=%0d FAIL=%0d KNOWN=%0d", direct_pass, direct_fail, known_fail);
        $display("========================================");
    endtask

    //////////////////////////////////////////
    // RANDOM OOP TEST
    //////////////////////////////////////////

    task run_random_tests();
        $display("");
        $display("============================================================");
        $display("                  MEM_STAGE OOP RANDOM TEST");
        $display("============================================================");

        direct_idle();
        env.run();

        repeat (5) @(posedge vif.clk);
        #1;

        $display("[OOP] Random generation completed.");
    endtask

    //////////////////////////////////////////
    // FINAL REPORT
    //////////////////////////////////////////

    task report();
        $display("");
        $display("============================================================");
        $display("                  MEM_STAGE FINAL REPORT");
        $display("============================================================");

        $display("[DIRECT] PASS=%0d FAIL=%0d KNOWN=%0d", direct_pass, direct_fail, known_fail);

        env.scoreboard.report();

        if ((direct_fail == 0) && (env.scoreboard.fail == 0))
            $display("[FINAL] FUNCTIONAL CHECKING = PASS");
        else
            $display("[FINAL] FUNCTIONAL CHECKING = FAIL");

        $display("============================================================");
    endtask

    task run();
        run_direct_tests();
        run_random_tests();
        report();

        if ((direct_fail != 0) || (env.scoreboard.fail != 0))
            $fatal(1, "[MEM_STAGE] UNEXPECTED FAIL: direct=%0d sb=%0d",
                   direct_fail, env.scoreboard.fail);
        else
            $display("[MEM_STAGE] PASSED (known bugs = %0d)", known_fail);
    endtask

endclass
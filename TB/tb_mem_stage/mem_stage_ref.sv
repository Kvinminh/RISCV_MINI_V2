class mem_stage_ref;

    // =========================================================
    // 1. Address decoder (mirror addres_decodet)
    // =========================================================
    function void decode_ref(mem_stage_txn t);
        logic [31:0] addr;
        logic        valid_req;

        addr      = t.reg_mem.alu;
        valid_req = t.reg_mem.mem_ctrl.dmem_re || t.reg_mem.mem_ctrl.dmem_wri;

        t.expected_dev_sel = DEV_NONE;

        if (valid_req) begin
            case (addr[31:28])
                4'h0: t.expected_dev_sel = DEV_SRAM;
                4'h4: begin
                    case (addr[15:12])
                        4'h0:    t.expected_dev_sel = DEV_UART;
                        4'h1:    t.expected_dev_sel = DEV_GPIO;
                        default: t.expected_dev_sel = DEV_NONE;
                    endcase
                end
                default: t.expected_dev_sel = DEV_NONE;
            endcase
        end
    endfunction

    // =========================================================
    // 2. LSU ctrl (mirror lsu_ctrl)
    // =========================================================
    function void lsu_ref(mem_stage_txn t);
        logic [1:0] off;

        off = t.reg_mem.alu[1:0];
        t.expected_mask = '0;

        case (t.reg_mem.f3)
            F3_000, F3_100: begin          // LB / LBU / SB
                case (off)
                    2'b00: t.expected_mask = 4'b0001;
                    2'b01: t.expected_mask = 4'b0010;
                    2'b10: t.expected_mask = 4'b0100;
                    2'b11: t.expected_mask = 4'b1000;
                endcase
            end
            F3_001, F3_101: begin          // LH / LHU / SH
                t.expected_mask = off[1] ? 4'b1100 : 4'b0011;
            end
            F3_010:  t.expected_mask = 4'b1111;   // LW / SW
            default: t.expected_mask = '0;
        endcase
    endfunction

    // =========================================================
    // 3. Store unit (mirror store_unit)
    // =========================================================
    function void store_ref(mem_stage_txn t);
        logic [31:0] rs2;

        rs2 = t.reg_mem.rs2_data;

        // SRAM write data: dịch byte/halfword về đúng lane
        case (t.reg_mem.alu[1:0])
            2'b00: t.expected_sram_wdata = rs2;
            2'b01: t.expected_sram_wdata = {rs2[23:0], 8'h00};
            2'b10: t.expected_sram_wdata = {rs2[15:0], 16'h0000};
            2'b11: t.expected_sram_wdata = {rs2[7:0],  24'h000000};
        endcase

        // SRAM channel
        t.expected_sram_we   = (t.expected_dev_sel == DEV_SRAM) ? t.reg_mem.mem_ctrl.dmem_wri : 1'b0;
        t.expected_sram_mask = (t.expected_dev_sel == DEV_SRAM) ? t.expected_mask : 4'b0000;

        // UART channel (tx_data không phụ thuộc dev_sel, giống DUT)
        t.expected_uart_tx_valid = (t.expected_dev_sel == DEV_UART) ? t.reg_mem.mem_ctrl.dmem_wri : 1'b0;
        t.expected_uart_tx_data  = rs2[7:0];
    endfunction

    // =========================================================
    // 4. Read data mux (mirror read_data_mux)
    // =========================================================
    function void rdata_mux_ref(mem_stage_txn t);
        case (t.expected_dev_sel)
            DEV_SRAM: t.expected_mem_rdata_raw = t.sram_rdata;
            DEV_UART: t.expected_mem_rdata_raw = t.uart_rdata;
            default:  t.expected_mem_rdata_raw = 32'h0000_0000;
        endcase
    endfunction

    // =========================================================
    // 5. Load unit (mirror load_unit)
    // =========================================================
    function void load_ref(mem_stage_txn t);
        logic [31:0] raw, aligned;
        logic [3:0]  m;

        raw = t.expected_mem_rdata_raw;
        m   = t.expected_mask;

        case (m)
            4'b0001: aligned = {24'h0, raw[7:0]};
            4'b0010: aligned = {24'h0, raw[15:8]};
            4'b0100: aligned = {24'h0, raw[23:16]};
            4'b1000: aligned = {24'h0, raw[31:24]};
            4'b0011: aligned = {16'h0, raw[15:0]};
            4'b1100: aligned = {16'h0, raw[31:16]};
            4'b1111: aligned = raw;
            default: aligned = 32'h0;
        endcase

        t.expected_mem_rdata = aligned;

        if (t.reg_mem.extension) begin
            case (m)
                4'b0001, 4'b0010, 4'b0100, 4'b1000:
                    if (aligned[7])  t.expected_mem_rdata = {24'hFF_FFFF, aligned[7:0]};
                4'b0011, 4'b1100:
                    if (aligned[15]) t.expected_mem_rdata = {16'hFFFF, aligned[15:0]};
                default: ;
            endcase
        end
    endfunction

    // =========================================================
    // 6. Output packing (mirror pack_mem_wb / pack_for_info)
    // =========================================================
    function void pack_ref(mem_stage_txn t);
        // MEM/WB: các field không gán được reset về 0
        t.expected_mem_reg = '0;
        t.expected_mem_reg.pc_4       = t.reg_mem.pc_4;
        t.expected_mem_reg.alu_result = t.reg_mem.alu;
        t.expected_mem_reg.mem_rdata  = t.expected_mem_rdata;
        t.expected_mem_reg.rd_addr    = t.reg_mem.rd_addr;
        t.expected_mem_reg.wb_ctrl    = t.reg_mem.wb_ctrl;

        // Forward info
        t.expected_for_mem_reg = '0;
        t.expected_for_mem_reg.rd_addr = t.reg_mem.rd_addr;
        t.expected_for_mem_reg.mem_re  = t.reg_mem.mem_ctrl.dmem_re;
        t.expected_for_mem_reg.reg_en  = t.reg_mem.wb_ctrl.reg_en;
    endfunction

    // =========================================================
    // Top predict: thứ tự phải giống luồng dữ liệu trong DUT
    // =========================================================
    function void predict(mem_stage_txn t);
        decode_ref(t);      // dev_sel
        lsu_ref(t);         // mask (cần f3, alu[1:0])
        store_ref(t);       // cần dev_sel, mask
        rdata_mux_ref(t);   // cần dev_sel
        load_ref(t);        // cần raw, mask, extension
        pack_ref(t);        // cần mem_rdata
    endfunction
endclass
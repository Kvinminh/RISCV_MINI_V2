`timescale 1ns/1ps
// TB cho cả SoC: chạy 1 chương trình trong thư mục hiện tại.
//   program.mem : mã lệnh (imem tự nạp)     data.mem : dữ liệu khởi tạo của SRAM
// Chương trình báo kết quả bằng cách ghi word vào TOHOST:
//   1 = PASS, khác 1 = FAIL với mã lỗi = giá trị >> 1
// Plusargs: +MAX_CYCLES=<n>  +TRACE (ghi wave.vcd)
// Sinh ra: commit.log (mỗi lệnh hoàn tất 1 dòng), uart.log
module core_top;
    import ctrl_pkg::*;
    import core_pkg::*;

    localparam int          IMEM_WORDS = 4096;          // 16KB, khớp sw/common/link.ld
    localparam int          SRAM_WORDS = 4096;
    localparam logic [31:0] TOHOST     = 32'h0001_3FF0;

    logic clk = 0;
    logic rst_n = 0;
    always #5 clk = ~clk;

    logic [7:0] uart_data;
    logic       uart_valid;

    riscv_top #(.IMEM_WORDS(IMEM_WORDS), .SRAM_WORDS(SRAM_WORDS)) dut (
        .clk             (clk),
        .rst_n           (rst_n),
        .uart_tx_data_o  (uart_data),
        .uart_tx_valid_o (uart_valid)
    );

    int max_cycles = 200_000;
    int f_commit, f_uart;

    initial begin
        void'($value$plusargs("MAX_CYCLES=%d", max_cycles));
        if ($test$plusargs("TRACE")) begin
            $dumpfile("wave.vcd");
            $dumpvars(0, core_top);
        end
        f_commit = $fopen("commit.log", "w");
        f_uart   = $fopen("uart.log", "w");
        $readmemh("data.mem", dut.u_sram.mem);
        repeat (3) @(negedge clk);
        rst_n = 1;
    end

    // ---- Store ở MEM, trễ 1 nhịp để in cùng lệnh khi nó tới WB ----
    logic        st_q;
    logic [31:0] st_addr_q, st_data_q;
    always_ff @(posedge clk) begin
        st_q      <= rst_n && dut.u_core.reg_mem.mem_ctrl.dmem_wri;
        st_addr_q <= dut.u_core.reg_mem.alu;
        st_data_q <= dut.u_core.reg_mem.rs2_data;
    end

    // ---- Commit log ----
    // Bubble bị xóa về 0 nên pc_4 == 0, lệnh thật luôn có pc_4 != 0
    int          cycles = 0, instret = 0;
    logic [31:0] pc_wb;
    assign pc_wb = dut.u_core.reg_wb.pc_4 - 32'd4;

    always_ff @(posedge clk) if (rst_n) begin
        cycles <= cycles + 1;

        if (dut.u_core.reg_wb.pc_4 != 0) begin
            instret <= instret + 1;
            $fwrite(f_commit, "%08h %08h", pc_wb, dut.u_imem.memory[pc_wb[13:2]]);
            if (dut.u_core.wb.reg_en && dut.u_core.wb.rd_addr != 0)
                $fwrite(f_commit, " x%0d=%08h", dut.u_core.wb.rd_addr, dut.u_core.wb.rd_data);
            if (st_q)
                $fwrite(f_commit, " mem[%08h]=%08h", st_addr_q, st_data_q);
            $fwrite(f_commit, "\n");
        end

        if (uart_valid) $fwrite(f_uart, "%c", uart_data);

        // Kết thúc khi lệnh ghi TOHOST hoàn tất ở WB
        if (st_q && st_addr_q == TOHOST) begin
            if (st_data_q == 32'd1) finish_sim("PASS");
            else begin
                $display("[CORE] ma loi = %0d", st_data_q >> 1);
                finish_sim("FAIL");
            end
        end
        else if (cycles >= max_cycles) begin
            $display("[CORE] TIMEOUT sau %0d chu ky, pc=%08h", cycles, dut.imem_addr);
            finish_sim("FAIL");
        end
    end

    function void finish_sim(string result);
        $display("[CORE] cycles=%0d instret=%0d CPI=%0.2f", cycles, instret,
                 (instret == 0) ? 0.0 : real'(cycles) / real'(instret));
        $display("[FINAL] CORE = %s", result);
        $fclose(f_commit);
        $fclose(f_uart);
        $finish;
    endfunction
endmodule

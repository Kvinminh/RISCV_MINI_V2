class mem_stage_txn;

    rand ex_mem_reg_t  reg_mem;

    rand logic [31:0]  sram_rdata;
    rand logic [31:0]  uart_rdata;

    dev_sel_e    dev_sel;
    mem_wb_reg_t  mem_reg;
    for_info_t    for_mem_reg;

    logic [31:0]  sram_wdata;
    logic [3:0]   sram_mask;
    logic         sram_we;
    logic [7:0]   uart_tx_data;
    logic         uart_tx_valid;

    logic [3:0] mask;
    logic [31:0] mem_rdata_raw;
    logic [31:0] mem_rdata;

    // expected
    dev_sel_e    expected_dev_sel;
    mem_wb_reg_t  expected_mem_reg;
    for_info_t    expected_for_mem_reg;
    logic [31:0]  expected_sram_wdata;
    logic [3:0]   expected_sram_mask;
    logic         expected_sram_we;
    logic [7:0]   expected_uart_tx_data;
    logic         expected_uart_tx_valid;

    logic [3:0] expected_mask;
    logic [31:0] expected_mem_rdata_raw;
    logic [31:0] expected_mem_rdata;


    constraint c_reg_mem {
        reg_mem.f3 dist {F3_000,F3_001,F3_010,F3_011,F3_100,F3_101,F3_110,F3_111};

        //reg_mem.pc_4{};  
        reg_mem.extension dist {1'b0, 1'b1};
        // 40 red
        // 40 wwri
        // 20  ko re, wwri
        {reg_mem.mem_ctrl.dmem_re,reg_mem.mem_ctrl.dmem_wri} dist
        {
            2'b01 := 40,
            2'b10 := 40,
            2'b00 := 20
        };

        reg_mem.wb_ctrl.reg_en dist { 1'b1, 1'b0};
        reg_mem.wb_ctrl.sel_wb dist { PC4_MEM,ALU_MEM,MEM_RDATA };


        // reg_mem.alu[1:0] dist{};
        reg_mem.alu[31:28] dist {
            4'h0 := 40,
            4'h4 := 40,
            [4'h1:4'hF] :/ 20
            };


        reg_mem.alu[15:12] dist {
            4'h0          := 40,   // mỗi giá trị 40
            4'h1          := 40,   // mỗi giá trị 40
            [4'h2:4'hF]   :/ 20    // tổng 20 chia đều cho 14 giá trị còn lại
        };



        // reg_mem.rs2_data dist

    };

    function void copy ( mem_stage_txn rhs);
        if ( rhs == null) return ;

        reg_mem = rhs.reg_mem;
        sram_rdata = rhs.sram_rdata;
        uart_rdata = rhs.uart_rdata;

        dev_sel = rhs.dev_sel;
        mem_reg = rhs.mem_reg;
        for_mem_reg = rhs.for_mem_reg;


        mask = rhs.mask;
        mem_rdata_raw = rhs.mem_rdata_raw;
        mem_rdata = rhs.mem_rdata;


        expected_dev_sel = rhs.expected_dev_sel;
        expected_mem_reg = rhs.expected_mem_reg;
        expected_for_mem_reg = rhs.expected_for_mem_reg;
        expected_sram_wdata = rhs.expected_sram_wdata;
        expected_sram_mask = rhs.expected_sram_mask;
        expected_sram_we = rhs.expected_sram_we;
        expected_uart_tx_data = rhs.expected_uart_tx_data;
        expected_uart_tx_valid = rhs.expected_uart_tx_valid;


        expected_mask = rhs.expected_mask;
        expected_mem_rdata_raw = rhs.expected_mem_rdata_raw;
        expected_mem_rdata = rhs.expected_mem_rdata;

    endfunction

    function mem_stage_txn clone();
        mem_stage_txn t = new();
        t.copy(this);
        return t;
    endfunction
endclass
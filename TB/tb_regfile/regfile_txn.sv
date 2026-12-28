import isa_pkg::*;
import ctrl_pkg::*;
import core_pkg::*;


class regfile_txn;
    rand bit rst_n;
    rand riscv_reg_e rs1_addr;
    rand riscv_reg_e rs2_addr;
    rand regfile_wb wb;

    // DUT 
    logic [XLEN-1:0] rs1_data;
    logic [XLEN-1:0] rs2_data;

     // REF_model
    logic [XLEN-1:0] expected_rs1_data;
    logic [XLEN-1:0] expected_rs2_data;

    // Reset thưa để thanh ghi kịp tích lũy dữ liệu
    constraint c_rst { rst_n dist {1 := 95, 0 := 5}; }

    // Đủ 32 thanh ghi, x0 nhiều hơn vì là trường hợp đặc biệt
    constraint c_addr {
        rs1_addr   dist {5'd0 := 10, [5'd1:5'd31] :/ 90};
        rs2_addr   dist {5'd0 := 10, [5'd1:5'd31] :/ 90};
        wb.rd_addr dist {5'd0 := 15, [5'd1:5'd31] :/ 85};
    }

    // 30% số lần đọc đúng thanh ghi đang ghi (write-through).
    // Không viết bằng dist vì sẽ mâu thuẫn với dist của địa chỉ.
    function void post_randomize();
        if ($urandom_range(0, 99) < 30) rs1_addr = wb.rd_addr;
        if ($urandom_range(0, 99) < 30) rs2_addr = wb.rd_addr;
    endfunction

    constraint c_wb {
        wb.reg_en  dist {1 := 70, 0 := 30};
        wb.rd_data dist {32'h0 := 2, 32'hFFFF_FFFF := 2, [32'd1:32'd255] :/ 2,
                         [32'd256:32'h7FFF_FFFE] :/ 3, [32'h8000_0000:32'hFFFF_FFFE] :/ 3};
    }

    function void copy ( regfile_txn rhs); 
        if ( rhs == null ) return; 
        rst_n = rhs.rst_n;
        rs1_addr = rhs.rs1_addr;
        rs2_addr = rhs.rs2_addr;
        wb = rhs.wb;
    endfunction 


    function regfile_txn clone();
        regfile_txn t = new();
        t.copy(this);
        return t;
    endfunction

    
    function string cover2string();
    return $sformatf(
        "RST_N = %0d\n RS1_ADDR = %0d\n RS2_ADDR = %0d\n WB_REG_EN = %0d\n WB_RD_ADDR = %0d\n WB_RD_DATA = %0d\n RS1_DATA = %0d\n RS2_DATA = %0d\n EXPECTED_RS1_DATA = %0d\n EXPECTED_RS2_DATA = %0d",
        rst_n,
        rs1_addr,
        rs2_addr,
        wb.reg_en,
        wb.rd_addr,
        wb.rd_data,
        rs1_data,
        rs2_data,
        expected_rs1_data,
        expected_rs2_data
    );
    endfunction

    



endclass
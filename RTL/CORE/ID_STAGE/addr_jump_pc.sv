module addr_jump_pc
import isa_pkg::*;
  import ctrl_pkg::*;
  import core_pkg::*;
(
    input  logic [XLEN-1:0] addr_jump_pc_a_i,
    input  logic [XLEN-1:0] addr_jump_pc_b_i,
    input  logic            jalr_i,      // JALR: xóa bit 0 của địa chỉ đích (RV32I)
    output  logic [XLEN-1:0] pc_jump_o
);

   logic [XLEN-1:0] sum;
   assign sum       = addr_jump_pc_a_i + addr_jump_pc_b_i;
   assign pc_jump_o = {sum[XLEN-1:1], sum[0] & ~jalr_i};

endmodule

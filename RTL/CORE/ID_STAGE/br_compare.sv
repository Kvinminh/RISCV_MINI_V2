module br_compare
  import isa_pkg::*;
  import ctrl_pkg::*;
  import core_pkg::*;
(
    input  logic [XLEN-1:0] compare_a_i,
    input  logic [XLEN-1:0] compare_b_i,
    input  f3_e            f3_i,
    input  logic           br_en_i,
    output logic           br_taken_o
);

    logic equal;
    logic less_signed;
    logic less_unsigned;
    logic taken;

    assign equal         = (compare_a_i == compare_b_i);
    assign less_signed   = ($signed(compare_a_i) <  $signed(compare_b_i));
    assign less_unsigned = (compare_a_i <  compare_b_i);

    always_comb begin
        case (f3_i)
            F3_000:  taken = equal;          // BEQ
            F3_001:  taken = !equal;         // BNE
            F3_100:  taken = less_signed;    // BLT
            F3_101:  taken = !less_signed;   // BGE  (a >= b)
            F3_110:  taken = less_unsigned;  // BLTU
            F3_111:  taken = !less_unsigned; // BGEU (a >= b)
            default: taken = 1'b0;           // f3 010, 011 không phải lệnh branch
        endcase
    end

    assign br_taken_o = br_en_i && taken;

endmodule
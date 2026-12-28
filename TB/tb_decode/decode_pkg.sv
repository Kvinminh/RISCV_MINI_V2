`timescale 1ns/1ps
package decode_pkg;
  import isa_pkg::*;
  import ctrl_pkg::*;
  import core_pkg::*;

  `include "decode_txn.sv"
  `include "decode_ref.sv"
  `include "decode_gene.sv"
  `include "decode_drv.sv"
  `include "decode_mon.sv"
  `include "decode_sb.sv"
  `include "decode_cov.sv"
  `include "decode_agt.sv"
  `include "decode_env.sv"
  `include "decode_test.sv"

endpackage

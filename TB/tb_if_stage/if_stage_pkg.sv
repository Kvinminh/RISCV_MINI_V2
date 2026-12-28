`timescale 1ns/1ps
package if_stage_pkg;
  import isa_pkg::*;
  import ctrl_pkg::*;
  import core_pkg::*;

  `include "if_stage_txn.sv"
  `include "if_stage_ref.sv"
  `include "if_stage_gene.sv"
  `include "if_stage_drv.sv"
  `include "if_stage_mon.sv"
  `include "if_stage_sb.sv"
  `include "if_stage_cov.sv"
  `include "if_stage_agt.sv"
  `include "if_stage_env.sv"
  `include "if_stage_test.sv"

endpackage

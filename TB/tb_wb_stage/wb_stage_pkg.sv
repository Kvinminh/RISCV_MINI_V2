`timescale 1ns/1ps
package wb_stage_pkg;
  import isa_pkg::*;
  import ctrl_pkg::*;
  import core_pkg::*;

  `include "wb_stage_txn.sv"
  `include "wb_stage_ref.sv"
  `include "wb_stage_gene.sv"
  `include "wb_stage_drv.sv"
  `include "wb_stage_mon.sv"
  `include "wb_stage_sb.sv"
  `include "wb_stage_cov.sv"
  `include "wb_stage_agt.sv"
  `include "wb_stage_env.sv"
  `include "wb_stage_test.sv"

endpackage

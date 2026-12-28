`timescale 1ns/1ps
package ex_stage_pkg;
  import isa_pkg::*;
  import ctrl_pkg::*;
  import core_pkg::*;

  `include "alu_txn.sv"
  `include "alu_ref.sv"
  `include "ex_stage_txn.sv"
  `include "ex_stage_ref.sv"
  `include "ex_stage_gene.sv"
  `include "ex_stage_drv.sv"
  `include "ex_stage_mon.sv"
  `include "ex_stage_sb.sv"
  `include "ex_stage_cov.sv"
  `include "ex_stage_agt.sv"
  `include "ex_stage_env.sv"
  `include "ex_stage_test.sv"

endpackage

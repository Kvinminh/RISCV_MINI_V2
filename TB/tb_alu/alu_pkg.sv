`timescale 1ns/1ps
package alu_pkg;
  import isa_pkg::*;
  import ctrl_pkg::*;
  import core_pkg::*;

  `include "alu_txn.sv"
  `include "alu_ref.sv"
  `include "alu_gene.sv"
  `include "alu_drv.sv"
  `include "alu_mon.sv"
  `include "alu_sb.sv"
  `include "alu_cov.sv"
  `include "alu_agt.sv"
  `include "alu_env.sv"
  `include "alu_test.sv"

endpackage
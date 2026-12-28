`timescale 1ns/1ps
package id_stage_pkg;
  import isa_pkg::*;
  import ctrl_pkg::*;
  import core_pkg::*;

  `include "decode_txn.sv"
  `include "decode_ref.sv"
  `include "immgen_txn.sv"
  `include "immgen_ref.sv"
  `include "hz_fwd_txn.sv"
  `include "hz_fwd_ref.sv"
  `include "br_jump_txn.sv"
  `include "br_jump_ref.sv"
  `include "id_stage_txn.sv"
  `include "id_stage_ref.sv"
  `include "id_stage_gene.sv"
  `include "id_stage_drv.sv"
  `include "id_stage_mon.sv"
  `include "id_stage_sb.sv"
  `include "id_stage_cov.sv"
  `include "id_stage_agt.sv"
  `include "id_stage_env.sv"
  `include "id_stage_test.sv"

endpackage

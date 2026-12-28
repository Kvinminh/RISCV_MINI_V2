`timescale 1ns/1ps
package hz_fwd_pkg;
  import isa_pkg::*;
  import ctrl_pkg::*;
  import core_pkg::*;

  `include "hz_fwd_txn.sv"
  `include "hz_fwd_ref.sv"
  `include "hz_fwd_gene.sv"
  `include "hz_fwd_drv.sv"
  `include "hz_fwd_mon.sv"
  `include "hz_fwd_sb.sv"
  `include "hz_fwd_cov.sv"
  `include "hz_fwd_agt.sv"
  `include "hz_fwd_env.sv"
  `include "hz_fwd_test.sv"

endpackage

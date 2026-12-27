`timescale 1ns/1ps
package xxx_pkg;
  import isa_pkg::*;
  import ctrl_pkg::*;
  import core_pkg::*;

  `include "xxx_txn.sv"
  `include "xxx_ref.sv"
  `include "xxx_gene.sv"
  `include "xxx_drv.sv"
  `include "xxx_mon.sv"
  `include "xxx_sb.sv"
  `include "xxx_cov.sv"
  `include "xxx_agt.sv"
  `include "xxx_env.sv"
  `include "xxx_test.sv"

endpackage
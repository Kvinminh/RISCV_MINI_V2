`timescale 1ns/1ps
package ha_pipe_pkg;
  import isa_pkg::*;
  import ctrl_pkg::*;
  import core_pkg::*;

  `include "ha_pipe_txn.sv"
  `include "ha_pipe_ref.sv"
  `include "ha_pipe_gene.sv"
  `include "ha_pipe_drv.sv"
  `include "ha_pipe_mon.sv"
  `include "ha_pipe_sb.sv"
  `include "ha_pipe_cov.sv"
  `include "ha_pipe_agt.sv"
  `include "ha_pipe_env.sv"
  `include "ha_pipe_test.sv"

endpackage

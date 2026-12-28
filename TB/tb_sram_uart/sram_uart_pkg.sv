`timescale 1ns/1ps
package sram_uart_pkg;
  import isa_pkg::*;
  import ctrl_pkg::*;
  import core_pkg::*;

  `include "sram_uart_txn.sv"
  `include "sram_uart_ref.sv"
  `include "sram_uart_gene.sv"
  `include "sram_uart_drv.sv"
  `include "sram_uart_mon.sv"
  `include "sram_uart_sb.sv"
  `include "sram_uart_cov.sv"
  `include "sram_uart_agt.sv"
  `include "sram_uart_env.sv"
  `include "sram_uart_test.sv"

endpackage

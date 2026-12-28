RTL/PKG/isa_pkg.sv
RTL/PKG/ctrl_pkg.sv
RTL/PKG/core_pkg.sv
// if stage
RTL/CORE/IF_STAGE/pc4.sv
RTL/CORE/IF_STAGE/pc_mux.sv
RTL/CORE/IF_STAGE/imem.sv
RTL/CORE/IF_STAGE/pc.sv
RTL/DUT/if_stage.sv
RTL/CORE/PIPELINE/if_id_reg.sv
// id stage
RTL/CORE/ID_STAGE/decode.sv
RTL/CORE/ID_STAGE/regfile.sv
RTL/CORE/ID_STAGE/immgen.sv
RTL/CORE/ID_STAGE/hazard.sv
RTL/CORE/ID_STAGE/forward_id.sv
RTL/CORE/ID_STAGE/mux_br_compare.sv
RTL/CORE/ID_STAGE/br_compare.sv
RTL/CORE/ID_STAGE/mux_addr_jump_pc.sv
RTL/CORE/ID_STAGE/addr_jump_pc.sv
RTL/DUT/id_stage.sv
RTL/CORE/PIPELINE/id_ex_reg.sv
//ex stage
RTL/CORE/EX_STAGE/alu_ctrl.sv
RTL/CORE/EX_STAGE/forward_ex.sv
RTL/CORE/EX_STAGE/alu_mux.sv
RTL/CORE/EX_STAGE/alu.sv
RTL/DUT/ex_stage.sv
RTL/CORE/PIPELINE/ex_mem_reg.sv
//mem stage
RTL/CORE/MEM_STAGE/lsu_control.sv
RTL/CORE/MEM_STAGE/address_decodet.sv
RTL/CORE/MEM_STAGE/store_unit.sv
RTL/CORE/MEM_STAGE/read_data_mux.sv
RTL/CORE/MEM_STAGE/load_unit.sv
RTL/DUT/mem_stage.sv
RTL/CORE/PIPELINE/mem_wb_reg.sv
//wb stage
RTL/CORE/WB_STAGE/mux_wb.sv
RTL/DUT/wb_stage.sv
// peripheral
RTL/PERIPHERAL/sram.sv
RTL/PERIPHERAL/uart.sv

// top
RTL/TOP/riscv_core.sv
RTL/TOP/riscv_top.sv

`default_nettype none

import const_pkg::*;

module Riscv151 (
  input  logic        clk,
  input  logic        reset,

  // Memory system ports
  output logic [31:0] dcache_addr,
  output logic [31:0] icache_addr,
  output logic [3:0]  dcache_we,
  output logic        dcache_re,
  output logic        icache_re,
  output logic [31:0] dcache_din,
  input  logic [31:0] dcache_dout,
  input  logic [31:0] icache_dout,
  input  logic        stall,
  output logic [31:0] csr
);

  // PC Section
  // Stage 0 signal declaration
  logic [CPU_ADDR_BITS-1:0] s0_PC;
  logic [CPU_ADDR_BITS-1:0] s0_PCPlus4;
  logic [CPU_ADDR_BITS-1:0] s0_NextPC;

  // Stage 2 signal declaration
  logic [CPU_DATA_BITS-1:0] s2_ALUout;

  // Control logic signal declaration
  logic s0_PCSel;
  logic s0_PCWEn;

  PCAdder PC_Adder (
    .CurrentPC(s0_PC),
    .PCPlus4(s0_PCPlus4)
  );

  // Mux right before PC
  assign s0_NextPC = s0_PCSel ? s2_ALUout : s0_PCPlus4;

  PC PC(
    .clk(clk),
    .reset(reset),
    .PCWEn(s0_PCWEn),
    .NextPC(s0_NextPC),
    .CurrentPC(s0_PC)
  );


  // Assign signals for IMEM
  assign icache_addr = s0_PC;
  assign icache_re = !reset;
  assign icache_dout
  assign s0_instruction = stall ? icache_dout : INSTR_NOP



endmodule

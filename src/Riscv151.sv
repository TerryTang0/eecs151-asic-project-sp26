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
  logic [CPU_ADDR_BITS-1:0] s0_PC, s0_PCPlus4, s0_NextPC;

  // Stage 2 signal declaration
  logic [CPU_DATA_BITS-1:0] s2_ALUout;

  // Control logic signal declaration
  logic s0_PCSel, s0_PCWEn;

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
  logic [CPU_ADDR_BITS-1:0]   s0_Instruction;
  logic                       s0_Flush;

  assign icache_addr = s0_PC;
  assign icache_re = !reset;
  assign s0_Instruction = s0_Flush ? INSTR_NOP : icache_dout;

  // RegFile Section
  // Declare the signal
  logic [4:0]                 s0_RegReadIndex1, s0_RegReadIndex2, s2_RegWriteIndex;
  logic [CPU_DATA_BITS-1:0]   s0_RegReadData1, s0_RegReadData2;
  logic [CPU_ADDR_BITS-1:0]   s2_Instruction;
  logic [CPU_DATA_BITS-1:0]   s2_WBData;
  logic                       s0_RegWEn;     // Reg Write Enable signal from control logic

  assign s0_RegReadIndex1 = s0_Instruction[19:15];
  assign s0_RegReadIndex2 = s0_Instruction[24:20];
  assign s2_RegWriteIndex = s2_Instruction[11:7];


  // Initialize RegFile
  RegFile RegFile(
    .clk(clk),
    .reset(reset),
    .RegReadIndex1(s0_RegReadIndex1),
    .RegReadIndex2(s0_RegReadIndex2),
    .RegWriteIndex(s2_RegWriteIndex),
    .RegWriteData(s2_WBData),
    .RegWEn(s0_RegWEn),
    .RegReadData1(s0_RegReadData1),
    .RegReadData2(s0_RegReadData2)
  );

  // Stage 0 to Stage 1
  logic                       s0_s1_WEn;    // Write Enable control signal
  logic [CPU_ADDR_BITS-1:0]   s1_PC;
  logic [CPU_DATA_BITS-1:0]   s0_RegReadData1, s0_RegReadData2;
  logic [CPU_DATA_BITS-1:0]   s1_RegReadData1, s1_RegReadData2, s1_Instruction;

  // PC Register
  Register s0_s1_PC(
    .clk(clk),
    .reset(reset),
    .WEn(s0_s1_WEn),
    .din(s0_PC),
    .dout(s1_PC)
  );

  // RegReadData1 register
  Register s0_s1_RegReadData1(
    .clk(clk),
    .reset(reset),
    .WEn(s0_s1_WEn),
    .din(s0_RegReadData1),
    .dout(s1_RegReadData1)
  );

  // RegReadData2 register
  Register s0_s1_RegReadData2(
    .clk(clk),
    .reset(reset),
    .WEn(s0_s1_WEn),
    .din(s0_RegReadData2),
    .dout(s1_RegReadData2)
  );

  // Instruction register
  Register s0_s1_Instruction(
    .clk(clk),
    .reset(reset),
    .WEn(s0_s1_WEn),
    .din(s0_Instruction),
    .dout(s1_Instruction)
  );

  // Declare stage 1 signal
  logic [6:0]               s1_opcode;
  logic [CPU_DATA_BITS-1:0] s1_imm;

  assign s1_opcode = s1_Instruction [6:0];

  // Immediate Generator
  ImmGen ImmGen(
    .opcode(s1_code),
    .Instruction(s1_Instruction),
    .Immediate(s1_imm)
  );


endmodule

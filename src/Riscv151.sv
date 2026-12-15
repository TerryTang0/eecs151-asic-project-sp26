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
  logic                       s2_RegWEn;     // Reg Write Enable signal from control logic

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
    .RegWEn(s2_RegWEn),
    .RegReadData1(s0_RegReadData1),
    .RegReadData2(s0_RegReadData2)
  );

  // Stage 0 to Stage 1
  // Singal declaration
  logic                       s0_s1_WEn;    // Write Enable control signal
  logic [CPU_ADDR_BITS-1:0]   s1_PC;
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
    .opcode(s1_opcode),
    .Instruction(s1_Instruction),
    .Immediate(s1_imm)
  );

  // Branch Comparator
  // Declare control signal
  logic s1_BrUn;
  logic s1_BrEq;
  logic s1_BrLt;

  BranchComp BranchComp(
    .rs1(s1_RegReadData1),
    .rs2(s1_RegReadData2),
    .BrUn(s1_BrUn),
    .BrEq(s1_BrEq),
    .BrLt(s1_BrLt)
  );

  // ASel Mux
  // Declare control and data signal
  logic [1:0]               s1_ASel;
  logic [CPU_DATA_BITS-1:0] s1_ASelOut;

  mux4 ASel(
    .d0(s2_ALUout),
    .d1(s2_WBData),
    .d2(s1_PC),
    .d3(s1_RegReadData1),
    .sel(s1_ASel),
    .y(s1_ASelOut)
  );

  // BSel Mux
  logic                     s1_BSel;
  logic [CPU_DATA_BITS-1:0] s1_BSelOut;

  assign s1_BSelOut = s1_BSel ? s1_imm : s1_RegReadData2;

  // ALU section
  // ALU dec
  logic [2:0]   s1_funct3;
  logic         s1_add_rshift_type;
  alu_op_t      s1_ALUop;

  assign s1_funct3 = s1_Instruction [14:12];
  assign s1_add_rshift_type = s1_Instruction[30];

  ALUdec ALUdec(
    .opcode(s1_opcode),
    .funct(s1_funct3),
    .add_rshift_type(s1_add_rshift_type),
    .ALUop(s1_ALUop)
  );

  // ALU
  logic [CPU_DATA_BITS-1:0] s1_ALUout;

  ALU ALU(
    .A(s1_ASelOut),
    .B(s1_BSelOut),
    .ALUop(s1_ALUop),
    .out(s1_ALUout)
  );

  // Stage 1 to Stage 2
  // Declare control and output signals
  logic                     s1_s2_WEn;
  logic [CPU_ADDR_BITS-1:0] s2_PC;
  logic [CPU_DATA_BITS-1:0] s2_ALUout, s2_RegReadData2, s2_Instruction, s2_Imm;

  Register s1_s2_PC(
    .clk(clk),
    .reset(reset),
    .WEn(s1_s2_WEn),
    .din(s1_PC),
    .dout(s2_PC)
  );

  Register s1_s2_ALU_out(
    .clk(clk),
    .reset(reset),
    .WEn(s1_s2_WEn),
    .din(s1_ALUout),
    .dout(s2_ALUout)
  );

  Register s1_s2_RegReadData2(
    .clk(clk),
    .reset(reset),
    .WEn(s1_s2_WEn),
    .din(s1_RegReadData2),
    .dout(s2_RegReadData2)
  );

  Register s1_s2_Instruction(
    .clk(clk),
    .reset(reset),
    .WEn(s1_s2_WEn),
    .din(s1_Instruction),
    .dout(s2_Instruction)
  );

  Register s1_s2_Imm(
    .clk(clk),
    .reset(reset),
    .WEn(s1_s2_WEn),
    .din(s1_Imm),
    .dout(s2_Imm)
  );

  // CSR section
  // Declare control and output signal
  logic                       s2_CSRSel, s2_CSR_WEn;
  logic [CPU_DATA_BITS-1:0]   s2_CSRData, s2_CSRout;
  
  // CSR mux
  assign s2_CSRData = s2_CSRSel ? s2_Imm : s2_ALUout;

  //CSR
  CSR CSR(
    .clk(clk),
    .reset(reset),
    .CSRData(s2_CSRData),
    .CSRWrite(s2_CSR_WEn),
    .output(s2_CSRout)
  );

  assign CSR = s2_CSRout;

  // DMEM
  logic [3:0]               s2_MemWEn;    // Write mask (sw, sh, sb)
  logic                     s2_MemRead;   // Determined by opcode of load instruction
  logic [CPU_DATA_BITS-1:0] s2_MemReadData2;

  assign dcache_addr = s2_ALUout;
  assign dcache_we = s2_MemWEn;
  assign dcache_re = s2_MemRead;
  assign dcache_din = s2_RegReadData2;

  // DMEM assertions
  `ifndef SYNTHESIS

    // Write enable mask assertions
    // Check store byte
    property Wmask_sb;
      @(posedge clk) disable iff (reset)
      (s2_Instruction[6:0] == OPC_STORE && s2_Instruction[14:12] == 3'b000) 
      |-> ($countones(dcache_we) == 1);
    endproperty

    assert property(Wmask_sb)
      else $error("Memory write enable signal for SB is WRONG!");
    
    // Check store half-word
    property Wmask_sh;
      @(posedge clk) disable iff (reset)
      (s2_Instruction[6:0] == OPC_STORE && s2_Instruction[14:12] == 3'b001)
      |-> ($countones(dcache_we) == 2);
    endproperty

    assert property(Wmask_sh)
      else $error("Memory write enable signal for SH is WRONG!");
    
    // Check store word
    property Wmask_sw;
      @(posedge clk) disable iff (reset)
      (s2_Instruction[6:0] == OPC_STORE && s2_Instruction[14:12] == 3'b010)
      |-> ($countones(dcache_we) == 4);
    endproperty

    assert property(Wmask_sw)
      else $error("Memory write enable signal for SW is WRONG!");


    // Load type assertions
    // Check the upper 24 bits for lb instruction
    property check_lb;
      @(posedge clk) disable iff (reset)
      (s2_RegWEn && s2_Instruction[6:0] == OPC_LOAD && s2_Instruction[14:12] == 3'b0)
      |-> (s2_MemReadData2[31:8] == {24{s2_WBData[7]}});
    endproperty

    assert property(check_lb)
      else $error("For lb instruction, the upper 24 bits of data written to the regfile is NOT all 0s or 1s");

    // Check the upper 16 bits for lh instruction
    property check_lh;
      @(posedge clk) disable iff (reset)
      (s2_RegWEn && s2_Instruction[6:0] == OPC_LOAD && s2_Instruction[14:12] == 3'b1)
      |-> (s2_MemReadData2[31:16] == {16{s2_WBData[15]}});
    endproperty

    assert property(check_lh)
      else $error("For lh instruction, the upper 16 bits of data written to the regfile is NOT all 0s or 1s");
  
  `endif


  // WB mux
  // Declare control signal
  logic [1:0] s2_WBSel;

  mux4 WBSel(
    .d0(s2_MemReadData2),
    .d1(s2_PC),
    .d2(s2_ALUout),
    .d3('0),
    .sel(s2_WBSel),
    .y(s2_WBData)
  );

endmodule

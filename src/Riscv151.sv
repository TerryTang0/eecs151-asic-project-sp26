`default_nettype none

import const_pkg::*;
import control_pkg::*;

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
  logic [CPU_ADDR_BITS-1:0] s0_PC, s0_PCplus4, s0_NextPC;

  // Stage 2 signal declaration
  logic [CPU_DATA_BITS-1:0] s1_ALUout;

  PCAdder PC_Adder (
    .CurrentPC(s0_PC),
    .PCPlus4(s0_PCplus4)
  );

  // Mux right before PC
  mux4 PC_mux(
    .d0(s0_PCplus4),
    .d1(s1_ALUout),
    .d2(s0_PC),
    .d3('0),
    .sel(s0_ctrl.PCSel),
    .y(s0_NextPC)
  );

  PC PC(
    .clk(clk),
    .reset(reset),
    .PCWEn(s0_ctrl.PCWEn),
    .NextPC(s0_NextPC),
    .CurrentPC(s0_PC)
  );


  // Assign signals for IMEM
  logic [CPU_INST_BITS-1:0]   s1_Instruction;

  assign icache_addr = s0_PC;
  assign icache_re = !reset;

  // Stage 0 to Stage 1 pipeline register
  // Singal declaration
  logic                       s0_s1_WEn;    // Write Enable control signal
  logic [CPU_ADDR_BITS-1:0]   s1_PC;
  logic [CPU_DATA_BITS-1:0]   s1_RegReadData1, s1_RegReadData2;

  assign s0_s1_WEn = !reset;

  // PC Register
  Register s0_s1_PC(
    .clk(clk),
    .reset(reset),
    .WEn(s0_s1_WEn),
    .din(s0_PC),
    .dout(s1_PC)
  );

  // IMEM NOP mux
  assign s1_Instruction = s2_ctrl.Flush ? INSTR_NOP : icache_dout;

  // Control logic signal declaration
  s0_ctrl_t                   s0_ctrl;
  s1_ctrl_t                   s1_ctrl;
  s1_s2_ctrl_t                s1_s2_ctrl;
  s1_s2_ctrl_t                s2_ctrl;
  logic [CPU_INST_BITS-1:0]   s2_Instruction;

  ControlLogic Control_Logic(
    .s1_Instruction(s1_Instruction),
    .s2_Instruction(s2_Instruction),
    .reset(reset),
    .BrEq(s1_BrEq),
    .BrLt(s1_BrLt),
    .s2_ctrl(s2_ctrl),
    .s0_ctrl(s0_ctrl),
    .s1_ctrl(s1_ctrl),
    .s1_s2_ctrl(s1_s2_ctrl)
  );

  // RegFile Section
  // Declare the signal
  logic [4:0]                 s1_RegReadIndex1, s1_RegReadIndex2, s2_RegWriteIndex;
  logic [CPU_DATA_BITS-1:0]   s2_WBData;

  assign s1_RegReadIndex1 = s1_Instruction[19:15];
  assign s1_RegReadIndex2 = s1_Instruction[24:20];
  assign s2_RegWriteIndex = s2_Instruction[11:7];


  // Initialize RegFile
  RegFile RegFile(
    .clk(clk),
    .reset(reset),
    .RegReadIndex1(s1_RegReadIndex1),
    .RegReadIndex2(s1_RegReadIndex2),
    .RegWriteIndex(s2_RegWriteIndex),
    .RegWriteData(s2_WBData),
    .RegWEn(s2_ctrl.RegWEn),
    .RegReadData1(s1_RegReadData1),
    .RegReadData2(s1_RegReadData2)
  );


  // Declare stage 1 signal
  logic [6:0]               s1_opcode;
  logic [CPU_DATA_BITS-1:0] s1_imm;

  assign s1_opcode = s1_Instruction[6:0];

  // Immediate Generator
  ImmGen ImmGen(
    .opcode(s1_opcode),
    .Instruction(s1_Instruction),
    .Immediate(s1_imm)
  );

  // Branch Comparator
  // Declare control and data signal
  logic s1_BrEq;
  logic s1_BrLt;
  logic [CPU_DATA_BITS-1:0] s1_BranchIn1, s1_BranchIn2;

  // Mux for the inputs (dataforwarding)
  assign s1_BranchIn1 = s1_ctrl.BranchA ? s2_WBData : s1_RegReadData1;
  assign s1_BranchIn2 = s1_ctrl.BranchB ? s2_WBData : s1_RegReadData2;

  BranchComp BranchComp(
    .rs1(s1_BranchIn1),
    .rs2(s1_BranchIn2),
    .BrUn(s1_ctrl.BrUn),
    .BrEq(s1_BrEq),
    .BrLt(s1_BrLt)
  );

  // ASel Mux
  // Declare data signal
  logic [CPU_DATA_BITS-1:0] s1_ASelOut;

  mux4 ASel(
    .d0(s1_RegReadData1),
    .d1(s1_PC),
    .d2(s2_WBData),
    .d3('0),
    .sel(s1_ctrl.ASel),
    .y(s1_ASelOut)
  );

  // BSel Mux
  logic [CPU_DATA_BITS-1:0] s1_BSelOut;

  mux4 BSel(
    .d0(s1_RegReadData2),
    .d1(s1_imm),
    .d2(s2_WBData),
    .d3('0),
    .sel(s1_ctrl.BSel),
    .y(s1_BSelOut)
  );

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
  ALU ALU(
    .A(s1_ASelOut),
    .B(s1_BSelOut),
    .ALUop(s1_ALUop),
    .Out(s1_ALUout)
  );

  // CSR mux
  logic [CPU_DATA_BITS-1:0] s1_CSRData;

  assign s1_CSRData = s1_ctrl.CSRSel ? s1_imm : s1_ASelOut;

  // DMEM
  logic [CPU_DATA_BITS-1:0] s1_MemDin, s2_MemReadData;

  // Store data mux
  assign s1_MemDin = s1_ctrl.StoreSel ? s2_WBData : s1_RegReadData2;

  always_comb begin
    dcache_addr = s1_ALUout;
    dcache_we = 4'b0000;
    dcache_re = s1_ctrl.MemRead;
    s2_MemReadData = dcache_dout;

    if (s1_ctrl.MemWEn == 1'b1) begin
      case(s1_funct3)
        FNC_SB: dcache_din = {4{s1_MemDin[7:0]}};
        FNC_SH: dcache_din = {2{s1_MemDin[15:0]}};
        FNC_SW: dcache_din = s1_MemDin;
        default: dcache_din = '0;
      endcase

      case(s1_Instruction[14:12])
        FNC_SB: dcache_we = 4'b0001 << s1_ALUout[1:0];  // Write mask left shift by the 2 least significant bits in offset from ALU output
        FNC_SH: dcache_we = s1_ALUout[1] ? 4'b1100 : 4'b0011;
        FNC_SW: dcache_we = 4'b1111;
        default: dcache_din = '0;
      endcase
    end
  end

  // DMEM assertions
  `ifndef SYNTHESIS

    // Write enable mask assertions
    // Check store byte
    property Wmask_sb;
      @(posedge clk) disable iff (reset)
      (s1_Instruction[6:0] == OPC_STORE && s1_Instruction[14:12] == 3'b000) 
      |-> ($countones(dcache_we) == 1);
    endproperty

    assert property(Wmask_sb)
      else $error("Memory write enable signal for SB is WRONG!");
    
    // Check store half-word
    property Wmask_sh;
      @(posedge clk) disable iff (reset)
      (s1_Instruction[6:0] == OPC_STORE && s1_Instruction[14:12] == 3'b001)
      |-> ($countones(dcache_we) == 2);
    endproperty

    assert property(Wmask_sh)
      else $error("Memory write enable signal for SH is WRONG!");
    
    // Check store word
    property Wmask_sw;
      @(posedge clk) disable iff (reset)
      (s1_Instruction[6:0] == OPC_STORE && s1_Instruction[14:12] == 3'b010)
      |-> ($countones(dcache_we) == 4);
    endproperty

    assert property(Wmask_sw)
      else $error("Memory write enable signal for SW is WRONG!");


    // Load type assertions
    // Check if WBSel is 0 when load
    property check_WBSel;
      @(posedge clk) disable iff (reset)
      (s2_ctrl.RegWEn && s2_Instruction[6:0] == OPC_LOAD && s2_Instruction[14:12] == 3'b0)
      |-> (s2_ctrl.WBSel == 1'b0);
    endproperty

    assert property(check_WBSel)
      else $error("For lb instruction, WBSel is not 0");

    // Check the upper 24 bits for lb instruction
    property check_lb;
      @(posedge clk) disable iff (reset)
      (s2_ctrl.RegWEn && s2_Instruction[6:0] == OPC_LOAD && s2_Instruction[14:12] == 3'b0)
      |-> (s2_LoadData[31:8] == {24{s2_WBData[7]}});
    endproperty

    assert property(check_lb)
      else $error("For lb instruction, the upper 24 bits of data written to the regfile is NOT all 0s or 1s");

    // Check the upper 16 bits for lh instruction
    property check_lh;
      @(posedge clk) disable iff (reset)
      (s2_ctrl.RegWEn && s2_Instruction[6:0] == OPC_LOAD && s2_Instruction[14:12] == 3'b1)
      |-> (s2_LoadData[31:16] == {16{s2_WBData[15]}});
    endproperty

    assert property(check_lh)
      else $error("For lh instruction, the upper 16 bits of data written to the regfile is NOT all 0s or 1s");
  
  `endif

  // Stage 1 to Stage 2 pipeline registers
  // Declare control and output signals
  logic                     s1_s2_WEn;
  logic [CPU_ADDR_BITS-1:0] s2_PC;
  logic [CPU_DATA_BITS-1:0] s2_ALUout, s2_CSRData;

  assign s1_s2_WEn = !reset;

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

  Register s1_s2_Instruction(
    .clk(clk),
    .reset(reset),
    .WEn(s1_s2_WEn),
    .din(s1_Instruction),
    .dout(s2_Instruction)
  );

  Register s1_s2_CSRData(
    .clk(clk),
    .reset(reset),
    .WEn(s1_s2_WEn),
    .din(s1_CSRData),
    .dout(s2_CSRData)
  );

  Register #(
    .DATA_WIDTH($bits(s2_ctrl))
  ) s1_s2_CL (
    .clk(clk),
    .reset(reset),
    .WEn(s1_s2_WEn),
    .din(s1_s2_ctrl),
    .dout(s2_ctrl)
  );

  // CSR section
  // Declare data signals
  logic [CPU_DATA_BITS-1:0] s2_CSRout;

  //CSR
  CSR CSR(
    .clk(clk),
    .reset(reset),
    .CSRData(s2_CSRData),
    .CSRWrite(s2_ctrl.CSRWEn),
    .q(s2_CSRout)
  );

  assign csr = s2_CSRout;

  // Load Converter
  // Declare the output signal
  logic [CPU_DATA_BITS-1:0] s2_LoadData;

  LoadConverter LoadConverter(
    .din(s2_MemReadData),
    .addr(s2_ALUout),
    .instruction(s2_Instruction),
    .dout(s2_LoadData)
  );

  // PC plus 4
  logic [CPU_ADDR_BITS-1:0] s2_PCplus4;

  PCAdder s2_PC_Adder (
    .CurrentPC(s2_PC),
    .PCPlus4(s2_PCplus4)
  );

  // WB mux
  mux4 WBSel(
    .d0(s2_LoadData),
    .d1(s2_ALUout),
    .d2(s2_PCplus4),
    .d3('0),
    .sel(s2_ctrl.WBSel),
    .y(s2_WBData)
  );


endmodule

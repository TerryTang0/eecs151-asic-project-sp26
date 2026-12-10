`default_nettype none

import const_pkg::*;

module ImmGen #(
    parameter int DATA_WIDTH = CPU_DATA_BITS
) (
    input logic [6:0]               opcode,
    input logic [DATA_WIDTH-1:0]    Instruction,
    output logic [DATA_WIDTH-1:0]   Immediate
);
    always_comb begin
        case(opcode)
            OPC_NOOP:   Immediate = '0;
            OPC_LUI,
            OPC_AUIPC:  Immediate = {Instruction[31:12], 12'b0};
            OPC_JAL:    Immediate = {12{Instruction[20]}, Instruction[19:12], Instruction[30:21], 1'b0};
            OPC_JALR:   Immediate = {21{Instruction[11]}, Instruction[10:0]};
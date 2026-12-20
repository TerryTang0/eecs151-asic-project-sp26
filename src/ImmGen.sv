`default_nettype none

import const_pkg::*;
import opcode_pkg::*;

module ImmGen #(
    parameter int DATA_WIDTH = CPU_DATA_BITS,
    parameter int INST_WIDTH = CPU_INST_BITS
) (
    input logic [6:0]               opcode,
    input logic [INST_WIDTH-1:0]    Instruction,
    output logic [DATA_WIDTH-1:0]   Immediate
);
    always_comb begin
        case(opcode)
            OPC_NOOP: Immediate = '0;
            OPC_LUI,
            OPC_AUIPC: Immediate = {Instruction[31:12], 12'b0};
            OPC_JAL: Immediate = {{12{Instruction[31]}}, Instruction[19:12], Instruction[20],Instruction[30:21], 1'b0};
            OPC_JALR: Immediate = {{20{Instruction[31]}}, Instruction[31:20]};
            OPC_BRANCH: Immediate = {{20{Instruction[31]}}, Instruction[7], Instruction[30:25], Instruction[11:8], 1'b0};
            OPC_STORE: Immediate = {{20{Instruction[31]}}, Instruction[31:25], Instruction[11:7]};
            OPC_LOAD,
            OPC_ARI_ITYPE: Immediate = {{21{Instruction[31]}}, Instruction[30:20]};
            OPC_CSR: Immediate = {27'b0, Instruction[19:15]};
            default:    Immediate = '0;
        endcase

        // Assertions
        `ifndef SYNTHESIS
        
        // Check sign extension
        // Check the type of Instruction[31:20] are imm 
        if (opcode == OPC_JALR || opcode == OPC_LOAD || opcode == OPC_ARI_ITYPE || opcode == OPC_STORE) begin
            assert (Immediate[31:11] == {21{Instruction[31]}})
                else $error("Instruction[31:20] sign extension failed");
        end

        // Check b-type
        if (opcode == OPC_BRANCH) begin
            assert (Immediate[31:12] == {20{Instruction[31]}})
                else $error("B-type sign extension failed");
        end

        // Check JAL sign extension
        if (opcode == OPC_JAL) begin
            assert (Immediate[31:20] == {12{Instruction[31]}})
                else $error("JAL sign extension failed");
        end

        `endif

    end

    // Assertion
    // Check if the output is in 32 bits
    `ifndef SYNTHESIS
        initial begin
            assert ($bits(Immediate) == 32)
                else $fatal(1, "Output immediate is not in 32 bits");
        end
    `endif

endmodule

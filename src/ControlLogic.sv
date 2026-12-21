`default_nettype none

import const_pkg::*;
import control_pkg::*;
import opcode_pkg::*;

module ControlLogic #(
    parameter int unsigned INST_WIDTH   = CPU_INST_BITS
) (
    input   logic [INST_WIDTH-1:0]      s1_Instruction, s2_Instruction,
    input   logic                       reset,
    input   logic                       BrEq, BrLt,
    input   s1_s2_ctrl_t                s2_ctrl,
    output  s0_ctrl_t                   s0_ctrl,
    output  s1_ctrl_t                   s1_ctrl,
    output  s1_s2_ctrl_t                s1_s2_ctrl
);
    always_comb begin
        logic [2:0]     s1_funct3;
        logic [6:0]     s1_opcode;
        logic           forward_A, forward_B, forward_store;

        s1_funct3   = s1_Instruction[14:12];
        s1_opcode   = s1_Instruction[6:0];
        forward_A   = s2_ctrl.RegWEn && (s2_Instruction[11:7] == s1_Instruction[19:15]) && (s1_Instruction[19:15] != 5'b0);
        forward_B   = s2_ctrl.RegWEn && (s2_Instruction[11:7] == s1_Instruction[24:20]) && (s1_Instruction[24:20] != 5'b0);
        forward_store = s2_ctrl.RegWEn && (s2_Instruction[11:7] == s1_Instruction[24:20]) && (s1_Instruction[24:20] != 5'b0);

        s0_ctrl     = '0;
        s1_ctrl     = '0;
        s1_s2_ctrl  = '0;

        if(!reset) begin
            s0_ctrl.PCWEn = '1;

            case(s1_opcode)
                OPC_NOOP: begin
                end

                OPC_LUI: begin
                    s1_ctrl.BSel = 2'b01;
                    s1_s2_ctrl.RegWEn = 1'b1;
                    s1_s2_ctrl.WBSel = 2'b01;
                end

                OPC_AUIPC: begin
                    s1_ctrl.ASel = 2'b01;
                    s1_ctrl.BSel = 2'b01;
                    s1_s2_ctrl.RegWEn = 1'b1;
                    s1_s2_ctrl.WBSel = 2'b01;
                end

                OPC_JAL: begin
                    s0_ctrl.PCSel = 2'b01;
                    s1_ctrl.ASel = 2'b01;
                    s1_ctrl.BSel = 2'b01;
                    s1_s2_ctrl.Flush = 1'b1;
                    s1_s2_ctrl.WBSel = 2'b10;
                    s1_s2_ctrl.RegWEn = 1'b1;
                end

                OPC_JALR: begin
                    s0_ctrl.PCSel = 2'b01;
                    s1_ctrl.ASel = 2'b00;
                    s1_ctrl.BSel = 2'b01;
                    s1_s2_ctrl.Flush = 1'b1;
                    s1_s2_ctrl.WBSel = 2'b10;
                    s1_s2_ctrl.RegWEn = 1'b1;
                end

                OPC_BRANCH: begin
                    s1_ctrl.BrUn = s1_Instruction[13];
                    case(s1_funct3)
                        FNC_BEQ: s0_ctrl.PCSel = {1'b0, BrEq};
                        FNC_BNE: s0_ctrl.PCSel = {1'b0, !BrEq};
                        FNC_BLT: s0_ctrl.PCSel = {1'b0, BrLt};
                        FNC_BGE: s0_ctrl.PCSel = {1'b0, !BrLt};
                        FNC_BLTU: s0_ctrl.PCSel = {1'b0, BrLt};
                        FNC_BGEU: s0_ctrl.PCSel = {1'b0, !BrLt};
                        default: ;
                    endcase

                    s1_ctrl.ASel = 2'b01;
                    s1_ctrl.BSel = 2'b01;

                    if ((s2_ctrl.RegWEn == 1'b1) && 
                        (s2_Instruction[11:7] == s1_Instruction[19:15]) && 
                        (s1_Instruction[19:15] != '0)) begin
                        s1_ctrl.BranchA = 1'b1;
                    end

                    if ((s2_ctrl.RegWEn == 1'b1) && 
                        (s2_Instruction[11:7] == s1_Instruction[24:20]) && 
                        (s1_Instruction[24:20] != '0)) begin
                        s1_ctrl.BranchB = 1'b1;
                    end

                    if (s0_ctrl.PCSel == 2'b01) begin
                        s1_s2_ctrl.Flush = 1'b1;
                    end
                end

                OPC_STORE: begin
                    s1_ctrl.BSel = 2'b01;
                    s1_ctrl.MemWEn = 1'b1;
                    if (forward_store) begin
                        s1_ctrl.StoreSel = 1'b1;
                    end
                end

                OPC_LOAD: begin
                    s1_ctrl.BSel = 2'b01;
                    s1_ctrl.MemRead = 1'b1;
                    s1_s2_ctrl.RegWEn = 1'b1;
                end

                OPC_ARI_RTYPE: begin
                    s1_s2_ctrl.WBSel = 2'b01;
                    s1_s2_ctrl.RegWEn = 1'b1;
                end

                OPC_ARI_ITYPE: begin
                    s1_ctrl.BSel = 2'b01;
                    s1_s2_ctrl.WBSel = 2'b01;
                    s1_s2_ctrl.RegWEn = 1'b1;
                end

                OPC_CSR: begin
                    if (s1_Instruction[31:20] == CSR_TOHOST) begin
                        s1_s2_ctrl.CSRWEn = 1'b1;
                        case(s1_funct3)
                            FNC_RW: begin
                                s1_ctrl.CSRSel = 1'b0;
                                s1_s2_ctrl.CSRWEn = 1'b1;
                            end

                            FNC_RWI: begin
                                s1_ctrl.CSRSel = 1'b1;
                                s1_s2_ctrl.CSRWEn = 1'b1;
                            end

                            default: begin
                            end
                        endcase
                    end
                end

                default: begin
                end

            endcase

            if ((s1_ctrl.ASel == 2'b00) && forward_A) begin
                s1_ctrl.ASel = 2'b10;
            end

            if ((s1_ctrl.BSel == 2'b00) && forward_B) begin
                s1_ctrl.BSel = 2'b10;
            end
        end
    end

endmodule
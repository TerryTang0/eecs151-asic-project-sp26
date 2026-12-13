`timescale 1ns/1ps
`default_nettype none

import const_pkg::*;
import opcode_pkg::*;

module ImmGen_tb;

    localparam int DATA_WIDTH = CPU_DATA_BITS;

    logic [6:0]                 opcode;
    logic [DATA_WIDTH-1:0]      Instruction;
    logic [DATA_WIDTH-1:0]      Immediate;

    int error = 0;

    // Instantiate DUT
    ImmGen #(
        .DATA_WIDTH(DATA_WIDTH)
    ) DUT (
        .opcode(opcode),
        .Instruction(Instruction),
        .Immediate(Immediate)
    );

    // Check the actual output and expected output
    task automatic ImmCheck(
        input logic [DATA_WIDTH-1:0]    Instr,
        input logic [DATA_WIDTH-1:0]    expected,
        input string                    Instr_type
    );
        Instruction = Instr;
        opcode = Instruction [6:0];

        #5;

        if (Immediate !== expected) begin
            $display("FAIL[%s]: instruction = %h, immediate = %h, expected = %h", Instr_type, Instr, Immediate, expected);
            error++;
        end else begin
            $display("PASS[%s]", Instr_type);
        end
    endtask

    initial begin
        $dumpfile("ImmGen.vcd");
        $dumpvars(0, ImmGen_tb);

        // Test 1. LUI test
        ImmCheck(32'h123452b7, 32'h12345000, "LUI");
        ImmCheck(32'hffffffb7, 32'hfffff000, "LUI Negaive");

        // Test 2. AUIPC test
        ImmCheck(32'h00001297, 32'h00001000, "AUIPC");
        ImmCheck(32'hfffffe17, 32'hfffff000, "AUIPC Negative");

        // Test 3. JAL test
        ImmCheck(32'h010000ef, 32'h00000010, "JAL");
        ImmCheck(32'h100002ef, 32'h00000100, "JAL");

        // Test 4. JALR test
        ImmCheck(32'h010280e7, 32'h00000010, "JALR");
        ImmCheck(32'hff440567, 32'hfffffff4, "JALR Negative");

        // Test 5. B-type test
        ImmCheck(32'h00629863, 32'h00000010, "Branch");
        ImmCheck(32'hfeb544e3, 32'hffffffe8, "Branch Negative");
        ImmCheck(32'h08208063, 32'h00000080, "Branch");

        // Test 6. Store test
        ImmCheck(32'h00a12823, 32'h00000010, "Store");
        ImmCheck(32'hfe540e23, 32'hfffffffc, "Store");

        // Test 7. Load test
        ImmCheck(32'h01012283, 32'h00000010, "Load");
        ImmCheck(32'hffc40503, 32'hfffffffc, "Load Negative");

        // Test 8. I-type tests
        ImmCheck(32'h12300093, 32'h00000123, "I-Type");
        ImmCheck(32'hfd630293, 32'hffffffd6, "I-Type Negative Imm");
        ImmCheck(32'hfff14393, 32'hffffffff, "I-type Negative Imm");

        if (error == 0) begin
            $display("All tests PASS");
        end else begin
            $display("There are %d FAILED in total.", error);
        end

        $finish;
    end

endmodule




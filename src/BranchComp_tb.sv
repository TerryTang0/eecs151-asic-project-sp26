`timescale 1ns/1ps
`default_nettype none

import const_pkg::*;

module BranchComp_tb;

    localparam int DATA_WIDTH = CPU_DATA_BITS;

    logic [DATA_WIDTH-1:0]  rs1;
    logic [DATA_WIDTH-1:0]  rs2;
    logic                   BrUn;
    logic                   BrEq;
    logic                   BrLt;

    int error = 0;

    BranchComp #(
        .DATA_WIDTH(DATA_WIDTH)
    ) DUT (
        .rs1(rs1),
        .rs2(rs2),
        .BrUn(BrUn),
        .BrEq(BrEq),
        .BrLt(BrLt)
    );
    
    task automatic BranchComp_Check(
        input logic [DATA_WIDTH-1:0]    rs1_input,
        input logic [DATA_WIDTH-1:0]    rs2_input,
        input logic                     BrUn_input,
        input logic                     expected_BrEq,
        input logic                     expected_BrLt
    );
        rs1 = rs1_input;
        rs2 = rs2_input;
        BrUn = BrUn_input;

        #5;

        if ((BrEq == expected_BrEq) && (BrLt == expected_BrLt)) begin
            $display("PASS");
        end else begin
            $display({"FAIL! rs1 = %d, rs2 = %d, BrUn = %d, expected BrEq = %d, ",
                "expected BrLt = %d, actual BrEq = %d, actual BrLt = %d"}, 
                rs1, rs2, BrUn, expected_BrEq, expected_BrLt, BrEq, BrLt);
            error++;
        end
    endtask

    initial begin
        $dumpfile("BranchComp.vcd");
        $dumpvars(0, BranchComp_tb);
        
        // Tests
        BranchComp_Check(32'h00000005, 32'h0000000C, 0, 0, 1);  // Signed compare 5 vs 12
        BranchComp_Check(32'h00000005, 32'h00000005, 0, 1, 0);  // Signed compare 5 vs 5
        BranchComp_Check(32'hffffffff, 32'h00000001, 1, 0, 0);  // Unsigned compare very large vs 1
        BranchComp_Check(32'hffffffff, 32'h00000001, 0, 0, 1);  // Signed compare very large vs 3
        BranchComp_Check(32'h80000000, 32'h5555ffff, 1, 0, 0);  // Signed compare rs1 is negative, rs2 is positive
        BranchComp_Check(32'h80000000, 32'h5555ffff, 0, 0, 1);  // Unsigned compare rs1 > rs2

        if (error == 0) begin
            $display("All tests PASSED!");
        end else begin
            $display("There are %d tests FAILED in total", error);
        end

        $finish;
    end
endmodule

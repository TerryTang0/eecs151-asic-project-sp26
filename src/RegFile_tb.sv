`timescale 1ns/1ps
`default_nettype none

import const_pkg::*;

module RegFile_tb;

    localparam int ADDR_WIDTH = 5;
    localparam int DATA_WIDTH = CPU_DATA_BITS;

    logic clk = 0;
    logic reset;

    logic [ADDR_WIDTH-1:0]      RegReadIndex1;  // Address of x1
    logic [ADDR_WIDTH-1:0]      RegReadIndex2;  // Address of x2
    
    logic [ADDR_WIDTH-1:0]      RegWriteIndex;  // Address of rd
    logic [DATA_WIDTH-1:0]      RegWriteData;   // Data written to rd
    logic                       RegWEn;         // Control signal Register Write Enable

    logic [DATA_WIDTH-1:0]      RegReadData1;   // Output data in x1
    logic [DATA_WIDTH-1:0]      RegReadData2;    // Output data in x2

    int error = 0;

    // Instantiate DUT
    RegFile #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) DUT (
        .clk(clk),
        .reset(reset),
        .RegWEn(RegWEn),
        .RegReadIndex1(RegReadIndex1),
        .RegReadIndex2(RegReadIndex2),
        .RegWriteIndex(RegWriteIndex),
        .RegWriteData(RegWriteData),
        .RegReadData1(RegReadData1),
        .RegReadData2(RegReadData2)
    );


    always #5 clk=~clk;

    // Check the actual output expected output
    task automatic OutputCheck(
        input logic [DATA_WIDTH-1:0] actual,
        input logic [DATA_WIDTH-1:0] expected
    );
        if (actual !== expected) begin
            $display("FAIL: actual = %h, expected = %h", actual, expected);
            error++;
        end else begin
            $display("PASS: actual = %h, expected = %h", actual, expected);
        end
    endtask

    initial begin
        $dumpfile("RegFile.vcd");
        $dumpvars(0, RegFile_tb);

        // Initialize input
        reset = 1'b1;
        RegWEn = '0;
        RegWriteIndex = '0;
        RegWriteData = '0;
        RegReadIndex1 = '0;
        RegReadIndex2 = '0;

        @(posedge clk);
        #1;
        reset = 0;

        // Test 1. Write 35 to x1
        @(negedge clk);
        RegWEn = 1;
        RegWriteIndex = 5'd1;
        RegWriteData = 32'd35;
        RegReadIndex1 = 5'd1;

        @(posedge clk);
        #1;
        OutputCheck(RegReadData1, 32'd35);

        // Test 2. Write 88 to x8. Read through Index1 port
        @(negedge clk);
        RegWEn = 1;
        RegWriteIndex = 5'd8;
        RegWriteData = 32'd88;
        RegReadIndex1 = 5'd8;
        
        @(posedge clk);
        #1;
        OutputCheck(RegReadData1, 32'd88);

        // Test 3. Read through Index2 port
        @(negedge clk);
        RegWEn = 0;
        RegReadIndex2 = 5'd8;
        
        @(posedge clk);
        #1;
        OutputCheck(RegReadData2, 32'd88);

        // Test 4. Simultaneous read
        @(negedge clk);
        RegWEn = 0;
        RegReadIndex1 = 5'd1;
        RegReadIndex2 = 5'd8;
        
        @(posedge clk);
        #1;
        OutputCheck(RegReadData1, 32'd35);
        OutputCheck(RegReadData2, 32'd88);

        // Test 5. Write to x0
        @(negedge clk);
        RegWEn = 1;
        RegWriteIndex = 5'd0;
        RegWriteData = 32'd5;
        RegReadIndex1 = 5'd0;
        RegReadIndex2 = 5'd0;

        @(posedge clk);
        #1;
        OutputCheck(RegReadData1, '0);
        OutputCheck(RegReadData2, '0);

        // Test 6. Write disable
        @(negedge clk);
        RegWEn = 0;
        RegWriteIndex = 5'd1;
        RegWriteData = 32'd66;
        RegReadIndex1 = 5'd1;

        @(posedge clk);
        #1;
        OutputCheck(RegReadData1, 32'd35);

        // Final Test result
        if (error == 0) begin
            $display("All tests PASSED");
        end else begin
            $display("%d FAILED", error);
        end
        $finish;
    end
endmodule

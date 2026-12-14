`default_nettype none

import const_pkg::*;

module RegFile #(
    parameter int unsigned ADDR_WIDTH   = 5,
    parameter int unsigned DATA_WIDTH   = CPU_DATA_BITS
) (
    input logic                     clk,
    input logic                     reset,

    input logic [ADDR_WIDTH-1:0]    RegReadIndex1,  // Address of x1
    input logic [ADDR_WIDTH-1:0]    RegReadIndex2,  // Address of x2
    
    input logic [ADDR_WIDTH-1:0]    RegWriteIndex,  // Address of rd
    input logic [DATA_WIDTH-1:0]    RegWriteData,   // Data written to rd
    input logic                     RegWEn,         // Control signal Register Write Enable

    output logic [DATA_WIDTH-1:0]   RegReadData1,   // Output data in x1
    output logic [DATA_WIDTH-1:0]   RegReadData2    // Output data in x2
);
    logic [31:0] regfile [DATA_WIDTH-1:0];          // Build 32*32 register
    integer i;

    always_ff @(posedge clk) begin
        if (reset) begin
            for (i = 0; i < 32; i = i + 1) begin
                regfile[i] <= '0;
            end
        end else begin
            if (RegWEn && (RegWriteIndex != 0)) begin
                regfile[RegWriteIndex] <= RegWriteData;
            end
        end
    end

    assign RegReadData1 = (RegReadIndex1 == 0) ? 0 : regfile[RegReadIndex1];
    assign RegReadData2 = (RegReadIndex2 == 0) ? 0 : regfile[RegReadIndex2];

    // x0 Assertion
    `ifndef SYNTHESIS

        // Check if x0 in RegFile keeps value 0
        property internal_x0;
            @(posedge clk) disable iff (reset)
            (regfile[0] == 32'b0);
        endproperty

        assert property(internal_x0)
            else $error("x0 in RegFile is NOT 0!");
        
        // Check if port 1 read x0 as 0
        property rs1_x0;
            @(posedge clk) disable iff (reset)
            (RegReadIndex1 == 5'b0) |-> (RegReadData1 == 32'b0);
        endproperty

        assert property(rs1_x0)
            else $error("Port 1 read non-zero for x0!");
        
        // Check if port 2 read x0 as 0
        property rs2_x0;
            @(posedge clk) disable iff (reset)
            (RegReadIndex2 == 5'b0) |-> (RegReadData2 == 32'b0);
        endproperty

        assert property(rs2_x0)
            else $error("Port 2 read non-zero for x0!");
    
    `endif
        
endmodule
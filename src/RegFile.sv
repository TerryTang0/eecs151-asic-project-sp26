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
endmodule
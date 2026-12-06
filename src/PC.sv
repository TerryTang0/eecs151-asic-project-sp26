`default_nettype none

import const_pkg::*;

module PC #(
    parameter int DATA_WIDTH = CPU_ADDR_BITS
) (
    input logic                     clk,
    input logic                     reset,
    input logic                     PCWEn,
    input logic [DATA_WIDTH-1:0]    NextPC,
    output logic [DATA_WIDTH-1:0]   CurrentPC
);

    always_ff @(posedge clk) begin
        if (reset) begin
            CurrentPC <= PC_RESET;
        end else if (PCWEn) begin
            CurrentPC <= NextPC;
        end
    end
endmodule
            



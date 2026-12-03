`default_nettype none

import const_pkg::*;

module mux4 #(
    parameter int unsigned DATA_WIDTH = CPU_DATA_BITS
) (
    input   logic [CPU_DATA_BITS-1:0]   d0, d1, d2, d3,
    input   logic                       sel,
    output  logic [CPU_DATA_BITS-1:0]   y
);
    always_comb begin
        case(sel)
            2'b00: y = d0;
            2'b01: y = d1;
            2'b10: y = d2;
            2'b11: y = d3;
            default: y = '0;
        endcase
    end
endmodule
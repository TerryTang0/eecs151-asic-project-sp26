`default_nettype none

import const_pkg::*;

module PCAdder #(
    parameter int DATA_WIDTH = CPU_ADDR_BITS
) (
    input logic [CPU_ADDR_BITS-1:0]         CurrentPC,
    output logic [CPU_ADDR_BITS-1:0]        PCPlus4
);
    always_comb begin
        PCPlus4 = CurrentPC + 32'd4;
    end
endmodule